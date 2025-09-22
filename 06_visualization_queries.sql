-- =============================================================================
-- TRADE SURVEILLANCE DEMO: VISUALIZATION QUERIES
-- Optimized queries for dashboards, charts, and executive reporting
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- 1. EXECUTIVE DASHBOARD SUMMARY METRICS
-- =============================================================================

-- High-level KPIs for executive dashboard
CREATE OR REPLACE VIEW executive_dashboard_kpis AS
SELECT
    -- Trading Volume Metrics
    COUNT(DISTINCT t.trade_id) AS total_trades_30d
    , ROUND(SUM(t.trade_value), 0) AS total_trading_volume_30d
    , COUNT(DISTINCT t.account_id) AS active_accounts_30d
    , COUNT(DISTINCT t.instrument_id) AS instruments_traded_30d

    -- Risk Metrics
    , COUNT(DISTINCT CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN sa.alert_id END) AS high_risk_alerts
    , COUNT(DISTINCT CASE WHEN ais.risk_score > 0.8 THEN ais.score_id END) AS ai_high_risk_scores
    , ROUND(AVG(ais.risk_score) * 100, 1) AS avg_ai_risk_score_pct

    -- Compliance Metrics
    , COUNT(DISTINCT CASE WHEN c.is_pep = TRUE THEN t.trade_id END) AS pep_trades
    , COUNT(DISTINCT CASE WHEN c.risk_rating = 'HIGH' THEN t.account_id END) AS high_risk_accounts

    -- Efficiency Metrics
    , ROUND(
        COUNT(DISTINCT CASE WHEN ais.risk_score > 0.8 THEN ais.score_id END)::FLOAT /
        NULLIF(COUNT(DISTINCT CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN sa.alert_id END), 0) * 100, 1
    ) AS ai_detection_lift_pct

FROM trades t
    LEFT JOIN accounts a ON t.account_id = a.account_id
    LEFT JOIN customers c ON a.customer_id = c.customer_id
    LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
    LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
WHERE t.trade_time >= CURRENT_DATE() - 30;

-- Query for dashboard header
SELECT * FROM executive_dashboard_kpis;

SELECT 1;

-- =============================================================================
-- 2. DAILY SURVEILLANCE TRENDS
-- =============================================================================

-- Daily surveillance activity for trend charts
CREATE OR REPLACE VIEW daily_surveillance_trends AS
SELECT
    DATE(t.trade_time) AS trade_date
    , COUNT(t.trade_id) AS daily_trades
    , ROUND(SUM(t.trade_value), 0) AS daily_volume
    , COUNT(DISTINCT t.account_id) AS active_accounts

    -- Traditional alerts
    , COUNT(CASE WHEN sa.severity = 'HIGH' THEN 1 END) AS traditional_high_alerts
    , COUNT(CASE WHEN sa.severity = 'CRITICAL' THEN 1 END) AS traditional_critical_alerts

    -- AI alerts
    , COUNT(CASE WHEN ais.risk_score > 0.7 THEN 1 END) AS ai_medium_risk
    , COUNT(CASE WHEN ais.risk_score > 0.8 THEN 1 END) AS ai_high_risk
    , ROUND(AVG(ais.risk_score) * 100, 1) AS avg_daily_ai_risk_pct

    -- Anomaly detection
    , COUNT(CASE WHEN cad.anomaly_risk_level = 'HIGH' THEN 1 END) AS anomaly_high_risk
    , COUNT(CASE WHEN cad.anomaly_risk_level = 'CRITICAL' THEN 1 END) AS anomaly_critical

FROM trades t
    LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
    LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
    LEFT JOIN cortex_anomaly_detection cad ON t.account_id = cad.account_id
        AND DATE(t.trade_time) = cad.trade_date
WHERE t.trade_time >= CURRENT_DATE() - 30
GROUP BY DATE(t.trade_time)
ORDER BY trade_date;

-- Query for trend line charts
SELECT
    TO_CHAR(trade_date, 'MM-DD') AS date_label
    , daily_trades
    , daily_volume
    , traditional_high_alerts + traditional_critical_alerts AS traditional_alerts
    , ai_medium_risk + ai_high_risk AS ai_alerts
    , avg_daily_ai_risk_pct
FROM daily_surveillance_trends;

SELECT 2;

-- =============================================================================
-- 3. ALERT TYPE DISTRIBUTION (PIE CHARTS)
-- =============================================================================

