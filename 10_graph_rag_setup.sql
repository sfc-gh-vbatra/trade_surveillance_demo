-- =============================================================================
-- 10_GRAPH_RAG_SETUP.SQL
-- Graph RAG (Retrieval Augmented Generation) for Trade Surveillance
-- Combines Knowledge Graphs with LLM capabilities for enhanced AI analysis
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- GRAPH DATA MODEL CREATION
-- =============================================================================

-- Create entity tables for graph nodes
CREATE TABLE IF NOT EXISTS graph_entities (
    entity_id VARCHAR(100) PRIMARY KEY,
    entity_type VARCHAR(50) NOT NULL,
    entity_name VARCHAR(200),
    properties VARIANT,
    embedding VECTOR(FLOAT, 1536), -- For semantic similarity
    created_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP()
);

-- Create relationship tables for graph edges
CREATE TABLE IF NOT EXISTS graph_relationships (
    relationship_id VARCHAR(100) PRIMARY KEY,
    source_entity_id VARCHAR(100),
    target_entity_id VARCHAR(100),
    relationship_type VARCHAR(100),
    relationship_properties VARIANT,
    strength FLOAT DEFAULT 1.0,
    created_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (source_entity_id) REFERENCES graph_entities(entity_id),
    FOREIGN KEY (target_entity_id) REFERENCES graph_entities(entity_id)
);

-- Create graph context table for RAG retrieval
CREATE TABLE IF NOT EXISTS graph_contexts (
    context_id VARCHAR(100) PRIMARY KEY,
    context_type VARCHAR(50),
    context_description TEXT,
    related_entities ARRAY,
    related_relationships ARRAY,
    context_embedding VECTOR(FLOAT, 1536),
    metadata VARIANT,
    created_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP()
);

-- =============================================================================
-- POPULATE GRAPH ENTITIES
-- =============================================================================

-- Clear existing data for clean re-runs
TRUNCATE TABLE IF EXISTS graph_relationships;
TRUNCATE TABLE IF EXISTS graph_contexts;
TRUNCATE TABLE IF EXISTS graph_entities;

-- Insert Customer entities
INSERT INTO graph_entities (entity_id, entity_type, entity_name, properties)
SELECT
    'CUSTOMER_' || customer_id,
    'CUSTOMER',
    customer_name,
    OBJECT_CONSTRUCT(
        'customer_type', customer_type,
        'risk_rating', risk_rating,
        'is_pep', is_pep,
        'country', country,
        'registration_date', registration_date,
        'kyc_status', kyc_status,
        'aum', aum,
        'is_active', is_active
    )
FROM customers;

-- Insert Account entities
INSERT INTO graph_entities (entity_id, entity_type, entity_name, properties)
SELECT
    'ACCOUNT_' || account_id,
    'ACCOUNT',
    account_id,
    OBJECT_CONSTRUCT(
        'account_type', account_type,
        'account_status', account_status,
        'opening_date', opening_date,
        'customer_id', customer_id,
        'cash_balance', cash_balance,
        'margin_limit', margin_limit
    )
FROM accounts;

-- Insert Instrument entities
INSERT INTO graph_entities (entity_id, entity_type, entity_name, properties)
SELECT
    'INSTRUMENT_' || instrument_id,
    'INSTRUMENT',
    symbol,
    OBJECT_CONSTRUCT(
        'symbol', symbol,
        'instrument_type', instrument_type,
        'sector', sector,
        'exchange', exchange,
        'market_cap', market_cap,
        'is_active', is_active
    )
FROM instruments;

-- Insert Trader entities
INSERT INTO graph_entities (entity_id, entity_type, entity_name, properties)
SELECT DISTINCT
    'TRADER_' || trader_id,
    'TRADER',
    trader_id,
    OBJECT_CONSTRUCT(
        'trader_id', trader_id,
        'is_active', TRUE
    )
FROM trades
WHERE trader_id IS NOT NULL;

-- Insert Policy entities
INSERT INTO graph_entities (entity_id, entity_type, entity_name, properties)
SELECT
    'POLICY_' || document_id,
    'POLICY',
    title,
    OBJECT_CONSTRUCT(
        'document_type', document_type,
        'version', version,
        'department', department,
        'approval_status', approval_status,
        'effective_date', effective_date,
        'content_summary', LEFT(content, 500)
    )
FROM policy_documents;

