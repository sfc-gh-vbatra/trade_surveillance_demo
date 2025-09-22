-- =============================================================================
-- TRADE SURVEILLANCE DEMO: SAMPLE DATA GENERATION
-- Creates realistic trading data with embedded suspicious patterns
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- CLEAR ALL TABLES BEFORE DATA GENERATION
-- =============================================================================

-- Clear all tables in dependency order (child tables first)
TRUNCATE TABLE IF EXISTS ai_surveillance_scores;
TRUNCATE TABLE IF EXISTS surveillance_alerts;
TRUNCATE TABLE IF EXISTS trades;
TRUNCATE TABLE IF EXISTS orders;
TRUNCATE TABLE IF EXISTS positions;
TRUNCATE TABLE IF EXISTS market_events;
TRUNCATE TABLE IF EXISTS market_data;
TRUNCATE TABLE IF EXISTS accounts;
TRUNCATE TABLE IF EXISTS customers;
TRUNCATE TABLE IF EXISTS instruments;

SELECT 'All tables cleared successfully!' AS cleanup_status;

-- =============================================================================
-- POPULATE INSTRUMENTS DATA
-- =============================================================================

INSERT INTO instruments (instrument_id, symbol, instrument_type, exchange, sector, market_cap) VALUES
    ('INST_AAPL', 'AAPL', 'EQUITY', 'NASDAQ', 'Technology', 3000000000000)
    , ('INST_GOOGL', 'GOOGL', 'EQUITY', 'NASDAQ', 'Technology', 1800000000000)
    , ('INST_MSFT', 'MSFT', 'EQUITY', 'NASDAQ', 'Technology', 2800000000000)
    , ('INST_TSLA', 'TSLA', 'EQUITY', 'NASDAQ', 'Automotive', 800000000000)
    , ('INST_NVDA', 'NVDA', 'EQUITY', 'NASDAQ', 'Technology', 1500000000000)
    , ('INST_JPM', 'JPM', 'EQUITY', 'NYSE', 'Financial', 500000000000)
    , ('INST_GS', 'GS', 'EQUITY', 'NYSE', 'Financial', 120000000000)
    , ('INST_BAC', 'BAC', 'EQUITY', 'NYSE', 'Financial', 300000000000)
    , ('INST_AMZN', 'AMZN', 'EQUITY', 'NASDAQ', 'Consumer Discretionary', 1600000000000)
    , ('INST_META', 'META', 'EQUITY', 'NASDAQ', 'Technology', 800000000000);

SELECT 1;

-- Generate market data for the last 30 days
INSERT INTO market_data (market_data_id, instrument_id, trade_date, open_price, high_price, low_price, close_price, volume, vwap)
WITH date_series AS (
    SELECT
        DATEADD(day,
            ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1,
            CURRENT_DATE() - 30
        ) AS trade_date
    FROM TABLE(GENERATOR(ROWCOUNT => 30))
),
instruments_cross AS (
    SELECT
        i.instrument_id
        , i.symbol
        , d.trade_date
    FROM instruments i
    CROSS JOIN date_series d
),
price_data AS (
    SELECT
        ic.instrument_id
        , ic.symbol
        , ic.trade_date
        , CASE ic.symbol
            WHEN 'AAPL' THEN 175 + UNIFORM(-10.0, 10.0, RANDOM())
            WHEN 'GOOGL' THEN 140 + UNIFORM(-15.0, 15.0, RANDOM())
            WHEN 'MSFT' THEN 420 + UNIFORM(-20.0, 20.0, RANDOM())
            WHEN 'TSLA' THEN 250 + UNIFORM(-25.0, 25.0, RANDOM())
            WHEN 'NVDA' THEN 450 + UNIFORM(-50.0, 50.0, RANDOM())
            WHEN 'JPM' THEN 160 + UNIFORM(-10.0, 10.0, RANDOM())
            WHEN 'GS' THEN 350 + UNIFORM(-15.0, 15.0, RANDOM())
            WHEN 'BAC' THEN 35 + UNIFORM(-2.5, 2.5, RANDOM())
            WHEN 'AMZN' THEN 150 + UNIFORM(-12.5, 12.5, RANDOM())
            WHEN 'META' THEN 320 + UNIFORM(-20.0, 20.0, RANDOM())
        END AS base_price
    FROM instruments_cross ic
)
SELECT
    CONCAT(instrument_id, '_', TO_CHAR(trade_date, 'YYYYMMDD')) AS market_data_id
    , instrument_id
    , trade_date
    , base_price AS open_price
    , base_price * (1 + UNIFORM(0.0, 0.03, RANDOM())) AS high_price
    , base_price * (1 - UNIFORM(0.0, 0.03, RANDOM())) AS low_price
    , base_price * (1 + UNIFORM(-0.02, 0.02, RANDOM())) AS close_price
    , ROUND(1000000 + UNIFORM(0, 5000000, RANDOM())) AS volume
    , base_price * (1 + UNIFORM(-0.01, 0.01, RANDOM())) AS vwap