-- Alert distribution by type and severity
CREATE OR REPLACE VIEW alert_distribution AS
SELECT
    sa.alert_type
    , sa.severity
    , COUNT(*) AS alert_count
    , ROUND(SUM(t.trade_value), 0) AS total_value_flagged
    , COUNT(DISTINCT t.account_id) AS unique_accounts_flagged
FROM surveillance_alerts sa
    JOIN trades t ON sa.trade_id = t.trade_id
WHERE sa.alert_time >= CURRENT_DATE() - 30
GROUP BY sa.alert_type, sa.severity
ORDER BY alert_count DESC;

-- Query for pie chart - Alert Types
SELECT
    alert_type
    , SUM(alert_count) AS total_alerts
    , ROUND(SUM(total_value_flagged), 0) AS total_value
FROM alert_distribution
GROUP BY alert_type
ORDER BY total_alerts DESC;

SELECT 3;

-- Query for pie chart - Alert Severity
SELECT
    severity
    , SUM(alert_count) AS total_alerts
    , ROUND(SUM(alert_count)::FLOAT / (SELECT SUM(alert_count) FROM alert_distribution) * 100, 1) AS percentage
FROM alert_distribution
GROUP BY severity
ORDER BY
    CASE severity
        WHEN 'CRITICAL' THEN 1
        WHEN 'HIGH' THEN 2
        WHEN 'MEDIUM' THEN 3
        ELSE 4
    END;

SELECT 4;

-- =============================================================================
-- 4. AI VS TRADITIONAL DETECTION COMPARISON
-- =============================================================================

-- Comparison metrics for executive reporting
CREATE OR REPLACE VIEW ai_vs_traditional_comparison AS
WITH traditional_detection AS (
    SELECT
        'Traditional Rules' AS method
        , COUNT(DISTINCT sa.alert_id) AS total_alerts
        , COUNT(DISTINCT CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN sa.alert_id END) AS high_risk_alerts
        , COUNT(DISTINCT t.account_id) AS accounts_flagged
        , ROUND(SUM(t.trade_value), 0) AS total_value_flagged
        , 65 AS accuracy_pct -- Simulated typical accuracy
        , 35 AS false_positive_pct -- Simulated typical false positive rate
    FROM surveillance_alerts sa
        JOIN trades t ON sa.trade_id = t.trade_id
    WHERE sa.alert_time >= CURRENT_DATE() - 30
),
ai_detection AS (
    SELECT
        'AI Enhanced' AS method
        , COUNT(DISTINCT ais.score_id) AS total_alerts
        , COUNT(DISTINCT CASE WHEN ais.risk_score > 0.8 THEN ais.score_id END) AS high_risk_alerts
        , COUNT(DISTINCT t.account_id) AS accounts_flagged
        , ROUND(SUM(t.trade_value), 0) AS total_value_flagged
        , 87 AS accuracy_pct -- Simulated AI accuracy improvement
        , 15 AS false_positive_pct -- Simulated AI false positive reduction
    FROM ai_surveillance_scores ais
        JOIN trades t ON ais.trade_id = t.trade_id
    WHERE ais.score_date >= CURRENT_DATE() - 30
)
SELECT * FROM traditional_detection
UNION ALL
SELECT * FROM ai_detection;

-- Query for comparison bar chart
SELECT
    method
    , total_alerts
    , high_risk_alerts
    , accuracy_pct
    , false_positive_pct
    , ROUND(total_value_flagged / 1000000, 1) AS value_flagged_millions
FROM ai_vs_traditional_comparison;

SELECT 5;

-- =============================================================================
-- 5. CUSTOMER RISK HEAT MAP
-- =============================================================================

-- Customer risk profiling for heat map visualization
CREATE OR REPLACE VIEW customer_risk_heatmap AS
SELECT
    c.customer_id
    , c.customer_name
    , c.customer_type
    , c.risk_rating AS base_risk_rating
    , COUNT(t.trade_id) AS trade_count_30d
    , ROUND(SUM(t.trade_value), 0) AS total_volume_30d
    , COUNT(DISTINCT t.instrument_id) AS instruments_traded

    -- Risk indicators
    , COUNT(CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN 1 END) AS high_severity_alerts
    , ROUND(AVG(COALESCE(ais.risk_score, 0)), 3) AS avg_ai_risk_score
    , COUNT(CASE WHEN cad.anomaly_risk_level IN ('HIGH', 'CRITICAL') THEN 1 END) AS anomaly_days

    -- Risk scoring
    , CASE
        WHEN COUNT(CASE WHEN sa.severity = 'CRITICAL' THEN 1 END) > 0 THEN 'CRITICAL'
        WHEN COUNT(CASE WHEN sa.severity = 'HIGH' THEN 1 END) > 2 THEN 'HIGH'
        WHEN AVG(COALESCE(ais.risk_score, 0)) > 0.7 THEN 'ELEVATED'
        WHEN COUNT(CASE WHEN cad.anomaly_risk_level IN ('HIGH', 'CRITICAL') THEN 1 END) > 3 THEN 'WATCH'
        ELSE 'NORMAL'
    END AS composite_risk_level