-- Insert Trade entities (sample - for performance, limit to recent trades)
INSERT INTO graph_entities (entity_id, entity_type, entity_name, properties)
SELECT
    'TRADE_' || trade_id,
    'TRADE',
    'Trade ' || trade_id,
    OBJECT_CONSTRUCT(
        'trade_value', trade_value,
        'quantity', quantity,
        'price', price,
        'side', side,
        'trade_time', trade_time,
        'execution_venue', execution_venue
    )
FROM trades
WHERE trade_time >= CURRENT_DATE() - 7; -- Last 7 days for demo

-- =============================================================================
-- POPULATE GRAPH RELATIONSHIPS
-- =============================================================================

-- Customer OWNS Account relationships
INSERT INTO graph_relationships (relationship_id, source_entity_id, target_entity_id, relationship_type, relationship_properties)
SELECT
    'OWNS_' || customer_id || '_' || account_id,
    'CUSTOMER_' || customer_id,
    'ACCOUNT_' || account_id,
    'OWNS',
    OBJECT_CONSTRUCT(
        'relationship_start', opening_date,
        'account_status', account_status
    )
FROM accounts;

-- Account EXECUTES Trade relationships
INSERT INTO graph_relationships (relationship_id, source_entity_id, target_entity_id, relationship_type, relationship_properties)
SELECT
    'EXECUTES_' || account_id || '_' || trade_id,
    'ACCOUNT_' || account_id,
    'TRADE_' || trade_id,
    'EXECUTES',
    OBJECT_CONSTRUCT(
        'execution_time', trade_time,
        'trade_value', trade_value
    )
FROM trades
WHERE trade_time >= CURRENT_DATE() - 7;

-- Trade INVOLVES Instrument relationships
INSERT INTO graph_relationships (relationship_id, source_entity_id, target_entity_id, relationship_type, relationship_properties)
SELECT
    'INVOLVES_' || trade_id || '_' || instrument_id,
    'TRADE_' || trade_id,
    'INSTRUMENT_' || instrument_id,
    'INVOLVES',
    OBJECT_CONSTRUCT(
        'quantity', quantity,
        'price', price,
        'side', side
    )
FROM trades
WHERE trade_time >= CURRENT_DATE() - 7;

-- Trader EXECUTES Trade relationships
INSERT INTO graph_relationships (relationship_id, source_entity_id, target_entity_id, relationship_type, relationship_properties)
SELECT
    'TRADER_EXECUTES_' || trader_id || '_' || trade_id,
    'TRADER_' || trader_id,
    'TRADE_' || trade_id,
    'TRADER_EXECUTES',
    OBJECT_CONSTRUCT(
        'execution_time', trade_time
    )
FROM trades
WHERE trade_time >= CURRENT_DATE() - 7
  AND trader_id IS NOT NULL;

-- Policy GOVERNS various entities
INSERT INTO graph_relationships (relationship_id, source_entity_id, target_entity_id, relationship_type, relationship_properties)
SELECT
    'GOVERNS_' || pv.policy_document_id || '_' || pv.trade_id,
    'POLICY_' || pv.policy_document_id,
    'TRADE_' || pv.trade_id,
    'GOVERNS',
    OBJECT_CONSTRUCT(
        'violation_type', pv.violation_type,
        'severity', pv.severity,
        'detection_time', pv.detection_time
    )
FROM policy_violations pv
WHERE pv.trade_id IS NOT NULL;

-- Suspicious coordination relationships between accounts
INSERT INTO graph_relationships (relationship_id, source_entity_id, target_entity_id, relationship_type, relationship_properties, strength)
WITH suspicious_pairs AS (
    SELECT
        t1.account_id as account1,
        t2.account_id as account2,
        COUNT(*) as coordination_count,
        AVG(ABS(DATEDIFF(minute, t1.trade_time, t2.trade_time))) as avg_time_diff,
        AVG(ABS(t1.trade_value - t2.trade_value)) as avg_value_diff
    FROM trades t1
    JOIN trades t2 ON t1.instrument_id = t2.instrument_id
    WHERE t1.account_id != t2.account_id
      AND t1.trade_time >= CURRENT_DATE() - 7
      AND t2.trade_time >= CURRENT_DATE() - 7
      AND ABS(DATEDIFF(minute, t1.trade_time, t2.trade_time)) < 30
      AND ABS(t1.trade_value - t2.trade_value) < 50000
    GROUP BY t1.account_id, t2.account_id
    HAVING COUNT(*) >= 2
)
SELECT
    'COORDINATES_' || account1 || '_' || account2,
    'ACCOUNT_' || account1,
    'ACCOUNT_' || account2,
    'COORDINATES_WITH',
    OBJECT_CONSTRUCT(
        'coordination_count', coordination_count,
        'avg_time_diff_minutes', avg_time_diff,
        'avg_value_diff', avg_value_diff,
        'suspicion_level', CASE
            WHEN coordination_count >= 5 THEN 'HIGH'
            WHEN coordination_count >= 3 THEN 'MEDIUM'
            ELSE 'LOW'
        END
    ),
    LEAST(1.0, coordination_count / 10.0) -- Normalize strength between 0 and 1
