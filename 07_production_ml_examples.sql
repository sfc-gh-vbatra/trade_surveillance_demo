-- =============================================================================
-- TRADE SURVEILLANCE DEMO: PRODUCTION ML EXAMPLES
-- Shows proper usage of Snowflake ML functions in production environments
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- PRODUCTION ANOMALY DETECTION MODEL
-- =============================================================================

-- Step 1: Create a view with training data
CREATE OR REPLACE VIEW trading_ml_training_data AS
SELECT
    account_id
    , trade_date
    , daily_trade_count
    , daily_volume
    , avg_trade_size
    , instruments_traded
    , largest_trade
    -- Label known anomalies for training (in real scenario, from manual review)
    , CASE
        WHEN daily_volume > baseline_volume + (3 * volume_volatility) THEN 'ANOMALY'
        WHEN daily_trade_count > baseline_trade_count * 4 THEN 'ANOMALY'
        ELSE 'NORMAL'
    END AS label
FROM trading_features;

-- Step 2: Create the anomaly detection model
/*
CREATE OR REPLACE SNOWFLAKE.ML.ANOMALY_DETECTION trading_anomaly_model(
    INPUT_DATA => TABLE(trading_ml_training_data),
    TIMESTAMP_COLNAME => 'trade_date',
    TARGET_COLNAME => 'daily_volume',
    LABEL_COLNAME => 'label'
);
*/

-- Step 3: Use the model for detection
/*
-- Detect anomalies on new data
CALL trading_anomaly_model!DETECT_ANOMALIES(
    INPUT_DATA => TABLE(trading_features),
    TIMESTAMP_COLNAME => 'trade_date',
    TARGET_COLNAME => 'daily_volume'
);

-- Get results
SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
*/

-- =============================================================================
-- PRODUCTION TIME SERIES FORECASTING MODEL
-- =============================================================================

-- Step 1: Create time series training data
CREATE OR REPLACE VIEW trading_volume_timeseries AS
SELECT
    trading_hour AS timestamp_col
    , hourly_volume AS target_col
FROM (
    SELECT
        DATE_TRUNC('hour', trade_time) AS trading_hour
        , SUM(trade_value) AS hourly_volume
    FROM trades
    WHERE trade_time >= CURRENT_DATE() - 30
    GROUP BY DATE_TRUNC('hour', trade_time)
    ORDER BY trading_hour
);

-- Step 2: Create forecasting model
/*
CREATE OR REPLACE SNOWFLAKE.ML.FORECAST trading_volume_forecast_model(
    INPUT_DATA => TABLE(trading_volume_timeseries),
    TIMESTAMP_COLNAME => 'timestamp_col',
    TARGET_COLNAME => 'target_col'
);
*/

-- Step 3: Generate forecasts
/*
-- Forecast next 24 hours
CALL trading_volume_forecast_model!FORECAST(FORECASTING_PERIODS => 24);

-- Get forecast results
SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
*/

-- =============================================================================
-- PRODUCTION CLASSIFICATION MODEL FOR INSIDER TRADING
-- =============================================================================

-- Step 1: Create labeled training data
CREATE OR REPLACE VIEW insider_trading_training_data AS
SELECT
    trade_id
    , is_pep::INT AS pep_flag
    , CASE risk_rating WHEN 'HIGH' THEN 2 WHEN 'MEDIUM' THEN 1 ELSE 0 END AS risk_score
    , LN(trade_value) AS log_trade_value
    , trade_hour
    , CASE WHEN hours_to_next_event < 72 THEN 1 ELSE 0 END AS event_proximity
    , daily_trades_by_account
    , above_vwap::INT AS above_vwap_flag
    -- Labels based on manual investigation results
    , CASE
        WHEN trade_id LIKE '%INSIDER%' THEN 'HIGH_RISK'
        WHEN trade_value > 500000 AND hours_to_next_event < 48 THEN 'MEDIUM_RISK'
        ELSE 'LOW_RISK'
    END AS risk_label
FROM ai_insider_trading_model;

-- Step 2: Create classification model
/*
CREATE OR REPLACE SNOWFLAKE.ML.CLASSIFICATION insider_trading_classifier(
    INPUT_DATA => TABLE(insider_trading_training_data),
    TARGET_COLNAME => 'risk_label'
);
*/

-- Step 3: Make predictions
/*
-- Predict on new trades
CALL insider_trading_classifier!PREDICT(
    INPUT_DATA => TABLE(insider_trading_training_data)
);

-- Get prediction results
SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
*/

-- =============================================================================
-- PRODUCTION MODEL MANAGEMENT
-- =============================================================================

