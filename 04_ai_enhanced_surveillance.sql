-- =============================================================================
-- TRADE SURVEILLANCE DEMO: AI-ENHANCED SURVEILLANCE WITH SNOWFLAKE CORTEX
-- Demonstrates advanced AI capabilities for financial surveillance
-- =============================================================================
--
-- NOTE: This demo uses simulated AI scoring for portability. In production:
-- 1. CREATE SNOWFLAKE.ML.ANOMALY_DETECTION model_name(...) to train models
-- 2. CREATE SNOWFLAKE.ML.FORECAST model_name(...) for time series forecasting
-- 3. CREATE SNOWFLAKE.ML.CLASSIFICATION model_name(...) for risk classification
-- 4. Use model_name!DETECT_ANOMALIES(), !FORECAST(), !PREDICT() methods
--
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- 1. ANOMALY DETECTION USING CORTEX ML FUNCTIONS
-- =============================================================================

-- Create features for anomaly detection model
CREATE OR REPLACE VIEW trading_features AS
WITH daily_stats AS (
    SELECT
        t.account_id
        , c.customer_name
        , DATE(t.trade_time) AS trade_date
        , COUNT(*) AS daily_trade_count
        , SUM(t.trade_value) AS daily_volume
        , AVG(t.trade_value) AS avg_trade_size
        , STDDEV(t.trade_value) AS trade_size_variance
        , COUNT(DISTINCT t.instrument_id) AS instruments_traded
        , SUM(CASE WHEN t.side = 'BUY' THEN t.trade_value ELSE 0 END) AS buy_volume
        , SUM(CASE WHEN t.side = 'SELL' THEN t.trade_value ELSE 0 END) AS sell_volume
        , AVG(EXTRACT(hour FROM t.trade_time)) AS avg_trading_hour
        , MAX(t.trade_value) AS largest_trade
    FROM trades t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN customers c ON a.customer_id = c.customer_id
    WHERE t.trade_time >= CURRENT_DATE() - 30
    GROUP BY t.account_id, c.customer_name, DATE(t.trade_time)
),
account_baselines AS (
    SELECT
        account_id
        , AVG(daily_trade_count) AS baseline_trade_count
        , AVG(daily_volume) AS baseline_volume
        , AVG(avg_trade_size) AS baseline_trade_size
        , AVG(instruments_traded) AS baseline_instruments
        , STDDEV(daily_volume) AS volume_volatility
    FROM daily_stats
    GROUP BY account_id
)
SELECT
    ds.*
    , ab.baseline_trade_count
    , ab.baseline_volume
    , ab.baseline_trade_size
    , ab.baseline_instruments
    , ab.volume_volatility
    -- Anomaly indicators
    , CASE
        WHEN ds.daily_trade_count > ab.baseline_trade_count * 3 THEN 1
        ELSE 0
    END AS high_frequency_anomaly
    , CASE
        WHEN ds.daily_volume > ab.baseline_volume + (2 * ab.volume_volatility) THEN 1
        ELSE 0
    END AS high_volume_anomaly
    , CASE
        WHEN ds.largest_trade > ab.baseline_trade_size * 5 THEN 1
        ELSE 0
    END AS large_trade_anomaly
    , CASE
        WHEN ABS(ds.buy_volume - ds.sell_volume) / NULLIF(ds.daily_volume, 0) > 0.8 THEN 1
        ELSE 0
    END AS directional_bias_anomaly
FROM daily_stats ds
    JOIN account_baselines ab ON ds.account_id = ab.account_id;

-- Advanced anomaly detection using statistical methods
-- Note: In production, use CREATE SNOWFLAKE.ML.ANOMALY_DETECTION to create trained models
CREATE OR REPLACE VIEW cortex_anomaly_detection AS
SELECT
    account_id
    , customer_name
    , trade_date
    , daily_trade_count
    , daily_volume
    , avg_trade_size
    , instruments_traded
    -- Include baseline columns for explainability
    , baseline_trade_count
    , baseline_volume
    , baseline_trade_size
    , baseline_instruments
    , volume_volatility
    -- Include individual anomaly flags for explainability
    , high_frequency_anomaly
    , high_volume_anomaly
    , large_trade_anomaly
    , directional_bias_anomaly
    -- AI-simulated anomaly detection score (0-1 scale)
    , GREATEST(0, LEAST(1,
        -- Volume deviation score
        CASE WHEN volume_volatility > 0
             THEN ABS(daily_volume - baseline_volume) / (volume_volatility * 2)
             ELSE 0
        END * 0.4 +
        -- Frequency deviation score
        CASE WHEN baseline_trade_count > 0
             THEN ABS(daily_trade_count - baseline_trade_count) / baseline_trade_count
             ELSE 0
        END * 0.3 +
        -- Trade size deviation score
        CASE WHEN baseline_trade_size > 0
             THEN ABS(avg_trade_size - baseline_trade_size) / baseline_trade_size
             ELSE 0
        END * 0.3
    )) AS anomaly_score
    -- Traditional anomaly flags
    , (high_frequency_anomaly + high_volume_anomaly + large_trade_anomaly + directional_bias_anomaly) AS total_anomaly_flags
    , CASE
        WHEN (high_frequency_anomaly + high_volume_anomaly + large_trade_anomaly + directional_bias_anomaly) >= 3 THEN 'CRITICAL'
        WHEN (high_frequency_anomaly + high_volume_anomaly + large_trade_anomaly + directional_bias_anomaly) >= 2 THEN 'HIGH'
        WHEN (high_frequency_anomaly + high_volume_anomaly + large_trade_anomaly + directional_bias_anomaly) >= 1 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS anomaly_risk_level
