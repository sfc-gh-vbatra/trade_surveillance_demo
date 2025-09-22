-- =============================================================================
-- 08_POLICY_DOCUMENTS_SETUP.SQL
-- Trade Surveillance Policy Documents and Snowflake Intelligence Demo
-- =============================================================================

-- Create policy documents table for unstructured data analysis
CREATE TABLE IF NOT EXISTS policy_documents (
    document_id VARCHAR(50) PRIMARY KEY,
    document_type VARCHAR(50),
    title VARCHAR(200),
    content TEXT,
    effective_date DATE,
    version VARCHAR(10),
    department VARCHAR(50),
    approval_status VARCHAR(20),
    created_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP()
);

-- Insert comprehensive policy documents
INSERT INTO policy_documents (document_id, document_type, title, content, effective_date, version, department, approval_status) VALUES
('POL-001', 'INSIDER_TRADING', 'Insider Trading Prevention Policy',
'POLICY STATEMENT: All employees, officers, directors, and associated persons are prohibited from trading in securities while in possession of material non-public information.

SCOPE: This policy applies to all personnel with access to material non-public information regarding publicly traded companies.

DEFINITIONS:
- Material Information: Information that a reasonable investor would consider important in making investment decisions
- Non-public Information: Information not disclosed to the general public through proper channels
- Trading: Buying, selling, or recommending securities transactions

PROHIBITED ACTIVITIES:
1. Trading on material non-public information
2. Sharing material non-public information with unauthorized parties
3. Tipping others who may trade on such information
4. Trading within 48 hours of material announcements

DETECTION THRESHOLDS:
- Trades exceeding $100,000 within 72 hours of material events
- Unusual trading patterns by politically exposed persons (PEPs)
- Concentrated positions before earnings announcements
- Trading by employees with access to confidential information

PENALTIES: Violations may result in civil and criminal penalties, including fines up to $5 million and imprisonment up to 20 years.',
'2024-01-01', 'v3.1', 'Compliance', 'APPROVED'),

('POL-002', 'WASH_TRADING', 'Wash Trading and Market Manipulation Policy',
'POLICY STATEMENT: Wash trading, matched orders, and other forms of market manipulation are strictly prohibited.

DEFINITIONS:
- Wash Trading: Simultaneous or near-simultaneous purchase and sale of the same security by the same beneficial owner
- Matched Orders: Coordinated trading between parties to create artificial market activity
- Market Manipulation: Intentional actions to artificially affect security prices

PROHIBITED ACTIVITIES:
1. Wash sales with intent to create misleading trading volume
2. Coordinated trading to manipulate prices
3. Layering or spoofing orders
4. Cross-trading between related accounts

DETECTION CRITERIA:
- Same quantity trades in opposite directions within 30 minutes
- Trading between accounts with common beneficial ownership
- Repeated cancellation of large orders
- Unusual correlation in trading patterns between accounts

MONITORING THRESHOLDS:
- Trades of identical size and price within 5-minute windows
- Cross-account trading exceeding $500,000 daily volume
- Order-to-trade ratios exceeding 10:1

REPORTING: All suspicious activities must be reported to compliance within 24 hours.',
'2024-01-01', 'v2.3', 'Market Oversight', 'APPROVED'),

('POL-003', 'POSITION_LIMITS', 'Position Limits and Concentration Risk Policy',
'POLICY STATEMENT: Trading limits are established to prevent excessive concentration risk and ensure market stability.

POSITION LIMITS BY ENTITY TYPE:
- Individual Traders: $10 million per security, $50 million aggregate
- Institutional Clients: $100 million per security, $500 million aggregate
- Proprietary Trading: $25 million per security, $200 million aggregate
- High-Risk Securities: 50% of standard limits

CONCENTRATION LIMITS:
- Maximum 15% of portfolio in single security
- Maximum 25% of portfolio in single sector
- Maximum 40% of average daily volume per security

MONITORING REQUIREMENTS:
- Real-time position monitoring
- Daily limit compliance verification
- Weekly concentration risk reporting
- Monthly stress testing

ESCALATION PROCEDURES:
- 80% of limit: Warning notification
- 90% of limit: Approval required for new positions
- 95% of limit: Automatic position reduction
- 100% of limit: Trading halt and mandatory reduction

EXCEPTIONS: Limited exceptions may be granted for hedging strategies with prior compliance approval.',
'2024-01-01', 'v1.8', 'Risk Management', 'APPROVED'),