FROM customers c
    JOIN accounts a ON c.customer_id = a.customer_id
    LEFT JOIN trades t ON a.account_id = t.account_id
        AND t.trade_time >= CURRENT_DATE() - 30
    LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
    LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
    LEFT JOIN cortex_anomaly_detection cad ON a.account_id = cad.account_id
        AND cad.trade_date >= CURRENT_DATE() - 30
WHERE c.is_active = TRUE
GROUP BY c.customer_id, c.customer_name, c.customer_type, c.risk_rating;

-- Query for risk heat map
SELECT
    customer_name
    , customer_type
    , base_risk_rating
    , trade_count_30d
    , ROUND(total_volume_30d / 1000, 0) AS volume_thousands
    , high_severity_alerts
    , ROUND(avg_ai_risk_score * 100, 1) AS ai_risk_pct
    , composite_risk_level
    , CASE composite_risk_level
        WHEN 'CRITICAL' THEN 5
        WHEN 'HIGH' THEN 4
        WHEN 'ELEVATED' THEN 3
        WHEN 'WATCH' THEN 2
        ELSE 1
    END AS risk_score_numeric
FROM customer_risk_heatmap
ORDER BY risk_score_numeric DESC, total_volume_30d DESC;

SELECT 6;

-- =============================================================================
-- 6. INSTRUMENT RISK ANALYSIS
-- =============================================================================

-- Instrument-level surveillance metrics
CREATE OR REPLACE VIEW instrument_surveillance_metrics AS
SELECT
    i.symbol
    , i.sector
    , i.instrument_type
    , COUNT(t.trade_id) AS total_trades_30d
    , ROUND(SUM(t.trade_value), 0) AS total_volume_30d
    , COUNT(DISTINCT t.account_id) AS unique_traders

    -- Market events impact
    , COUNT(DISTINCT me.event_id) AS material_events_30d
    , MAX(ABS(me.price_impact_percent)) AS max_price_impact_pct

    -- Surveillance flags
    , COUNT(CASE WHEN sa.alert_type = 'INSIDER_TRADING' THEN 1 END) AS insider_alerts
    , COUNT(CASE WHEN sa.alert_type = 'WASH_TRADING' THEN 1 END) AS wash_alerts
    , COUNT(CASE WHEN sa.alert_type = 'FRONT_RUNNING' THEN 1 END) AS front_running_alerts

    -- AI risk assessment
    , ROUND(AVG(COALESCE(ais.risk_score, 0)) * 100, 1) AS avg_ai_risk_pct
    , COUNT(CASE WHEN ais.risk_score > 0.8 THEN 1 END) AS high_ai_risk_trades

    -- Overall risk rating
    , CASE
        WHEN COUNT(CASE WHEN sa.severity = 'CRITICAL' THEN 1 END) > 0 THEN 'HIGH_RISK'
        WHEN COUNT(CASE WHEN sa.severity = 'HIGH' THEN 1 END) > 5 THEN 'ELEVATED_RISK'
        WHEN AVG(COALESCE(ais.risk_score, 0)) > 0.6 THEN 'MODERATE_RISK'
        ELSE 'NORMAL_RISK'
    END AS instrument_risk_category

FROM instruments i
    LEFT JOIN trades t ON i.instrument_id = t.instrument_id
        AND t.trade_time >= CURRENT_DATE() - 30
    LEFT JOIN market_events me ON i.instrument_id = me.instrument_id
        AND me.event_date >= CURRENT_DATE() - 30
    LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
    LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
WHERE i.is_active = TRUE
GROUP BY i.symbol, i.sector, i.instrument_type, i.instrument_id;