FROM price_data;

SELECT 2;

-- =============================================================================
-- POPULATE CUSTOMERS AND ACCOUNTS
-- =============================================================================

-- Regular retail customers
INSERT INTO customers (customer_id, customer_type, customer_name, registration_date, kyc_status, risk_rating, aum, country, is_pep) VALUES
    ('CUST_001', 'RETAIL', 'John Smith', '2020-01-15', 'APPROVED', 'LOW', 150000, 'USA', FALSE)
    , ('CUST_002', 'RETAIL', 'Sarah Johnson', '2019-06-20', 'APPROVED', 'MEDIUM', 300000, 'USA', FALSE)
    , ('CUST_003', 'RETAIL', 'Michael Chen', '2021-03-10', 'APPROVED', 'LOW', 75000, 'USA', FALSE)
    , ('CUST_004', 'INSTITUTIONAL', 'Alpha Capital Fund', '2018-09-05', 'APPROVED', 'HIGH', 500000000, 'USA', FALSE)
    , ('CUST_005', 'INSTITUTIONAL', 'Beta Investment Group', '2020-11-12', 'APPROVED', 'HIGH', 250000000, 'USA', FALSE)
    -- Suspicious customers for insider trading scenarios
    , ('CUST_INSIDER_001', 'RETAIL', 'Robert Executive', '2022-01-01', 'APPROVED', 'MEDIUM', 2000000, 'USA', TRUE)
    , ('CUST_INSIDER_002', 'RETAIL', 'Jane Boardmember', '2021-05-15', 'APPROVED', 'HIGH', 5000000, 'USA', TRUE)
    -- Wash trading accounts (same beneficial owner)
    , ('CUST_WASH_001', 'RETAIL', 'Trading Entity A', '2023-01-01', 'APPROVED', 'MEDIUM', 1000000, 'USA', FALSE)
    , ('CUST_WASH_002', 'RETAIL', 'Trading Entity B', '2023-01-01', 'APPROVED', 'MEDIUM', 1000000, 'USA', FALSE);

SELECT 3;

-- Create accounts for customers
INSERT INTO accounts (account_id, customer_id, account_type, account_status, opening_date, cash_balance, margin_limit) VALUES
    ('ACC_001', 'CUST_001', 'INDIVIDUAL', 'ACTIVE', '2020-01-15', 50000, 25000)
    , ('ACC_002', 'CUST_002', 'INDIVIDUAL', 'ACTIVE', '2019-06-20', 80000, 40000)
    , ('ACC_003', 'CUST_003', 'INDIVIDUAL', 'ACTIVE', '2021-03-10', 25000, 12500)
    , ('ACC_004', 'CUST_004', 'CORPORATE', 'ACTIVE', '2018-09-05', 10000000, 50000000)
    , ('ACC_005', 'CUST_005', 'CORPORATE', 'ACTIVE', '2020-11-12', 5000000, 25000000)
    , ('ACC_INSIDER_001', 'CUST_INSIDER_001', 'INDIVIDUAL', 'ACTIVE', '2022-01-01', 500000, 250000)
    , ('ACC_INSIDER_002', 'CUST_INSIDER_002', 'INDIVIDUAL', 'ACTIVE', '2021-05-15', 1000000, 500000)
    , ('ACC_WASH_001', 'CUST_WASH_001', 'INDIVIDUAL', 'ACTIVE', '2023-01-01', 200000, 100000)
    , ('ACC_WASH_002', 'CUST_WASH_002', 'INDIVIDUAL', 'ACTIVE', '2023-01-01', 200000, 100000);

