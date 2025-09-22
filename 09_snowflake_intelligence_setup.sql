-- =============================================================================
-- 09_SNOWFLAKE_INTELLIGENCE_SETUP.SQL
-- Snowflake Intelligence Agents for Trade Surveillance Demo
-- =============================================================================

-- =============================================================================
-- SNOWFLAKE INTELLIGENCE SETUP (Following Official Documentation)
-- =============================================================================

-- Step 1: Create the required database and schema for Snowflake Intelligence
CREATE DATABASE IF NOT EXISTS snowflake_intelligence;
GRANT USAGE ON DATABASE snowflake_intelligence TO ROLE PUBLIC;

CREATE SCHEMA IF NOT EXISTS snowflake_intelligence.agents;
GRANT USAGE ON SCHEMA snowflake_intelligence.agents TO ROLE PUBLIC;

-- Step 2: Create a role for surveillance intelligence operations
CREATE ROLE IF NOT EXISTS SURVEILLANCE_INTELLIGENCE_ROLE;

-- Step 3: Grant Cortex privileges to the surveillance intelligence role
GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;

-- Step 4: Grant CREATE AGENT privilege on the agents schema
GRANT CREATE AGENT ON SCHEMA snowflake_intelligence.agents TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;

-- Step 5: Grant access to the trade surveillance database and schema
GRANT USAGE ON DATABASE TRADE_SURVEILLANCE_DEMO TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;
GRANT USAGE ON SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;

-- Step 6: Grant SELECT privileges on all tables and views needed for agents
GRANT SELECT ON ALL TABLES IN SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;

-- Step 7: Grant SELECT on future tables and views
GRANT SELECT ON FUTURE TABLES IN SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;
GRANT SELECT ON FUTURE VIEWS IN SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;

-- Step 8: Set up warehouse access
GRANT USAGE ON WAREHOUSE COMPUTE_WH TO ROLE SURVEILLANCE_INTELLIGENCE_ROLE;

-- Use the surveillance intelligence database
USE DATABASE snowflake_intelligence;
USE SCHEMA agents;

-- =============================================================================
-- SEMANTIC VIEWS FOR SNOWFLAKE INTELLIGENCE AGENTS
-- =============================================================================

-- Create semantic view for trade surveillance overview
-- This view will be used by Snowflake Intelligence agents
CREATE OR REPLACE VIEW snowflake_intelligence.agents.trade_surveillance_semantic AS
SELECT
    'TRADE_SURVEILLANCE_DATA' AS semantic_context,
    'This view contains comprehensive trade surveillance data including customer information,
     trading activity, policy violations, AI risk scores, and compliance metrics.
     Use this to answer questions about trading patterns, risk assessment,
     policy compliance, and surveillance effectiveness.' AS semantic_description,

    -- Trade information
    t.trade_id,
    t.account_id,
    c.customer_name,
    c.customer_type,
    c.risk_rating,
    c.is_pep AS is_politically_exposed_person,

    -- Trade details
    i.symbol,
    i.sector,
    t.trade_value,
    t.quantity,
    t.price,
    t.side AS trade_direction,
    t.trade_time,
    t.trader_id,

    -- Risk metrics
    COALESCE(ai.insider_trading_probability, 0) AS ai_insider_risk_probability,
    COALESCE(ai.traditional_risk_score, 0) AS traditional_risk_score,
    COALESCE(anom.anomaly_score, 0) AS anomaly_score,
    COALESCE(anom.anomaly_risk_level, 'LOW') AS anomaly_risk_level,

    -- Policy violations
    pv.violation_id,
    pv.violation_type,
    pv.severity AS violation_severity,
    pd.document_type AS violated_policy_type,
    pd.title AS violated_policy_title,

    -- Market context
    me.event_type AS market_event_type,
    me.announcement_time AS next_market_event_time,
    CASE
        WHEN me.announcement_time IS NOT NULL
        THEN DATEDIFF(hour, t.trade_time, me.announcement_time)
        ELSE NULL
    END AS hours_to_market_event,

    -- Derived insights
    CASE
        WHEN c.is_pep = TRUE AND t.trade_value > 500000 THEN 'HIGH_PEP_RISK'
        WHEN t.trade_value > 1000000 THEN 'LARGE_TRADE'
        WHEN DATEDIFF(hour, t.trade_time, me.announcement_time) < 48 THEN 'PRE_EVENT_TRADING'
        ELSE 'NORMAL'
    END AS risk_category,

    DATE(t.trade_time) AS trade_date,
    EXTRACT(hour FROM t.trade_time) AS trade_hour,
    EXTRACT(dayofweek FROM t.trade_time) AS trade_day_of_week