FROM suspicious_pairs;

-- =============================================================================
-- GRAPH RAG CONTEXT GENERATION
-- =============================================================================

-- Create trading pattern contexts for RAG
INSERT INTO graph_contexts (context_id, context_type, context_description, related_entities, related_relationships, metadata)
WITH trading_contexts AS (
    SELECT
        t.account_id,
        c.customer_id,
        c.customer_name,
        i.symbol,
        COUNT(*) as trade_count,
        SUM(t.trade_value) as total_value,
        AVG(t.trade_value) as avg_value,
        MIN(t.trade_time) as first_trade,
        MAX(t.trade_time) as last_trade,
        LISTAGG(DISTINCT t.side, ', ') as trade_sides,
        -- Check for suspicious patterns
        CASE
            WHEN COUNT(*) > 10 AND SUM(t.trade_value) > 1000000 THEN 'HIGH_FREQUENCY_HIGH_VALUE'
            WHEN COUNT(*) > 20 THEN 'HIGH_FREQUENCY'
            WHEN SUM(t.trade_value) > 2000000 THEN 'HIGH_VALUE'
            WHEN c.is_pep = TRUE AND SUM(t.trade_value) > 500000 THEN 'PEP_HIGH_VALUE'
            ELSE 'NORMAL'
        END as pattern_type
    FROM trades t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    JOIN instruments i ON t.instrument_id = i.instrument_id
    WHERE t.trade_time >= CURRENT_DATE() - 7
    GROUP BY t.account_id, c.customer_id, c.customer_name, i.symbol, c.is_pep
)
SELECT
    'CONTEXT_' || ROW_NUMBER() OVER (ORDER BY total_value DESC),
    'TRADING_PATTERN',
    'Customer ' || customer_name || ' traded ' || symbol || ' with ' ||
    trade_count || ' transactions totaling $' || ROUND(total_value, 0) ||
    '. Pattern: ' || pattern_type || '. Trading sides: ' || trade_sides ||
    '. Time span: ' || DATEDIFF(hour, first_trade, last_trade) || ' hours.',
    ARRAY_CONSTRUCT(('CUSTOMER_' || customer_id)::VARCHAR(200), ('ACCOUNT_' || account_id)::VARCHAR(200), ('INSTRUMENT_' || symbol)::VARCHAR(200)),
    ARRAY_CONSTRUCT('OWNS'::VARCHAR(200), 'EXECUTES'::VARCHAR(200), 'INVOLVES'::VARCHAR(200)),
    OBJECT_CONSTRUCT(
        'account_id', account_id,
        'customer_id', customer_id,
        'customer_name', customer_name,
        'symbol', symbol,
        'trade_count', trade_count,
        'total_value', total_value,
        'avg_value', avg_value,
        'pattern_type', pattern_type,
        'time_span_hours', DATEDIFF(hour, first_trade, last_trade)
    )
FROM trading_contexts;