FROM trading_features;

-- Show anomaly detection results
SELECT
    'AI Anomaly Detection Results' AS analysis_type
    , COUNT(*) AS total_trading_days
    , COUNT(CASE WHEN anomaly_risk_level = 'CRITICAL' THEN 1 END) AS critical_anomalies
    , COUNT(CASE WHEN anomaly_risk_level = 'HIGH' THEN 1 END) AS high_anomalies
    , COUNT(CASE WHEN anomaly_score > 0.8 THEN 1 END) AS ai_high_risk_days
    , ROUND(AVG(anomaly_score), 3) AS avg_anomaly_score
FROM cortex_anomaly_detection;

SELECT 1;

-- =============================================================================
-- 2. CORTEX COMPLETE FOR SURVEILLANCE INSIGHTS
-- =============================================================================

-- Use Cortex Complete to generate surveillance insights
CREATE OR REPLACE VIEW ai_surveillance_insights AS
SELECT
    t.trade_id
    , t.account_id
    , c.customer_name
    , i.symbol
    , t.trade_value
    , t.trade_time
    -- Generate AI insights using Cortex Complete
    , SNOWFLAKE.CORTEX.COMPLETE(
        'mistral-large',
        CONCAT(
            'Analyze this trading pattern for surveillance risks: ',
            'Customer: ', c.customer_name,
            ', Symbol: ', i.symbol,
            ', Trade Value: $', t.trade_value,
            ', Trade Time: ', t.trade_time,
            ', Customer Type: ', c.customer_type,
            ', Risk Rating: ', c.risk_rating,
            '. Assess potential market abuse risks in 1-2 sentences.'
        )
    ) AS ai_risk_assessment
    -- AI-generated risk categories
    , SNOWFLAKE.CORTEX.COMPLETE(
        'mistral-large',
        CONCAT(
            'Based on this trade: Customer type=', c.customer_type,
            ', Trade value=$', t.trade_value,
            ', Risk rating=', c.risk_rating,
            '. Classify risk as: LOW, MEDIUM, HIGH, or CRITICAL. Response should be just the risk level.'
        )
    ) AS ai_risk_classification
FROM trades t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    JOIN instruments i ON t.instrument_id = i.instrument_id
WHERE t.trade_value > 100000 -- Focus on significant trades
    AND t.trade_time >= CURRENT_DATE() - 7; -- Recent trades only

-- Show AI insights (sample)
SELECT
    customer_name
    , symbol
    , trade_value
    , TO_CHAR(trade_time, 'YYYY-MM-DD HH24:MI') AS trade_time
    , SUBSTR(ai_risk_assessment, 1, 100) || '...' AS risk_assessment_preview
    , TRIM(ai_risk_classification) AS ai_risk_level
FROM ai_surveillance_insights
LIMIT 5;

SELECT 2;

-- =============================================================================
-- 3. TIME SERIES FORECASTING FOR PATTERN DETECTION
-- =============================================================================