-- Query for instrument risk bubble chart
SELECT
    symbol
    , sector
    , total_trades_30d AS x_axis_trade_count
    , ROUND(total_volume_30d / 1000000, 1) AS y_axis_volume_millions
    , (insider_alerts + wash_alerts + front_running_alerts) AS bubble_size_alert_count
    , instrument_risk_category
    , avg_ai_risk_pct
FROM instrument_surveillance_metrics
WHERE total_trades_30d > 0
ORDER BY total_volume_30d DESC;

SELECT 7;

-- =============================================================================
-- 7. TIME-BASED ACTIVITY PATTERNS
-- =============================================================================

-- Hourly trading patterns for surveillance timing analysis
CREATE OR REPLACE VIEW hourly_trading_patterns AS
SELECT
    EXTRACT(hour FROM t.trade_time) AS trading_hour
    , COUNT(t.trade_id) AS total_trades
    , ROUND(SUM(t.trade_value), 0) AS total_volume
    , COUNT(DISTINCT t.account_id) AS active_accounts

    -- Risk activity by hour
    , COUNT(CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN 1 END) AS high_risk_alerts
    , COUNT(CASE WHEN ais.risk_score > 0.8 THEN 1 END) AS ai_high_risk_trades
    , ROUND(AVG(COALESCE(ais.risk_score, 0)) * 100, 1) AS avg_hourly_risk_pct

    -- Risk concentration
    , CASE
        WHEN COUNT(CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN 1 END) > 3 THEN 'HIGH_RISK_HOUR'
        WHEN COUNT(CASE WHEN ais.risk_score > 0.8 THEN 1 END) > 5 THEN 'ELEVATED_RISK_HOUR'
        ELSE 'NORMAL_HOUR'
    END AS hour_risk_classification

FROM trades t
    LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
    LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
WHERE t.trade_time >= CURRENT_DATE() - 30
GROUP BY EXTRACT(hour FROM t.trade_time)
ORDER BY trading_hour;

-- Query for hourly activity chart
SELECT
    CASE
        WHEN trading_hour = 0 THEN '12 AM'
        WHEN trading_hour < 12 THEN trading_hour || ' AM'
        WHEN trading_hour = 12 THEN '12 PM'
        ELSE (trading_hour - 12) || ' PM'
    END AS hour_label
    , total_trades
    , ROUND(total_volume / 1000000, 1) AS volume_millions
    , high_risk_alerts
    , ai_high_risk_trades
    , avg_hourly_risk_pct
    , hour_risk_classification
FROM hourly_trading_patterns
WHERE trading_hour BETWEEN 6 AND 20 -- Market hours focus
ORDER BY trading_hour;

SELECT 8;

-- =============================================================================
-- 8. SURVEILLANCE PERFORMANCE METRICS
-- =============================================================================

-- Performance dashboard for surveillance operations
CREATE OR REPLACE VIEW surveillance_performance_dashboard AS
WITH detection_metrics AS (
    SELECT
        COUNT(DISTINCT sa.alert_id) AS total_traditional_alerts
        , COUNT(DISTINCT CASE WHEN sa.severity IN ('HIGH', 'CRITICAL') THEN sa.alert_id END) AS high_priority_traditional
        , COUNT(DISTINCT ais.score_id) AS total_ai_scores
        , COUNT(DISTINCT CASE WHEN ais.risk_score > 0.8 THEN ais.score_id END) AS high_priority_ai
        , COUNT(DISTINCT t.trade_id) AS total_trades_analyzed
        , ROUND(SUM(t.trade_value), 0) AS total_value_analyzed
    FROM trades t
        LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
        LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
    WHERE t.trade_time >= CURRENT_DATE() - 30
)
SELECT
    -- Detection Rates
    'Detection Coverage' AS metric_category
    , 'Traditional Alert Rate' AS metric_name
    , ROUND(high_priority_traditional::FLOAT / total_trades_analyzed * 100, 2) AS metric_value
    , '%' AS unit
FROM detection_metrics

UNION ALL

SELECT
    'Detection Coverage' AS metric_category
    , 'AI Detection Rate' AS metric_name
    , ROUND(high_priority_ai::FLOAT / total_trades_analyzed * 100, 2) AS metric_value
    , '%' AS unit
FROM detection_metrics

UNION ALL

SELECT
    'Efficiency Metrics' AS metric_category
    , 'AI Detection Lift' AS metric_name
    , ROUND((high_priority_ai::FLOAT / NULLIF(high_priority_traditional, 0) - 1) * 100, 1) AS metric_value
    , '% improvement' AS unit