-- Create policy violation contexts
INSERT INTO graph_contexts (context_id, context_type, context_description, related_entities, related_relationships, metadata)
SELECT
    'VIOLATION_CONTEXT_' || pv.violation_id,
    'POLICY_VIOLATION',
    'Policy violation: ' || pv.violation_type || ' (' || pv.severity || '). ' ||
    'Customer ' || tpa.customer_name || ' violated ' || pd.title ||
    ' by trading ' || tpa.symbol || ' worth $' || COALESCE(tpa.trade_value, 0) ||
    '. Detection method: ' || pv.detected_by || '. Status: ' || pv.investigation_status,
    ARRAY_CONSTRUCT(
        ('POLICY_' || pv.policy_document_id)::VARCHAR(200),
        ('CUSTOMER_' || COALESCE(tpa.customer_id, 'UNKNOWN'))::VARCHAR(200),
        CASE WHEN tpa.trade_id IS NOT NULL THEN ('TRADE_' || tpa.trade_id)::VARCHAR(200) ELSE NULL END
    ),
    ARRAY_CONSTRUCT('GOVERNS'::VARCHAR(200), 'VIOLATES'::VARCHAR(200)),
    OBJECT_CONSTRUCT(
        'violation_id', pv.violation_id,
        'violation_type', pv.violation_type,
        'severity', pv.severity,
        'customer_id', tpa.customer_id,
        'customer_name', tpa.customer_name,
        'policy_title', pd.title,
        'trade_value', tpa.trade_value,
        'detection_method', pv.detected_by,
        'investigation_status', pv.investigation_status
    )
FROM policy_violations pv
JOIN policy_documents pd ON pv.policy_document_id = pd.document_id
LEFT JOIN trade_policy_analysis tpa ON pv.violation_id = tpa.violation_id;

-- =============================================================================
-- GRAPH RAG QUERY FUNCTIONS
-- =============================================================================

-- Create a comprehensive graph view for RAG queries
CREATE OR REPLACE VIEW graph_rag_unified_view AS
SELECT
    'ENTITY' as record_type,
    e.entity_id as id,
    e.entity_type as type,
    e.entity_name as name,
    e.properties,
    NULL as source_id,
    NULL as target_id,
    NULL as relationship_type,
    NULL as relationship_properties,
    e.created_timestamp
FROM graph_entities e

UNION ALL

SELECT
    'RELATIONSHIP' as record_type,
    r.relationship_id as id,
    r.relationship_type as type,
    r.source_entity_id || ' -> ' || r.target_entity_id as name,
    r.relationship_properties as properties,
    r.source_entity_id,
    r.target_entity_id,
    r.relationship_type,
    r.relationship_properties,
    r.created_timestamp
FROM graph_relationships r;

-- Create semantic search view for Graph RAG
CREATE OR REPLACE VIEW graph_rag_semantic_search AS
SELECT
    gc.context_id,
    gc.context_type,
    gc.context_description,
    gc.related_entities,
    gc.related_relationships,
    gc.metadata,
    -- Enriched context with entity details
    ARRAY_AGG(DISTINCT ge.entity_name) as entity_names,
    ARRAY_AGG(DISTINCT ge.entity_type) as entity_types,
    -- Relationship details
    ARRAY_AGG(DISTINCT gr.relationship_type) as relationship_types,
    -- Create enriched description for better RAG retrieval
    gc.context_description ||
    CASE WHEN COUNT(DISTINCT ge.entity_name) > 0
         THEN ' Related entities: ' || ARRAY_TO_STRING(ARRAY_AGG(DISTINCT ge.entity_name), ', ')
         ELSE ''
    END ||
    CASE WHEN COUNT(DISTINCT gr.relationship_type) > 0
         THEN '. Relationship types: ' || ARRAY_TO_STRING(ARRAY_AGG(DISTINCT gr.relationship_type), ', ')
         ELSE ''
    END ||
    '. Metadata: ' || gc.metadata::STRING as enriched_description

FROM graph_contexts gc
LEFT JOIN LATERAL FLATTEN(input => gc.related_entities) f_entities
LEFT JOIN graph_entities ge ON f_entities.value = ge.entity_id
LEFT JOIN LATERAL FLATTEN(input => gc.related_relationships) f_relationships
LEFT JOIN graph_relationships gr ON f_relationships.value = gr.relationship_type
GROUP BY
    gc.context_id, gc.context_type, gc.context_description,
    gc.related_entities, gc.related_relationships, gc.metadata;

-- =============================================================================
-- GRAPH RAG ANALYSIS FUNCTIONS
-- =============================================================================