-- Use Cortex ML for time series analysis of trading patterns
CREATE OR REPLACE VIEW trading_pattern_forecast AS
WITH hourly_trading AS (
    SELECT
        DATE_TRUNC('hour', trade_time) AS trading_hour
        , COUNT(*) AS trade_count
        , SUM(trade_value) AS hourly_volume
        , AVG(trade_value) AS avg_trade_size
    FROM trades
    WHERE trade_time >= CURRENT_DATE() - 7
    GROUP BY DATE_TRUNC('hour', trade_time)
    ORDER BY trading_hour
)
SELECT
    trading_hour
    , trade_count
    , hourly_volume
    , avg_trade_size
    -- Time series forecasting simulation (in production, use trained FORECAST models)
    , AVG(hourly_volume) OVER (ORDER BY trading_hour ROWS BETWEEN 7 PRECEDING AND 1 PRECEDING) AS volume_forecast
    -- Detect pattern deviations
    , CASE
        WHEN hourly_volume > LAG(hourly_volume, 24) OVER (ORDER BY trading_hour) * 2 THEN 'UNUSUAL_SPIKE'
        WHEN hourly_volume < LAG(hourly_volume, 24) OVER (ORDER BY trading_hour) * 0.3 THEN 'UNUSUAL_DROP'
        ELSE 'NORMAL'
    END AS pattern_classification
FROM hourly_trading;

-- Show pattern analysis
SELECT
    'Trading Pattern Analysis' AS analysis_type
    , COUNT(*) AS total_hours_analyzed
    , COUNT(CASE WHEN pattern_classification = 'UNUSUAL_SPIKE' THEN 1 END) AS unusual_spikes
    , COUNT(CASE WHEN pattern_classification = 'UNUSUAL_DROP' THEN 1 END) AS unusual_drops
    , MAX(hourly_volume) AS max_hourly_volume
    , AVG(hourly_volume) AS avg_hourly_volume
FROM trading_pattern_forecast;

SELECT 3;

-- =============================================================================
-- 4. CLASSIFICATION MODEL FOR INSIDER TRADING RISK
-- =============================================================================

-- Advanced ML classification for insider trading detection
CREATE OR REPLACE VIEW ai_insider_trading_model AS
WITH trade_features AS (
    SELECT
        t.trade_id
        , t.account_id
        , c.customer_name
        , c.is_pep
        , c.risk_rating
        , t.instrument_id
        , i.symbol
        , t.trade_value
        , t.trade_time
        , t.quantity
        -- Time-based features
        , EXTRACT(hour FROM t.trade_time) AS trade_hour
        , EXTRACT(dayofweek FROM t.trade_time) AS trade_day_of_week
        -- Event proximity features
        , COALESCE(
            MIN(DATEDIFF(hour, t.trade_time, me.announcement_time))
            OVER (PARTITION BY t.instrument_id),
            999
        ) AS hours_to_next_event
        -- Account behavior features
        , COUNT(*) OVER (PARTITION BY t.account_id, DATE(t.trade_time)) AS daily_trades_by_account
        , SUM(t.trade_value) OVER (PARTITION BY t.account_id, DATE(t.trade_time)) AS daily_volume_by_account
        -- Market features
        , md.volume AS market_volume
        , md.vwap AS market_vwap
        , CASE WHEN t.price > md.vwap THEN 1 ELSE 0 END AS above_vwap
    FROM trades t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN customers c ON a.customer_id = c.customer_id
        JOIN instruments i ON t.instrument_id = i.instrument_id
        LEFT JOIN market_data md ON t.instrument_id = md.instrument_id
            AND DATE(t.trade_time) = md.trade_date
        LEFT JOIN market_events me ON t.instrument_id = me.instrument_id
            AND t.trade_time < me.announcement_time
            AND me.is_material = TRUE
)
SELECT
    tf.*
    -- AI classification simulation (in production, use trained CLASSIFICATION models)
    , GREATEST(0.0, LEAST(1.0,
        -- PEP risk factor
        (tf.is_pep::INT * 0.3) +
        -- Risk rating factor
        (CASE WHEN tf.risk_rating = 'HIGH' THEN 0.4 WHEN tf.risk_rating = 'MEDIUM' THEN 0.2 ELSE 0.1 END) +
        -- Trade value factor (logarithmic scaling)
        (LEAST(0.3, LN(tf.trade_value) / 20.0)) +
        -- Event timing factor
        (CASE WHEN tf.hours_to_next_event < 72 THEN 0.25 ELSE 0.05 END) +
        -- Trading pattern factor
        (LEAST(0.2, tf.daily_trades_by_account / 50.0)) +
        -- Price timing factor
        (tf.above_vwap::INT * 0.1) +
        -- Random noise for realism
        (UNIFORM(-0.05, 0.05, RANDOM()))
    )) AS insider_trading_probability
    -- Traditional risk scoring
    , CASE
        WHEN tf.is_pep = TRUE AND tf.hours_to_next_event < 24 AND tf.trade_value > 500000 THEN 95
        WHEN tf.is_pep = TRUE AND tf.hours_to_next_event < 72 AND tf.trade_value > 100000 THEN 85
        WHEN tf.risk_rating = 'HIGH' AND tf.hours_to_next_event < 48 THEN 75
        WHEN tf.hours_to_next_event < 168 AND tf.trade_value > 250000 THEN 65
        ELSE 25
    END AS traditional_risk_score