SELECT 4;

-- =============================================================================
-- POPULATE MARKET EVENTS (FOR INSIDER TRADING DETECTION)
-- =============================================================================

INSERT INTO market_events (event_id, instrument_id, event_type, event_date, announcement_time, event_description, price_impact_percent, is_material) VALUES
    ('EVENT_001', 'INST_AAPL', 'EARNINGS', CURRENT_DATE() - 5, CURRENT_TIMESTAMP() - INTERVAL '5 days' + INTERVAL '16 hours', 'Apple reports record Q4 earnings', 8.5, TRUE)
    , ('EVENT_002', 'INST_GOOGL', 'MERGER', CURRENT_DATE() - 10, CURRENT_TIMESTAMP() - INTERVAL '10 days' + INTERVAL '9 hours', 'Google announces AI partnership', 12.3, TRUE)
    , ('EVENT_003', 'INST_TSLA', 'NEWS', CURRENT_DATE() - 3, CURRENT_TIMESTAMP() - INTERVAL '3 days' + INTERVAL '14 hours', 'Tesla recalls 50,000 vehicles', -6.8, TRUE)
    , ('EVENT_004', 'INST_NVDA', 'EARNINGS', CURRENT_DATE() - 7, CURRENT_TIMESTAMP() - INTERVAL '7 days' + INTERVAL '17 hours', 'NVIDIA beats earnings expectations', 15.2, TRUE);

SELECT 5;

-- =============================================================================
-- GENERATE REALISTIC TRADING DATA WITH SUSPICIOUS PATTERNS
-- =============================================================================

-- Normal trading activity
INSERT INTO orders (order_id, account_id, instrument_id, order_type, side, quantity, price, order_status, order_time, trader_id, execution_venue)
WITH normal_orders AS (
    SELECT
        CONCAT('ORD_NORMAL_', ROW_NUMBER() OVER (ORDER BY RANDOM())) AS order_id
        , CASE (ROW_NUMBER() OVER (ORDER BY RANDOM())) % 5
            WHEN 0 THEN 'ACC_001'
            WHEN 1 THEN 'ACC_002'
            WHEN 2 THEN 'ACC_003'
            WHEN 3 THEN 'ACC_004'
            WHEN 4 THEN 'ACC_005'
        END AS account_id
        , CASE (ROW_NUMBER() OVER (ORDER BY RANDOM())) % 10
            WHEN 0 THEN 'INST_AAPL'
            WHEN 1 THEN 'INST_GOOGL'
            WHEN 2 THEN 'INST_MSFT'
            WHEN 3 THEN 'INST_TSLA'
            WHEN 4 THEN 'INST_NVDA'
            WHEN 5 THEN 'INST_JPM'
            WHEN 6 THEN 'INST_GS'
            WHEN 7 THEN 'INST_BAC'
            WHEN 8 THEN 'INST_AMZN'
            WHEN 9 THEN 'INST_META'
        END AS instrument_id
        , 'LIMIT' AS order_type
        , CASE WHEN UNIFORM(0.0, 1.0, RANDOM()) > 0.5 THEN 'BUY' ELSE 'SELL' END AS side
        , ROUND(100 + UNIFORM(0, 1000, RANDOM())) AS quantity
        , 150 + UNIFORM(0, 300, RANDOM()) AS price
        , 'FILLED' AS order_status
        , DATEADD(minute,
            UNIFORM(0, 43200, RANDOM()), -- Random minute in last 30 days
            CURRENT_TIMESTAMP() - INTERVAL '30 days'
        ) AS order_time
        , CONCAT('TRADER_', UNIFORM(1, 10, RANDOM())) AS trader_id
        , 'NASDAQ' AS execution_venue
    FROM TABLE(GENERATOR(ROWCOUNT => 1000))
)
SELECT * FROM normal_orders;

