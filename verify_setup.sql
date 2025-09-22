-- =============================================================================
-- TRADE SURVEILLANCE DEMO: SETUP VERIFICATION
-- Run this script to verify your demo is ready for Streamlit deployment
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- 1. VERIFY DATABASE OBJECTS EXIST
-- =============================================================================

SELECT 'Database Objects Check' AS verification_step;

-- Check all required tables exist
SELECT
    'Tables' AS object_type,
    COUNT(*) AS count,
    CASE WHEN COUNT(*) >= 9 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'SURVEILLANCE';

-- Check all required views exist
SELECT
    'Views' AS object_type,
    COUNT(*) AS count,
    CASE WHEN COUNT(*) >= 8 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM INFORMATION_SCHEMA.VIEWS
WHERE TABLE_SCHEMA = 'SURVEILLANCE';

-- =============================================================================
-- 2. VERIFY DATA EXISTS
-- =============================================================================

SELECT 'Data Verification Check' AS verification_step;

-- Check core tables have data
SELECT 'trades' AS table_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM trades
UNION ALL
SELECT 'customers' AS table_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM customers
UNION ALL
SELECT 'instruments' AS table_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM instruments
UNION ALL
SELECT 'surveillance_alerts' AS table_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM surveillance_alerts
UNION ALL
SELECT 'ai_surveillance_scores' AS table_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '❌ FAIL' END AS status
FROM ai_surveillance_scores;

-- =============================================================================
-- 3. VERIFY KEY VIEWS WORK
-- =============================================================================

SELECT 'Views Functionality Check' AS verification_step;

-- Test insider trading alerts view
SELECT 'insider_trading_alerts' AS view_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM insider_trading_alerts;

-- Test wash trading detection view
SELECT 'wash_trading_detection' AS view_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM wash_trading_detection;

-- Test AI anomaly detection view
SELECT 'cortex_anomaly_detection' AS view_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM cortex_anomaly_detection;

-- Test customer risk heatmap view
SELECT 'customer_risk_heatmap' AS view_name, COUNT(*) AS record_count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM customer_risk_heatmap;

-- =============================================================================
-- 4. VERIFY SAMPLE SUSPICIOUS PATTERNS
-- =============================================================================

SELECT 'Suspicious Patterns Check' AS verification_step;

-- Check for insider trading patterns
SELECT 'High-risk insider alerts' AS pattern_type, COUNT(*) AS count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM insider_trading_alerts
WHERE insider_risk_level = 'HIGH';

-- Check for wash trading patterns
SELECT 'Critical wash trading' AS pattern_type, COUNT(*) AS count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM wash_trading_detection
WHERE wash_trading_risk = 'CRITICAL';

-- Check for AI anomalies
SELECT 'AI critical anomalies' AS pattern_type, COUNT(*) AS count,
       CASE WHEN COUNT(*) > 0 THEN '✅ PASS' ELSE '⚠️ WARNING' END AS status
FROM cortex_anomaly_detection
WHERE anomaly_risk_level = 'CRITICAL';

-- =============================================================================
-- 4.5. CHECK FOR POTENTIAL DIVISION BY ZERO ISSUES
-- =============================================================================

SELECT 'Division by Zero Prevention Check' AS verification_step;

-- Check if there are enough trades and alerts to avoid division by zero
SELECT
    'Performance Calculations' AS calculation_type,
    COUNT(DISTINCT t.trade_id) AS trade_count,
    COUNT(DISTINCT sa.alert_id) AS alert_count,
    CASE
        WHEN COUNT(DISTINCT t.trade_id) > 0 AND COUNT(DISTINCT sa.alert_id) > 0 THEN '✅ SAFE'
        WHEN COUNT(DISTINCT t.trade_id) > 0 THEN '⚠️ NO ALERTS - Will show 0%'
        ELSE '❌ NO DATA - May cause errors'
    END AS division_safety_status
FROM trades t
LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
WHERE t.trade_time >= CURRENT_DATE() - 30;

-- =============================================================================
-- 5. STREAMLIT READINESS SUMMARY
-- =============================================================================

SELECT 'STREAMLIT DEPLOYMENT READINESS SUMMARY' AS final_check;

WITH readiness_check AS (
    SELECT
        (SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'SURVEILLANCE') AS table_count,
        (SELECT COUNT(*) FROM INFORMATION_SCHEMA.VIEWS WHERE TABLE_SCHEMA = 'SURVEILLANCE') AS view_count,
        (SELECT COUNT(*) FROM trades) AS trade_count,
        (SELECT COUNT(*) FROM customers) AS customer_count,
        (SELECT COUNT(*) FROM surveillance_alerts) AS alert_count
)
SELECT
    CASE
        WHEN table_count >= 9 AND view_count >= 8 AND trade_count > 0 AND customer_count > 0
        THEN '🎉 READY FOR STREAMLIT DEPLOYMENT! 🚀'
        WHEN table_count >= 9 AND view_count >= 8 AND trade_count > 0
        THEN '⚠️ MOSTLY READY - Check alert generation'
        WHEN table_count >= 9 AND trade_count > 0
        THEN '⚠️ VIEWS MISSING - Run missing SQL scripts'
        WHEN table_count > 0
        THEN '❌ DATA MISSING - Run data generation script'
        ELSE '❌ SETUP INCOMPLETE - Run all setup scripts'
    END AS deployment_status,
    table_count || ' tables, ' || view_count || ' views, ' ||
    trade_count || ' trades, ' || alert_count || ' alerts' AS summary
FROM readiness_check;

-- =============================================================================
-- 6. RECOMMENDED ACTIONS
-- =============================================================================

SELECT 'Next Steps' AS guidance;

SELECT
    'If all checks pass:' AS step,
    'Deploy Streamlit app with CREATE STREAMLIT command' AS action
UNION ALL
SELECT
    'If tables missing:' AS step,
    'Run 01_database_setup.sql' AS action
UNION ALL
SELECT
    'If data missing:' AS step,
    'Run 02_sample_data_generation.sql' AS action
UNION ALL
SELECT
    'If views missing:' AS step,
    'Run 03_traditional_surveillance_queries.sql and 04_ai_enhanced_surveillance.sql' AS action
UNION ALL
SELECT
    'If alerts missing:' AS step,
    'Check surveillance_alerts table and regenerate data if needed' AS action;