FROM trade_features tf
WHERE tf.trade_time >= CURRENT_DATE() - 14;

-- Show AI vs traditional risk scoring comparison
SELECT
    'AI vs Traditional Risk Scoring' AS analysis_type
    , COUNT(*) AS total_trades_analyzed
    , COUNT(CASE WHEN insider_trading_probability > 0.8 THEN 1 END) AS ai_high_risk
    , COUNT(CASE WHEN traditional_risk_score > 80 THEN 1 END) AS traditional_high_risk
    , COUNT(CASE WHEN insider_trading_probability > 0.8 AND traditional_risk_score > 80 THEN 1 END) AS both_high_risk
    , ROUND(CORR(insider_trading_probability, traditional_risk_score), 3) AS correlation_score
FROM ai_insider_trading_model;

SELECT 4;

-- =============================================================================
-- 5. CORTEX ANALYST SETUP FOR NATURAL LANGUAGE QUERIES
-- =============================================================================

-- Create semantic layer for Cortex Analyst
CREATE OR REPLACE VIEW surveillance_semantic_layer AS
SELECT
    -- Trade information
    t.trade_id
    , t.account_id
    , c.customer_name
    , c.customer_type
    , c.risk_rating AS customer_risk_rating
    , i.symbol AS stock_symbol
    , i.sector
    , t.side AS trade_direction
    , t.quantity AS shares_traded
    , t.price AS execution_price
    , t.trade_value AS trade_dollar_amount
    , DATE(t.trade_time) AS trade_date
    , EXTRACT(hour FROM t.trade_time) AS trade_hour
    -- Risk indicators
    , CASE WHEN c.is_pep THEN 'Yes' ELSE 'No' END AS is_politically_exposed
    , COALESCE(ais.risk_score, 0.5) AS ai_risk_score
    , COALESCE(sa.severity, 'None') AS alert_severity
    , COALESCE(sa.alert_type, 'None') AS alert_type
    -- Market context
    , COALESCE(me.event_type, 'None') AS recent_market_event
    , COALESCE(DATEDIFF(hour, t.trade_time, me.announcement_time), 999) AS hours_before_event
    -- Annotations for Cortex Analyst
    , 'Trade executed by ' || c.customer_name || ' for ' || t.quantity || ' shares of ' || i.symbol ||
      ' at $' || t.price || ' per share, total value $' || t.trade_value AS trade_description
FROM trades t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    JOIN instruments i ON t.instrument_id = i.instrument_id
    LEFT JOIN ai_surveillance_scores ais ON t.trade_id = ais.trade_id
    LEFT JOIN surveillance_alerts sa ON t.trade_id = sa.trade_id
    LEFT JOIN market_events me ON t.instrument_id = me.instrument_id
        AND t.trade_time < me.announcement_time
        AND DATEDIFF(hour, t.trade_time, me.announcement_time) <= 168
WHERE t.trade_time >= CURRENT_DATE() - 30;

-- Show semantic layer summary
SELECT
    'Surveillance Semantic Layer' AS description
    , COUNT(*) AS total_trades
    , COUNT(DISTINCT customer_name) AS unique_customers
    , COUNT(DISTINCT stock_symbol) AS unique_symbols
    , COUNT(CASE WHEN is_politically_exposed = 'Yes' THEN 1 END) AS pep_trades
    , COUNT(CASE WHEN ai_risk_score > 0.8 THEN 1 END) AS high_ai_risk_trades
    , COUNT(CASE WHEN alert_severity != 'None' THEN 1 END) AS trades_with_alerts
FROM surveillance_semantic_layer;

SELECT 5;

-- =============================================================================
-- 6. DOCUMENT AI FOR COMPLIANCE ANALYSIS
-- =============================================================================

-- Simulate document analysis for compliance (would integrate with actual documents)
CREATE OR REPLACE VIEW compliance_document_analysis AS
SELECT
    'COMPLIANCE_DOC_001' AS document_id
    , 'Client Communication Analysis' AS document_type
    , 'ACC_INSIDER_001' AS related_account
    , CURRENT_DATE() - 3 AS document_date
    , SNOWFLAKE.CORTEX.COMPLETE(
        'mistral-large',
        'Analyze this simulated compliance document for potential insider trading indicators: "Client inquired about AAPL earnings timing and expressed strong confidence in upcoming results. Recommended increasing position size significantly." What compliance concerns should be flagged?'
    ) AS document_analysis
    , 'HIGH' AS compliance_risk_level