-- Function to find entity neighborhoods (N-hop connections)
CREATE OR REPLACE VIEW entity_neighborhoods AS
WITH RECURSIVE entity_paths AS (
    -- Base case: direct relationships
    SELECT
        r.source_entity_id as start_entity,
        r.target_entity_id as current_entity,
        r.relationship_type,
        1 as hop_count,
        ARRAY_CONSTRUCT(r.source_entity_id::VARCHAR(200), r.target_entity_id::VARCHAR(200)) as path,
        r.strength
    FROM graph_relationships r

    UNION ALL

    -- Recursive case: extend paths (limit to 3 hops for performance)
    SELECT
        ep.start_entity,
        r.target_entity_id as current_entity,
        r.relationship_type,
        ep.hop_count + 1,
        ARRAY_APPEND(ep.path, r.target_entity_id::VARCHAR(200)) as path,
        ep.strength * r.strength
    FROM entity_paths ep
    JOIN graph_relationships r ON ep.current_entity = r.source_entity_id
    WHERE ep.hop_count < 3
      AND NOT (ARRAY_TO_STRING(ep.path, '|') LIKE '%' || r.target_entity_id || '%') -- Avoid cycles
)
SELECT
    start_entity,
    current_entity as connected_entity,
    hop_count,
    path,
    strength,
    relationship_type
FROM entity_paths;

-- Create advanced graph analytics for RAG
CREATE OR REPLACE VIEW graph_analytics_summary AS
SELECT
    'CUSTOMER_RISK_NETWORK' as analysis_type,
    COUNT(DISTINCT ge.entity_id) as customer_count,
    COUNT(DISTINCT gr.relationship_id) as relationship_count,
    AVG(gr.strength) as avg_relationship_strength,
    OBJECT_CONSTRUCT(
        'high_risk_customers',
        ARRAY_AGG(DISTINCT
            CASE WHEN ge.properties:risk_rating = 'HIGH' THEN ge.entity_name END
        ),
        'pep_customers',
        ARRAY_AGG(DISTINCT
            CASE WHEN ge.properties:is_pep = TRUE THEN ge.entity_name END
        ),
        'coordination_patterns',
        ARRAY_AGG(DISTINCT
            CASE WHEN gr.relationship_type = 'COORDINATES_WITH' THEN
                gr.source_entity_id || ' <-> ' || gr.target_entity_id
            END
        )
    ) as analysis_details
FROM graph_entities ge
LEFT JOIN graph_relationships gr ON ge.entity_id IN (gr.source_entity_id, gr.target_entity_id)
WHERE ge.entity_type = 'CUSTOMER'
GROUP BY analysis_type;

-- =============================================================================
-- CORTEX SEARCH SERVICE FOR GRAPH RAG
-- =============================================================================

-- Create search service for graph contexts
CREATE OR REPLACE CORTEX SEARCH SERVICE graph_rag_search_service
  ON context_description
  ATTRIBUTES context_type, metadata
  WAREHOUSE = COMPUTE_WH
  TARGET_LAG = '1 hour'
  AS (
    SELECT
        context_description,
        context_type,
        context_id,
        metadata
      FROM graph_contexts
  );

-- =============================================================================
-- SAMPLE GRAPH RAG QUERIES
-- =============================================================================

-- Show setup completion
SELECT 'Graph RAG Setup Complete' AS status;
SELECT 1; -- Statement separator

SELECT
    'Graph Statistics' AS component,
    (SELECT COUNT(*) FROM graph_entities) AS entity_count,
    (SELECT COUNT(*) FROM graph_relationships) AS relationship_count,
    (SELECT COUNT(*) FROM graph_contexts) AS context_count;
SELECT 2; -- Statement separator

-- Sample Graph RAG query: Find suspicious trading networks
SELECT
    'Sample: Suspicious Trading Networks' AS query_type,
    source_entity_id,
    target_entity_id,
    relationship_properties:coordination_count AS coordination_count,
    relationship_properties:suspicion_level AS suspicion_level
FROM graph_relationships
WHERE relationship_type = 'COORDINATES_WITH'
  AND relationship_properties:suspicion_level IN ('HIGH', 'MEDIUM')
ORDER BY relationship_properties:coordination_count DESC
LIMIT 5;
SELECT 3; -- Statement separator

-- Sample: Entity neighborhood analysis
SELECT
    'Sample: High-Risk Customer Networks' AS query_type,
    en.start_entity,
    ge.entity_name as start_entity_name,
    en.connected_entity,
    ge2.entity_name as connected_entity_name,
    en.hop_count,
    en.relationship_type
FROM entity_neighborhoods en
JOIN graph_entities ge ON en.start_entity = ge.entity_id
JOIN graph_entities ge2 ON en.connected_entity = ge2.entity_id
WHERE ge.properties:risk_rating = 'HIGH'
  AND en.hop_count <= 2
ORDER BY en.hop_count, en.strength DESC
LIMIT 10;