FROM TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.trades t
    JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.accounts a ON t.account_id = a.account_id
    JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.customers c ON a.customer_id = c.customer_id
    JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.instruments i ON t.instrument_id = i.instrument_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.ai_insider_trading_model ai ON t.trade_id = ai.trade_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.cortex_anomaly_detection anom
        ON t.account_id = anom.account_id AND DATE(t.trade_time) = anom.trade_date
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.policy_violations pv ON t.trade_id = pv.trade_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.policy_documents pd ON pv.policy_document_id = pd.document_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.market_events me
        ON t.instrument_id = me.instrument_id AND t.trade_time < me.announcement_time

WHERE t.trade_time >= CURRENT_DATE() - 30;

-- Create semantic view for policy and compliance analysis
-- This view will be used by Snowflake Intelligence agents
CREATE OR REPLACE VIEW snowflake_intelligence.agents.compliance_policy_semantic AS
SELECT
    'COMPLIANCE_POLICY_DATA' AS semantic_context,
    'This view contains policy documents, violations, and compliance metrics.
     Use this to answer questions about policy effectiveness, violation trends,
     compliance gaps, and regulatory requirements.' AS semantic_description,

    -- Policy information
    pd.document_id,
    pd.document_type,
    pd.title AS policy_title,
    pd.content AS policy_content,
    pd.effective_date,
    pd.version,
    pd.department,
    pd.approval_status,

    -- Violation information
    pv.violation_id,
    pv.violation_type,
    pv.severity,
    pv.description AS violation_description,
    pv.detected_by AS detection_method,
    pv.detection_time,
    pv.investigation_status,

    -- Related trade information
    tpa.customer_name,
    tpa.symbol,
    tpa.trade_value,
    tpa.trade_time,
    tpa.risk_rating,
    tpa.is_pep,

    -- Aggregated metrics
    COUNT(*) OVER (PARTITION BY pd.document_type) AS violations_by_policy_type,
    COUNT(*) OVER (PARTITION BY pv.severity) AS violations_by_severity,
    COUNT(*) OVER (PARTITION BY DATE(pv.detection_time)) AS daily_violation_count

FROM TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.policy_documents pd
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.policy_violations pv ON pd.document_id = pv.policy_document_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.trade_policy_analysis tpa ON pv.violation_id = tpa.violation_id;

-- =============================================================================
-- SNOWFLAKE INTELLIGENCE AGENTS SETUP
-- =============================================================================

-- Note: The following are example agent configurations
-- In production, create these through the Snowflake Intelligence UI

/*
AGENT 1: Trade Surveillance Analyst
Name: "Trade Surveillance Intelligence Agent"
Description: "Expert AI agent for analyzing trading patterns, detecting violations, and providing compliance insights"
Connected Data Sources:
- trade_surveillance_semantic view
- compliance_policy_semantic view

Sample Instructions:
"You are a trade surveillance expert. Help users understand trading patterns,
identify potential violations, assess risk levels, and ensure regulatory compliance.
Always provide specific data-driven insights and recommendations."

AGENT 2: Compliance Policy Expert
Name: "Policy Compliance Intelligence Agent"
Description: "Specialized agent for policy analysis, violation investigation, and regulatory guidance"
Connected Data Sources:
- compliance_policy_semantic view
- policy_documents table

Sample Instructions:
"You are a compliance policy expert. Help users interpret policies,
investigate violations, assess compliance gaps, and provide regulatory guidance.
Always reference specific policy documents and regulatory requirements."
*/

-- =============================================================================
-- CORTEX SEARCH SERVICE FOR POLICY DOCUMENTS
-- =============================================================================

-- Create Cortex Search Service for policy document analysis
CREATE CORTEX SEARCH SERVICE IF NOT EXISTS policy_document_search
ON policy_content_table
ATTRIBUTES content
WAREHOUSE = COMPUTE_WH;