('POL-004', 'AML_SURVEILLANCE', 'Anti-Money Laundering Surveillance Policy',
'POLICY STATEMENT: Comprehensive monitoring of trading activities to detect potential money laundering and terrorist financing.

SUSPICIOUS ACTIVITY INDICATORS:
1. Structuring: Breaking large transactions into smaller amounts
2. Rapid Movement: Quick deposits followed by immediate trading
3. Round Trip: Frequent buying and selling with minimal economic purpose
4. Geographic Risk: Trading from high-risk jurisdictions
5. Beneficial Ownership: Unclear or complex ownership structures

RED FLAGS:
- Cash transactions exceeding $10,000
- Wire transfers from sanctioned countries
- Trading patterns inconsistent with customer profile
- Reluctance to provide identification or source of funds
- Transactions with no apparent business purpose

MONITORING THRESHOLDS:
- Single transactions: $10,000+
- Aggregate daily activity: $25,000+
- Monthly activity increases: 300%+ from baseline
- Cross-border transactions: All amounts

ENHANCED DUE DILIGENCE:
Required for:
- Politically Exposed Persons (PEPs)
- High-risk geographic locations
- Cash-intensive businesses
- Clients with adverse media coverage

REPORTING REQUIREMENTS:
- Suspicious Activity Reports (SARs) within 30 days
- Currency Transaction Reports (CTRs) within 15 days
- Internal escalation within 24 hours of detection',
'2024-01-01', 'v4.2', 'AML Compliance', 'APPROVED'),

('POL-005', 'AI_GOVERNANCE', 'Artificial Intelligence in Trading Surveillance Policy',
'POLICY STATEMENT: Governance framework for AI and machine learning systems used in trade surveillance and compliance monitoring.

AI SYSTEM REQUIREMENTS:
1. Explainability: All AI decisions must be interpretable and auditable
2. Validation: Regular model performance testing and validation
3. Bias Testing: Quarterly assessment for discriminatory outcomes
4. Human Oversight: Final decisions require human review for high-risk cases

MODEL GOVERNANCE:
- Model Risk Management Committee oversight
- Quarterly model performance reviews
- Annual comprehensive model validation
- Change management for model updates

EXPLAINABILITY STANDARDS:
- Feature importance documentation
- Decision pathway transparency
- Confidence interval reporting
- Model limitations disclosure

DATA QUALITY:
- Training data representativeness
- Data lineage documentation
- Regular data quality assessment
- Bias detection in training datasets

MONITORING AND ALERTING:
- Real-time model performance monitoring
- Automated drift detection
- Performance degradation alerts
- Model accuracy thresholds: >85% precision, >90% recall

ETHICAL CONSIDERATIONS:
- Fair and unbiased treatment of all customers
- Privacy protection in AI processing
- Transparent communication about AI usage
- Regular ethical AI audits',
'2024-01-01', 'v1.1', 'AI Governance', 'APPROVED');

-- Create policy violations table to link violations to specific policies
CREATE TABLE IF NOT EXISTS policy_violations (
    violation_id VARCHAR(50) PRIMARY KEY,
    trade_id VARCHAR(50),
    account_id VARCHAR(50),
    policy_document_id VARCHAR(50),
    violation_type VARCHAR(100),
    severity VARCHAR(20),
    description TEXT,
    detected_by VARCHAR(50),
    detection_time TIMESTAMP,
    investigation_status VARCHAR(30),
    resolution_notes TEXT,
    FOREIGN KEY (policy_document_id) REFERENCES policy_documents(document_id)
);

-- Insert sample policy violations
INSERT INTO policy_violations VALUES
('VIO-001', 'TRADE_INS_001', 'ACC_PEP_001', 'POL-001', 'Insider Trading - Event Timing', 'CRITICAL',
 'PEP customer traded $750,000 in NVDA shares 18 hours before earnings announcement. Trade value exceeded threshold and timing violated 48-hour restriction.',
 'AI_SURVEILLANCE_MODEL', CURRENT_TIMESTAMP() - INTERVAL '2 days', 'UNDER_INVESTIGATION', 'Escalated to compliance team for detailed review'),

('VIO-002', 'TRADE_WASH_001', 'ACC_WASH_001', 'POL-002', 'Wash Trading - Matched Orders', 'HIGH',
 'Identical quantity trades (1000 shares) executed in opposite directions within 5 minutes. Pattern detected across multiple securities suggesting coordinated wash trading.',
 'TRADITIONAL_RULES', CURRENT_TIMESTAMP() - INTERVAL '1 day', 'CLOSED', 'Confirmed wash trading pattern. Customer accounts suspended pending investigation'),

('VIO-003', 'TRADE_POS_001', 'ACC_INST_005', 'POL-003', 'Position Limit Violation', 'MEDIUM',
 'Account exceeded 90% of single security position limit. Total AAPL holdings reached $95M against $100M limit.',
 'RISK_MONITORING', CURRENT_TIMESTAMP() - INTERVAL '3 hours', 'MONITORING', 'Customer notified. Position reduction plan required within 48 hours'),