SELECT 6;

-- Suspicious Pattern 1: Insider Trading - Large trades before earnings announcement
INSERT INTO orders (order_id, account_id, instrument_id, order_type, side, quantity, price, order_status, order_time, trader_id, execution_venue) VALUES
    -- Large AAPL purchase by insider 2 days before earnings
    ('ORD_INSIDER_001', 'ACC_INSIDER_001', 'INST_AAPL', 'MARKET', 'BUY', 10000, NULL, 'FILLED', CURRENT_TIMESTAMP() - INTERVAL '7 days', 'TRADER_INSIDER_01', 'NASDAQ')
    , ('ORD_INSIDER_002', 'ACC_INSIDER_002', 'INST_AAPL', 'MARKET', 'BUY', 25000, NULL, 'FILLED', CURRENT_TIMESTAMP() - INTERVAL '6 days', 'TRADER_INSIDER_02', 'NASDAQ')
    -- Large GOOGL purchase by insider before merger announcement
    , ('ORD_INSIDER_003', 'ACC_INSIDER_001', 'INST_GOOGL', 'MARKET', 'BUY', 15000, NULL, 'FILLED', CURRENT_TIMESTAMP() - INTERVAL '12 days', 'TRADER_INSIDER_01', 'NASDAQ')
    -- Selling TSLA before bad news
    , ('ORD_INSIDER_004', 'ACC_INSIDER_002', 'INST_TSLA', 'MARKET', 'SELL', 8000, NULL, 'FILLED', CURRENT_TIMESTAMP() - INTERVAL '4 days', 'TRADER_INSIDER_02', 'NASDAQ');

SELECT 7;

-- Suspicious Pattern 2: Wash Trading - Back and forth trades between related accounts
INSERT INTO orders (order_id, account_id, instrument_id, order_type, side, quantity, price, order_status, order_time, trader_id, execution_venue)
WITH wash_trading_pairs AS (
    SELECT
        CONCAT('ORD_WASH_', ROW_NUMBER() OVER (ORDER BY SEQ4())) AS order_id
        , CASE WHEN ROW_NUMBER() OVER (ORDER BY SEQ4()) % 2 = 1 THEN 'ACC_WASH_001' ELSE 'ACC_WASH_002' END AS account_id
        , 'INST_NVDA' AS instrument_id
        , 'LIMIT' AS order_type
        , CASE WHEN ROW_NUMBER() OVER (ORDER BY SEQ4()) % 2 = 1 THEN 'SELL' ELSE 'BUY' END AS side
        , 1000 AS quantity -- Same quantity
        , 450.00 AS price -- Same price
        , 'FILLED' AS order_status
        , DATEADD(minute,
            (ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1) * 5, -- 5 minutes apart
            CURRENT_TIMESTAMP() - INTERVAL '2 days'
        ) AS order_time
        , CASE WHEN ROW_NUMBER() OVER (ORDER BY SEQ4()) % 2 = 1 THEN 'TRADER_WASH_01' ELSE 'TRADER_WASH_02' END AS trader_id
        , 'NASDAQ' AS execution_venue
    FROM TABLE(GENERATOR(ROWCOUNT => 20)) -- 10 pairs of wash trades
)
SELECT * FROM wash_trading_pairs;

SELECT 8;