-- Create table for search service
CREATE OR REPLACE TABLE policy_content_table AS
SELECT
    document_id,
    document_type,
    title,
    content,
    effective_date,
    version,
    department
FROM TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.policy_documents;

-- =============================================================================
-- SAMPLE NATURAL LANGUAGE QUERIES FOR INTELLIGENCE AGENTS
-- =============================================================================

-- Example queries to demonstrate Snowflake Intelligence capabilities:

/*
TRADING PATTERN ANALYSIS:
1. "Show me all PEP customers who traded more than $500K in the last week"
2. "What are the most common insider trading patterns detected by AI?"
3. "Which securities have the highest wash trading risk?"
4. "Analyze trading activity before earnings announcements"

POLICY COMPLIANCE:
5. "Which policy is violated most frequently and why?"
6. "Show me critical violations that need immediate attention"
7. "What are the trends in position limit violations?"
8. "Compare detection rates between AI and traditional methods"

RISK ASSESSMENT:
9. "Identify customers with the highest AI risk scores"
10. "What factors contribute most to insider trading risk?"
11. "Show me anomalies detected in the last 24 hours"
12. "Which accounts show suspicious coordination patterns?"

REGULATORY REPORTING:
13. "Generate a summary of this week's violations for regulatory filing"
14. "What evidence do we have for the highest risk cases?"
15. "Show me investigation status for all critical violations"
16. "Create a compliance dashboard for executive review"
*/

-- =============================================================================
-- INTELLIGENCE DASHBOARDS AND INSIGHTS
-- =============================================================================

-- Pre-built insights for Intelligence agents
CREATE OR REPLACE VIEW snowflake_intelligence.agents.intelligence_insights AS
SELECT
    'SURVEILLANCE_METRICS' AS insight_type,
    'Daily surveillance effectiveness metrics and trends' AS description,

    -- Key metrics
    COUNT(DISTINCT trade_id) AS total_trades_analyzed,
    COUNT(DISTINCT CASE WHEN violation_id IS NOT NULL THEN trade_id END) AS trades_with_violations,
    ROUND(
        COUNT(DISTINCT CASE WHEN violation_id IS NOT NULL THEN trade_id END) * 100.0 /
        NULLIF(COUNT(DISTINCT trade_id), 0), 2
    ) AS violation_detection_rate_pct,

    -- Risk distribution
    COUNT(CASE WHEN ai_insider_risk_probability > 0.8 THEN 1 END) AS high_ai_risk_trades,
    COUNT(CASE WHEN anomaly_risk_level = 'CRITICAL' THEN 1 END) AS critical_anomalies,
    COUNT(CASE WHEN is_politically_exposed_person = TRUE THEN 1 END) AS pep_trades,

    -- Policy violations by type
    COUNT(CASE WHEN violated_policy_type = 'INSIDER_TRADING' THEN 1 END) AS insider_trading_violations,
    COUNT(CASE WHEN violated_policy_type = 'WASH_TRADING' THEN 1 END) AS wash_trading_violations,
    COUNT(CASE WHEN violated_policy_type = 'POSITION_LIMITS' THEN 1 END) AS position_limit_violations,
    COUNT(CASE WHEN violated_policy_type = 'AML_SURVEILLANCE' THEN 1 END) AS aml_violations,

    -- Time-based analysis
    trade_date,
    COUNT(*) AS daily_trade_count,
    AVG(ai_insider_risk_probability) AS avg_daily_risk_score

FROM snowflake_intelligence.agents.trade_surveillance_semantic
WHERE trade_date >= CURRENT_DATE() - 30
GROUP BY trade_date
ORDER BY trade_date DESC;

-- Show setup completion
SELECT 'Snowflake Intelligence Setup Complete' AS status;
SELECT 1; -- Statement separator

SELECT 'Created Semantic Views' AS component, 2 AS view_count;
SELECT 2; -- Statement separator

SELECT 'Intelligence Agents Ready for Configuration' AS next_step;
SELECT 3; -- Statement separator

-- Display sample data for verification
SELECT
    'Sample Trade Surveillance Data' AS data_type,
    COUNT(*) AS record_count,
    COUNT(DISTINCT customer_name) AS unique_customers,
    COUNT(DISTINCT symbol) AS unique_symbols,
    COUNT(DISTINCT violation_type) AS violation_types
FROM snowflake_intelligence.agents.trade_surveillance_semantic;