('VIO-004', 'TRADE_AML_001', 'ACC_HIGH_001', 'POL-004', 'Structuring - Large Cash Deposits', 'HIGH',
 'Pattern of cash deposits just under $10,000 threshold followed by immediate trading activity. Total structured amount: $45,000 over 5 days.',
 'AML_SURVEILLANCE', CURRENT_TIMESTAMP() - INTERVAL '6 hours', 'SAR_FILED', 'Suspicious Activity Report filed. Enhanced monitoring activated'),

('VIO-005', 'TRADE_AI_001', 'ACC_ALGO_003', 'POL-005', 'AI Model Confidence Below Threshold', 'LOW',
 'AI insider trading model returned confidence score of 82%, below required 85% threshold for automated action. Human review required.',
 'AI_QUALITY_MONITOR', CURRENT_TIMESTAMP() - INTERVAL '1 hour', 'PENDING_REVIEW', 'Queued for compliance analyst review. Model may require recalibration');

-- Create view linking trades to policy violations for comprehensive analysis
CREATE OR REPLACE VIEW trade_policy_analysis AS
SELECT
    t.trade_id,
    t.account_id,
    c.customer_id,
    c.customer_name,
    c.risk_rating,
    c.is_pep,
    t.instrument_id,
    i.symbol,
    t.trade_value,
    t.trade_time,
    t.side,
    pv.violation_id,
    pv.policy_document_id,
    pd.title AS policy_title,
    pd.document_type,
    pv.violation_type,
    pv.severity,
    pv.description AS violation_description,
    pv.detected_by,
    pv.detection_time,
    pv.investigation_status,
    -- AI risk scores from existing models
    COALESCE(ai.insider_trading_probability, 0) AS ai_insider_risk,
    COALESCE(anom.anomaly_score, 0) AS ai_anomaly_score
FROM trades t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    JOIN instruments i ON t.instrument_id = i.instrument_id
    LEFT JOIN policy_violations pv ON t.trade_id = pv.trade_id
    LEFT JOIN policy_documents pd ON pv.policy_document_id = pd.document_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.ai_insider_trading_model ai ON t.trade_id = ai.trade_id
    LEFT JOIN TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.cortex_anomaly_detection anom ON t.account_id = anom.account_id
        AND DATE(t.trade_time) = anom.trade_date
WHERE t.trade_time >= CURRENT_DATE() - 14;

-- Create Snowflake Intelligence semantic view for natural language queries
CREATE OR REPLACE VIEW compliance_intelligence_semantic AS
SELECT
    'TRADE_SURVEILLANCE_OVERVIEW' AS semantic_context,
    'This view provides comprehensive trade surveillance data for natural language analysis.
     Use this to answer questions about trading patterns, policy violations, risk assessment,
     and compliance monitoring. The data includes customer information, trading activity,
     AI-generated risk scores, and policy violation details.' AS description,
    COUNT(DISTINCT tpa.trade_id) AS total_trades_monitored,
    COUNT(DISTINCT tpa.account_id) AS total_accounts_monitored,
    COUNT(DISTINCT tpa.violation_id) AS total_violations_detected,
    SUM(tpa.trade_value) AS total_trading_volume,
    AVG(tpa.ai_insider_risk) AS average_insider_risk_score,
    AVG(tpa.ai_anomaly_score) AS average_anomaly_score,
    COUNT(CASE WHEN tpa.severity = 'CRITICAL' THEN 1 END) AS critical_violations,
    COUNT(CASE WHEN tpa.severity = 'HIGH' THEN 1 END) AS high_violations,
    COUNT(CASE WHEN tpa.is_pep = TRUE THEN 1 END) AS pep_customer_trades,
    COUNT(CASE WHEN tpa.document_type = 'INSIDER_TRADING' THEN 1 END) AS insider_trading_violations,
    COUNT(CASE WHEN tpa.document_type = 'WASH_TRADING' THEN 1 END) AS wash_trading_violations,
    COUNT(CASE WHEN tpa.document_type = 'POSITION_LIMITS' THEN 1 END) AS position_limit_violations,
    COUNT(CASE WHEN tpa.document_type = 'AML_SURVEILLANCE' THEN 1 END) AS aml_violations
FROM trade_policy_analysis tpa;

-- Show results
SELECT 'Policy Documents Created' AS status, COUNT(*) AS document_count FROM policy_documents;
SELECT 1; -- Statement separator for Snowflake API

SELECT 'Policy Violations Recorded' AS status, COUNT(*) AS violation_count FROM policy_violations;
SELECT 2; -- Statement separator

SELECT 'Trade-Policy Analysis View Ready' AS status, COUNT(*) AS total_records FROM trade_policy_analysis;
SELECT 3; -- Statement separator

-- Display sample policy document content for Snowflake Intelligence demo
SELECT
    document_type,
    title,
    LEFT(content, 200) || '...' AS content_preview,
    effective_date,
    version
FROM policy_documents
ORDER BY document_type;