UNION ALL

SELECT
    'COMPLIANCE_DOC_002' AS document_id
    , 'Trading Authorization' AS document_type
    , 'ACC_WASH_001' AS related_account
    , CURRENT_DATE() - 1 AS document_date
    , SNOWFLAKE.CORTEX.COMPLETE(
        'mistral-large',
        'Review this trading authorization: "Client requests to establish multiple trading patterns with coordinated buy/sell orders across related accounts for NVDA." Identify potential wash trading risks.'
    ) AS document_analysis
    , 'CRITICAL' AS compliance_risk_level;

-- Show document analysis
SELECT
    document_type
    , related_account
    , document_date
    , SUBSTR(document_analysis, 1, 150) || '...' AS analysis_preview
    , compliance_risk_level
FROM compliance_document_analysis;

SELECT 6;

-- =============================================================================
-- 7. INTEGRATED AI SURVEILLANCE DASHBOARD
-- =============================================================================

-- Comprehensive AI-enhanced surveillance summary
CREATE OR REPLACE VIEW ai_surveillance_dashboard AS
SELECT
    'AI Anomaly Detection' AS surveillance_method
    , COUNT(CASE WHEN anomaly_risk_level IN ('CRITICAL', 'HIGH') THEN 1 END) AS high_risk_alerts
    , AVG(anomaly_score) AS avg_ai_score
    , 'Machine Learning Based' AS technology
FROM cortex_anomaly_detection

UNION ALL

SELECT
    'AI Insider Trading Model' AS surveillance_method
    , COUNT(CASE WHEN insider_trading_probability > 0.8 THEN 1 END) AS high_risk_alerts
    , AVG(insider_trading_probability) AS avg_ai_score
    , 'Cortex ML Classification' AS technology
FROM ai_insider_trading_model

UNION ALL

SELECT
    'Traditional Rule-Based' AS surveillance_method
    , COUNT(CASE WHEN insider_risk_level = 'HIGH' THEN 1 END) AS high_risk_alerts
    , 0.75 AS avg_ai_score -- Simulated score for comparison
    , 'SQL Rules Engine' AS technology
FROM insider_trading_alerts

UNION ALL

SELECT
    'Document AI Analysis' AS surveillance_method
    , COUNT(CASE WHEN compliance_risk_level = 'CRITICAL' THEN 1 END) AS high_risk_alerts
    , 0.85 AS avg_ai_score -- Simulated score for comparison
    , 'Cortex Complete NLP' AS technology
FROM compliance_document_analysis;

-- Show AI surveillance dashboard
SELECT
    surveillance_method
    , high_risk_alerts
    , ROUND(avg_ai_score, 3) AS average_risk_score
    , technology
    , CASE
        WHEN high_risk_alerts > 5 THEN '🔴 Critical Attention Required'
        WHEN high_risk_alerts > 2 THEN '🟠 Enhanced Monitoring'
        WHEN high_risk_alerts > 0 THEN '🟡 Regular Review'
        ELSE '🟢 Normal Operations'
    END AS status_indicator
FROM ai_surveillance_dashboard
ORDER BY high_risk_alerts DESC;

SELECT 7;

-- =============================================================================
-- 8. CORTEX SEARCH SETUP FOR UNSTRUCTURED DATA
-- =============================================================================

-- Note: In a real implementation, you would create Cortex Search services for:
-- 1. News articles and market research
-- 2. Client communications and emails
-- 3. Regulatory filings and reports
-- 4. Trading floor communications

-- Show hypothetical Cortex Search results
SELECT 'Cortex Search Integration' AS feature;
SELECT 'News Analysis: 15 articles mentioning AAPL before earnings' AS search_result;
SELECT 'Email Analysis: 3 suspicious communications flagged' AS search_result;
SELECT 'Regulatory Filings: 2 insider reports requiring review' AS search_result;

SELECT 8;

SELECT 'AI-Enhanced Surveillance Analysis Complete!' AS completion_status;
SELECT 'Key AI Features Demonstrated:' AS summary_header;
SELECT '1. Cortex ML Anomaly Detection' AS ai_feature_1;
SELECT '2. Cortex Complete for Risk Assessment' AS ai_feature_2;
SELECT '3. Time Series Forecasting' AS ai_feature_3;
SELECT '4. ML Classification Models' AS ai_feature_4;
SELECT '5. Document AI Analysis' AS ai_feature_5;
SELECT '6. Semantic Layer for Natural Language Queries' AS ai_feature_6;