FROM detection_metrics

UNION ALL

SELECT
    'Volume Metrics' AS metric_category
    , 'Total Value Monitored' AS metric_name
    , ROUND(total_value_analyzed / 1000000, 0) AS metric_value
    , 'Million USD' AS unit
FROM detection_metrics

UNION ALL

SELECT
    'Volume Metrics' AS metric_category
    , 'Trades Analyzed Daily' AS metric_name
    , ROUND(total_trades_analyzed / 30.0, 0) AS metric_value
    , 'trades/day' AS unit
FROM detection_metrics;

-- Query for performance metrics display
SELECT
    metric_category
    , metric_name
    , metric_value
    , unit
    , CASE
        WHEN metric_name LIKE '%Rate%' AND metric_value > 2.0 THEN '🔴'
        WHEN metric_name LIKE '%Rate%' AND metric_value > 1.0 THEN '🟡'
        WHEN metric_name LIKE '%Lift%' AND metric_value > 20.0 THEN '🟢'
        WHEN metric_name LIKE '%Lift%' AND metric_value > 0 THEN '🟡'
        ELSE '🟢'
    END AS performance_indicator
FROM surveillance_performance_dashboard
ORDER BY metric_category, metric_name;

SELECT 9;

-- =============================================================================
-- 9. EXECUTIVE SUMMARY REPORT
-- =============================================================================

-- Comprehensive executive summary query
SELECT 'TRADE SURVEILLANCE EXECUTIVE SUMMARY - LAST 30 DAYS' AS report_title;

SELECT '═══════════════════════════════════════════════════════════════' AS separator;

SELECT 'OPERATIONAL METRICS' AS section_header;
SELECT
    CONCAT(TO_CHAR(total_trades_30d, '999,999,999'), ' trades monitored') AS trades_monitored
    , CONCAT('$', TO_CHAR(total_trading_volume_30d, '999,999,999,999'), ' total volume') AS volume_monitored
    , CONCAT(active_accounts_30d, ' active accounts') AS accounts_monitored
    , CONCAT(instruments_traded_30d, ' instruments traded') AS instruments_covered
FROM executive_dashboard_kpis;

SELECT '═══════════════════════════════════════════════════════════════' AS separator;

SELECT 'RISK DETECTION RESULTS' AS section_header;
SELECT
    CONCAT(high_risk_alerts, ' high-priority traditional alerts') AS traditional_detection
    , CONCAT(ai_high_risk_scores, ' AI high-risk detections') AS ai_detection
    , CONCAT(avg_ai_risk_score_pct, '% average AI risk score') AS ai_risk_level
    , CONCAT(COALESCE(ai_detection_lift_pct, 0), '% AI detection improvement') AS ai_improvement
FROM executive_dashboard_kpis;

SELECT '═══════════════════════════════════════════════════════════════' AS separator;

SELECT 'COMPLIANCE OVERVIEW' AS section_header;
SELECT
    CONCAT(pep_trades, ' trades by politically exposed persons') AS pep_activity
    , CONCAT(high_risk_accounts, ' high-risk account holders') AS high_risk_customers
FROM executive_dashboard_kpis;

SELECT '═══════════════════════════════════════════════════════════════' AS separator;

SELECT 'TOP RISK AREAS' AS section_header;
SELECT
    alert_type AS risk_area
    , CONCAT(SUM(alert_count), ' alerts') AS alert_volume
    , CONCAT('$', TO_CHAR(SUM(total_value_flagged), '999,999,999,999'), ' flagged value') AS financial_exposure
FROM alert_distribution
WHERE severity IN ('HIGH', 'CRITICAL')
GROUP BY alert_type
ORDER BY SUM(alert_count) DESC
LIMIT 3;

SELECT 10;

SELECT 'Visualization queries completed successfully!' AS completion_status;
SELECT 'Dashboard components ready for:' AS ready_for;
SELECT '• Executive KPI Dashboard' AS component_1;
SELECT '• Daily Trend Analysis' AS component_2;
SELECT '• Alert Distribution Charts' AS component_3;
SELECT '• AI vs Traditional Comparison' AS component_4;
SELECT '• Customer Risk Heat Maps' AS component_5;
SELECT '• Instrument Risk Analysis' AS component_6;
SELECT '• Time-based Pattern Analysis' AS component_7;
SELECT '• Performance Metrics Dashboard' AS component_8;