-- Monitor model performance
/*
-- Check model metrics
CALL trading_anomaly_model!SHOW_EVALUATION_METRICS();

-- Get model details
DESCRIBE SNOWFLAKE.ML.ANOMALY_DETECTION trading_anomaly_model;

-- Retrain model with new data
CALL trading_anomaly_model!RETRAIN(
    INPUT_DATA => TABLE(trading_ml_training_data)
);
*/

-- =============================================================================
-- PRODUCTION DEPLOYMENT PIPELINE
-- =============================================================================

-- Create stored procedure for automated model deployment
CREATE OR REPLACE PROCEDURE deploy_surveillance_models()
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
    -- Deploy anomaly detection
    CREATE OR REPLACE SNOWFLAKE.ML.ANOMALY_DETECTION trading_anomaly_model(
        INPUT_DATA => TABLE(trading_ml_training_data),
        TIMESTAMP_COLNAME => 'trade_date',
        TARGET_COLNAME => 'daily_volume',
        LABEL_COLNAME => 'label'
    );

    -- Deploy forecasting model
    CREATE OR REPLACE SNOWFLAKE.ML.FORECAST trading_volume_forecast_model(
        INPUT_DATA => TABLE(trading_volume_timeseries),
        TIMESTAMP_COLNAME => 'timestamp_col',
        TARGET_COLNAME => 'target_col'
    );

    -- Deploy classification model
    CREATE OR REPLACE SNOWFLAKE.ML.CLASSIFICATION insider_trading_classifier(
        INPUT_DATA => TABLE(insider_trading_training_data),
        TARGET_COLNAME => 'risk_label'
    );

    RETURN 'All surveillance ML models deployed successfully';
END;
$$;

-- Create automated scoring procedure
CREATE OR REPLACE PROCEDURE run_daily_ml_scoring()
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
    -- Run anomaly detection
    CALL trading_anomaly_model!DETECT_ANOMALIES(
        INPUT_DATA => TABLE(trading_features),
        TIMESTAMP_COLNAME => 'trade_date',
        TARGET_COLNAME => 'daily_volume'
    );

    -- Store anomaly results
    CREATE OR REPLACE TABLE daily_anomaly_results AS
    SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

    -- Run risk classification
    CALL insider_trading_classifier!PREDICT(
        INPUT_DATA => TABLE(insider_trading_training_data)
    );

    -- Store classification results
    CREATE OR REPLACE TABLE daily_risk_predictions AS
    SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

    -- Generate volume forecasts
    CALL trading_volume_forecast_model!FORECAST(FORECASTING_PERIODS => 24);

    -- Store forecast results
    CREATE OR REPLACE TABLE daily_volume_forecasts AS
    SELECT * FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

    RETURN 'Daily ML scoring completed successfully';
END;
$$;

-- =============================================================================
-- PRODUCTION MONITORING AND ALERTING
-- =============================================================================

-- Create alerts for high-risk predictions (using demo data)
CREATE OR REPLACE VIEW ml_surveillance_alerts AS
SELECT
    'ML_ANOMALY' AS alert_type
    , account_id
    , trade_date AS alert_date
    , 'Anomaly score: ' || ROUND(anomaly_score, 3) AS alert_description
    , CASE WHEN anomaly_score > 0.8 THEN 'CRITICAL' ELSE 'HIGH' END AS severity
FROM cortex_anomaly_detection
WHERE anomaly_score > 0.7

UNION ALL

SELECT
    'ML_INSIDER_RISK' AS alert_type
    , trade_id AS account_id
    , CURRENT_DATE() AS alert_date
    , 'Insider trading probability: ' || ROUND(insider_trading_probability, 3) AS alert_description
    , CASE WHEN insider_trading_probability > 0.9 THEN 'CRITICAL' ELSE 'HIGH' END AS severity
FROM ai_insider_trading_model
WHERE insider_trading_probability > 0.8;

-- =============================================================================
-- USAGE INSTRUCTIONS
-- =============================================================================

SELECT 'PRODUCTION ML DEPLOYMENT GUIDE' AS guide_header;
SELECT '1. Uncomment and run model creation statements' AS step_1;
SELECT '2. Execute: CALL deploy_surveillance_models();' AS step_2;
SELECT '3. Schedule: CALL run_daily_ml_scoring(); daily' AS step_3;
SELECT '4. Monitor: SELECT * FROM ml_surveillance_alerts;' AS step_4;
SELECT '5. Retrain models monthly with new labeled data' AS step_5;

SELECT 'BENEFITS OF PRODUCTION ML MODELS' AS benefits_header;
SELECT '• Adaptive learning from new patterns' AS benefit_1;
SELECT '• Probabilistic scoring with confidence intervals' AS benefit_2;
SELECT '• Automated model retraining and deployment' AS benefit_3;
SELECT '• Scalable to millions of transactions daily' AS benefit_4;
SELECT '• Full audit trail of model decisions' AS benefit_5;