-- Generate corresponding trades for all orders
INSERT INTO trades (trade_id, order_id, account_id, instrument_id, side, quantity, price, trade_value, trade_time, settlement_date, commission, trader_id, counterparty, execution_venue, trade_flags)
SELECT
    CONCAT('TRD_', order_id) AS trade_id
    , order_id
    , account_id
    , instrument_id
    , side
    , quantity
    , COALESCE(price,
        CASE instrument_id
            WHEN 'INST_AAPL' THEN 175
            WHEN 'INST_GOOGL' THEN 140
            WHEN 'INST_MSFT' THEN 420
            WHEN 'INST_TSLA' THEN 250
            WHEN 'INST_NVDA' THEN 450
            WHEN 'INST_JPM' THEN 160
            WHEN 'INST_GS' THEN 350
            WHEN 'INST_BAC' THEN 35
            WHEN 'INST_AMZN' THEN 150
            WHEN 'INST_META' THEN 320
        END
    ) AS price
    , quantity * COALESCE(price,
        CASE instrument_id
            WHEN 'INST_AAPL' THEN 175
            WHEN 'INST_GOOGL' THEN 140
            WHEN 'INST_MSFT' THEN 420
            WHEN 'INST_TSLA' THEN 250
            WHEN 'INST_NVDA' THEN 450
            WHEN 'INST_JPM' THEN 160
            WHEN 'INST_GS' THEN 350
            WHEN 'INST_BAC' THEN 35
            WHEN 'INST_AMZN' THEN 150
            WHEN 'INST_META' THEN 320
        END
    ) AS trade_value
    , order_time AS trade_time
    , DATE(order_time) + 2 AS settlement_date -- T+2 settlement
    , quantity * 0.01 AS commission -- $0.01 per share
    , trader_id
    , 'MARKET_MAKER_' || UNIFORM(1, 5, RANDOM()) AS counterparty
    , execution_venue
    , CASE
        WHEN order_id LIKE '%INSIDER%' THEN ['INSIDER_RISK']
        WHEN order_id LIKE '%WASH%' THEN ['WASH_TRADING_RISK']
        ELSE []
    END AS trade_flags
FROM orders;

SELECT 9;

-- =============================================================================
-- GENERATE AI SURVEILLANCE SCORES
-- =============================================================================

-- Generate AI-based risk scores for trades
INSERT INTO ai_surveillance_scores (score_id, model_name, account_id, trade_id, instrument_id, score_date, risk_score, confidence_level, model_features, model_version)
SELECT
    CONCAT('SCORE_', trade_id, '_ANOMALY') AS score_id
    , 'ANOMALY_DETECTION_V2' AS model_name
    , account_id
    , trade_id
    , instrument_id
    , DATE(trade_time) AS score_date
        , CASE
        WHEN trade_id LIKE '%INSIDER%' THEN 0.85 + UNIFORM(0.0, 0.10, RANDOM()) -- High risk for insider trades
        WHEN trade_id LIKE '%WASH%' THEN 0.75 + UNIFORM(0.0, 0.15, RANDOM()) -- High risk for wash trades
        ELSE 0.1 + UNIFORM(0.0, 0.3, RANDOM()) -- Normal risk for regular trades
    END AS risk_score
    , 0.80 + UNIFORM(0.0, 0.15, RANDOM()) AS confidence_level
    , OBJECT_CONSTRUCT(
        'trade_size_percentile', UNIFORM(50, 95, RANDOM()),
        'time_before_event_hours', CASE WHEN trade_id LIKE '%INSIDER%' THEN UNIFORM(24, 72, RANDOM()) ELSE NULL END,
        'price_movement_correlation', CASE WHEN trade_id LIKE '%INSIDER%' THEN 0.8 + UNIFORM(0.0, 0.15, RANDOM()) ELSE 0.1 + UNIFORM(0.0, 0.3, RANDOM()) END,
        'account_risk_rating', CASE WHEN account_id LIKE '%INSIDER%' THEN 'HIGH' WHEN account_id LIKE '%WASH%' THEN 'MEDIUM' ELSE 'LOW' END
    ) AS model_features
    , 'v2.1.0' AS model_version
FROM trades;

SELECT 10;

SELECT 'Sample data generation completed successfully!' AS status;
SELECT 'Total instruments: ' || COUNT(*) AS instrument_count FROM instruments;
SELECT 'Total customers: ' || COUNT(*) AS customer_count FROM customers;
SELECT 'Total accounts: ' || COUNT(*) AS account_count FROM accounts;
SELECT 'Total orders: ' || COUNT(*) AS order_count FROM orders;
SELECT 'Total trades: ' || COUNT(*) AS trade_count FROM trades;
SELECT 'Total AI scores: ' || COUNT(*) AS ai_score_count FROM ai_surveillance_scores;
