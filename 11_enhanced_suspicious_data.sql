-- =============================================================================
-- 11_ENHANCED_SUSPICIOUS_DATA.SQL
-- Generate Coordinated Trading Patterns for Graph RAG Analysis
-- Creates realistic suspicious relationships and coordination patterns
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- CLEANUP PREVIOUSLY INSERTED SUSPICIOUS DATA
-- =============================================================================

-- Remove previously inserted suspicious trades first (due to foreign key constraints)
DELETE FROM trades WHERE trade_id LIKE '%RING%' OR trade_id LIKE '%FAM%' OR trade_id LIKE '%PEP%' OR trade_id LIKE '%COORD%' OR trade_id LIKE '%RECENT%' OR trade_id LIKE '%TODAY%' OR trade_id LIKE '%MORNING%';

-- Remove previously inserted suspicious accounts
DELETE FROM accounts WHERE account_id LIKE 'ACC_RING_%' OR account_id LIKE 'ACC_FAM_%' OR account_id LIKE 'ACC_PEP_%';

-- Remove previously inserted suspicious customers
DELETE FROM customers WHERE customer_id LIKE 'CUST_RING_%' OR customer_id LIKE 'CUST_FAM_%' OR customer_id LIKE 'CUST_PEP_%';

-- Remove any surveillance alerts for these suspicious patterns
DELETE FROM surveillance_alerts WHERE account_id LIKE 'ACC_RING_%' OR account_id LIKE 'ACC_FAM_%' OR account_id LIKE 'ACC_PEP_%';

-- Remove any AI surveillance scores for these patterns
DELETE FROM ai_surveillance_scores WHERE account_id LIKE 'ACC_RING_%' OR account_id LIKE 'ACC_FAM_%' OR account_id LIKE 'ACC_PEP_%';

SELECT 'Cleanup completed - Previous suspicious data removed for clean re-run' AS status;

-- =============================================================================
-- COORDINATED TRADING RING DATA
-- =============================================================================

-- Insert coordinated trading ring customers (appearing unrelated but connected)
INSERT INTO customers (customer_id, customer_type, customer_name, registration_date, kyc_status, risk_rating, aum, country, is_pep, is_active) VALUES
('CUST_RING_001', 'RETAIL', 'Alexandra Chen', '2023-01-15', 'APPROVED', 'MEDIUM', 850000, 'US', FALSE, TRUE),
('CUST_RING_002', 'RETAIL', 'Roberto Santos', '2023-02-20', 'APPROVED', 'MEDIUM', 1200000, 'US', FALSE, TRUE),
('CUST_RING_003', 'RETAIL', 'Jennifer Kim', '2023-03-10', 'APPROVED', 'HIGH', 2100000, 'US', FALSE, TRUE),
('CUST_RING_004', 'INSTITUTIONAL', 'Pacific Holdings LLC', '2023-01-05', 'APPROVED', 'HIGH', 15000000, 'US', FALSE, TRUE),
('CUST_RING_005', 'RETAIL', 'David Martinez', '2023-04-12', 'APPROVED', 'MEDIUM', 950000, 'US', FALSE, TRUE),

-- PEP coordination network (high-risk individuals coordinating)
('CUST_PEP_001', 'RETAIL', 'Senator Margaret Thompson', '2022-08-15', 'APPROVED', 'HIGH', 5200000, 'US', TRUE, TRUE),
('CUST_PEP_002', 'RETAIL', 'Ambassador James Liu', '2022-09-20', 'APPROVED', 'HIGH', 3800000, 'US', TRUE, TRUE),
('CUST_PEP_003', 'RETAIL', 'Thompson Family Trust', '2022-08-20', 'APPROVED', 'HIGH', 8500000, 'US', TRUE, TRUE),

-- Family/Beneficial ownership network
('CUST_FAM_001', 'RETAIL', 'Michael Davidson', '2023-05-01', 'APPROVED', 'MEDIUM', 750000, 'US', FALSE, TRUE),
('CUST_FAM_002', 'RETAIL', 'Sarah Davidson', '2023-05-02', 'APPROVED', 'MEDIUM', 800000, 'US', FALSE, TRUE),
('CUST_FAM_003', 'RETAIL', 'Davidson Kids Trust', '2023-05-03', 'APPROVED', 'LOW', 1500000, 'US', FALSE, TRUE),
('CUST_FAM_004', 'RETAIL', 'Davidson Holdings', '2023-05-04', 'APPROVED', 'MEDIUM', 2200000, 'US', FALSE, TRUE);

-- Insert coordinated accounts for trading rings
INSERT INTO accounts (account_id, customer_id, account_type, account_status, opening_date, cash_balance, margin_limit) VALUES
-- Trading Ring Accounts
('ACC_RING_001', 'CUST_RING_001', 'INDIVIDUAL', 'ACTIVE', '2023-01-16', 50000, 100000),
('ACC_RING_002', 'CUST_RING_002', 'INDIVIDUAL', 'ACTIVE', '2023-02-21', 75000, 150000),
('ACC_RING_003', 'CUST_RING_003', 'INDIVIDUAL', 'ACTIVE', '2023-03-11', 125000, 250000),
('ACC_RING_004', 'CUST_RING_004', 'CORPORATE', 'ACTIVE', '2023-01-06', 500000, 1000000),
('ACC_RING_005', 'CUST_RING_005', 'INDIVIDUAL', 'ACTIVE', '2023-04-13', 60000, 120000),

-- PEP Coordination Accounts
('ACC_PEP_001', 'CUST_PEP_001', 'INDIVIDUAL', 'ACTIVE', '2022-08-16', 200000, 500000),
('ACC_PEP_002', 'CUST_PEP_002', 'INDIVIDUAL', 'ACTIVE', '2022-09-21', 150000, 400000),
('ACC_PEP_003', 'CUST_PEP_003', 'CORPORATE', 'ACTIVE', '2022-08-21', 350000, 800000),

-- Family Network Accounts
('ACC_FAM_001', 'CUST_FAM_001', 'INDIVIDUAL', 'ACTIVE', '2023-05-01', 40000, 80000),
('ACC_FAM_002', 'CUST_FAM_002', 'JOINT', 'ACTIVE', '2023-05-02', 45000, 90000),
('ACC_FAM_003', 'CUST_FAM_003', 'CORPORATE', 'ACTIVE', '2023-05-03', 80000, 160000),
('ACC_FAM_004', 'CUST_FAM_004', 'CORPORATE', 'ACTIVE', '2023-05-04', 120000, 240000);

-- =============================================================================
-- COORDINATED TRADING PATTERNS
-- =============================================================================

-- Pattern 1: Trading Ring - NVDA Coordination (5-minute windows)
INSERT INTO trades (trade_id, order_id, account_id, instrument_id, side, quantity, price, trade_value, trade_time, settlement_date, trader_id, execution_venue) VALUES
-- Ring trades within 5 minutes of each other - NVDA
('TRADE_RING_NVDA_001', 'ORD_RING_NVDA_001', 'ACC_RING_001', 'INST_NVDA', 'BUY', 1000, 450.25, 450250, '2024-01-15 10:15:00', '2024-01-17', 'TRADER_RING_01', 'NASDAQ'),
('TRADE_RING_NVDA_002', 'ORD_RING_NVDA_002', 'ACC_RING_002', 'INST_NVDA', 'BUY', 1050, 450.30, 472815, '2024-01-15 10:17:30', '2024-01-17', 'TRADER_RING_02', 'NASDAQ'),
('TRADE_RING_NVDA_003', 'ORD_RING_NVDA_003', 'ACC_RING_003', 'INST_NVDA', 'BUY', 980, 450.35, 441343, '2024-01-15 10:19:45', '2024-01-17', 'TRADER_RING_03', 'NASDAQ'),
('TRADE_RING_NVDA_004', 'ORD_RING_NVDA_004', 'ACC_RING_004', 'INST_NVDA', 'BUY', 2500, 450.40, 1126000, '2024-01-15 10:20:00', '2024-01-17', 'TRADER_RING_04', 'NASDAQ'),

-- Same ring sells within hours (coordinated exit)
('TRADE_RING_NVDA_005', 'ORD_RING_NVDA_005', 'ACC_RING_001', 'INST_NVDA', 'SELL', 1000, 465.80, 465800, '2024-01-15 14:22:00', '2024-01-17', 'TRADER_RING_01', 'NASDAQ'),
('TRADE_RING_NVDA_006', 'ORD_RING_NVDA_006', 'ACC_RING_002', 'INST_NVDA', 'SELL', 1050, 465.75, 488887, '2024-01-15 14:24:15', '2024-01-17', 'TRADER_RING_02', 'NASDAQ'),
('TRADE_RING_NVDA_007', 'ORD_RING_NVDA_007', 'ACC_RING_003', 'INST_NVDA', 'SELL', 980, 465.85, 456533, '2024-01-15 14:26:30', '2024-01-17', 'TRADER_RING_03', 'NASDAQ'),
('TRADE_RING_NVDA_008', 'ORD_RING_NVDA_008', 'ACC_RING_004', 'INST_NVDA', 'SELL', 2500, 465.90, 1164750, '2024-01-15 14:27:00', '2024-01-17', 'TRADER_RING_04', 'NASDAQ'),

-- Pattern 2: PEP Coordination before Tesla earnings (48 hours before)
('TRADE_PEP_TSLA_001', 'ORD_PEP_TSLA_001', 'ACC_PEP_001', 'INST_TSLA', 'BUY', 800, 248.50, 198800, '2024-01-16 11:30:00', '2024-01-18', 'TRADER_PEP_01', 'NASDAQ'),
('TRADE_PEP_TSLA_002', 'ORD_PEP_TSLA_002', 'ACC_PEP_002', 'INST_TSLA', 'BUY', 750, 248.60, 186450, '2024-01-16 11:32:30', '2024-01-18', 'TRADER_PEP_02', 'NASDAQ'),
('TRADE_PEP_TSLA_003', 'ORD_PEP_TSLA_003', 'ACC_PEP_003', 'INST_TSLA', 'BUY', 1500, 248.75, 373125, '2024-01-16 11:35:00', '2024-01-18', 'TRADER_PEP_03', 'NASDAQ'),

-- Pattern 3: Family Network - Apple coordination (wash trading pattern)
('TRADE_FAM_AAPL_001', 'ORD_FAM_AAPL_001', 'ACC_FAM_001', 'INST_AAPL', 'BUY', 500, 175.25, 87625, '2024-01-17 09:45:00', '2024-01-19', 'TRADER_FAM_01', 'NASDAQ'),
('TRADE_FAM_AAPL_002', 'ORD_FAM_AAPL_002', 'ACC_FAM_002', 'INST_AAPL', 'SELL', 500, 175.25, 87625, '2024-01-17 09:46:15', '2024-01-19', 'TRADER_FAM_02', 'NASDAQ'),
('TRADE_FAM_AAPL_003', 'ORD_FAM_AAPL_003', 'ACC_FAM_003', 'INST_AAPL', 'BUY', 500, 175.30, 87650, '2024-01-17 09:47:30', '2024-01-19', 'TRADER_FAM_03', 'NASDAQ'),
('TRADE_FAM_AAPL_004', 'ORD_FAM_AAPL_004', 'ACC_FAM_004', 'INST_AAPL', 'SELL', 500, 175.30, 87650, '2024-01-17 09:48:45', '2024-01-19', 'TRADER_FAM_04', 'NASDAQ'),

-- Pattern 4: Cross-instrument coordination (GOOGL)
('TRADE_RING_GOOGL_001', 'ORD_RING_GOOGL_001', 'ACC_RING_001', 'INST_GOOGL', 'BUY', 300, 142.75, 42825, '2024-01-18 13:15:00', '2024-01-20', 'TRADER_RING_01', 'NASDAQ'),
('TRADE_RING_GOOGL_002', 'ORD_RING_GOOGL_002', 'ACC_RING_003', 'INST_GOOGL', 'BUY', 320, 142.80, 45696, '2024-01-18 13:16:30', '2024-01-20', 'TRADER_RING_03', 'NASDAQ'),
('TRADE_RING_GOOGL_003', 'ORD_RING_GOOGL_003', 'ACC_RING_005', 'INST_GOOGL', 'BUY', 280, 142.85, 39998, '2024-01-18 13:18:00', '2024-01-20', 'TRADER_RING_05', 'NASDAQ'),

-- Pattern 5: Microsoft coordination with timing patterns
('TRADE_COORD_MSFT_001', 'ORD_COORD_MSFT_001', 'ACC_RING_002', 'INST_MSFT', 'BUY', 400, 420.50, 168200, '2024-01-19 10:30:00', '2024-01-21', 'TRADER_RING_02', 'NASDAQ'),
('TRADE_COORD_MSFT_002', 'ORD_COORD_MSFT_002', 'ACC_RING_004', 'INST_MSFT', 'BUY', 800, 420.55, 336440, '2024-01-19 10:31:45', '2024-01-21', 'TRADER_RING_04', 'NASDAQ'),
('TRADE_COORD_MSFT_003', 'ORD_COORD_MSFT_003', 'ACC_FAM_001', 'INST_MSFT', 'BUY', 350, 420.60, 147210, '2024-01-19 10:33:00', '2024-01-21', 'TRADER_FAM_01', 'NASDAQ'),

-- Pattern 6: JPM coordination (Financial sector)
('TRADE_COORD_JPM_001', 'ORD_COORD_JPM_001', 'ACC_PEP_001', 'INST_JPM', 'BUY', 600, 160.25, 96150, '2024-01-20 14:00:00', '2024-01-22', 'TRADER_PEP_01', 'NYSE'),
('TRADE_COORD_JPM_002', 'ORD_COORD_JPM_002', 'ACC_PEP_003', 'INST_JPM', 'BUY', 1200, 160.30, 192360, '2024-01-20 14:02:15', '2024-01-22', 'TRADER_PEP_03', 'NYSE'),
('TRADE_COORD_JPM_003', 'ORD_COORD_JPM_003', 'ACC_RING_004', 'INST_JPM', 'BUY', 900, 160.35, 144315, '2024-01-20 14:03:30', '2024-01-22', 'TRADER_RING_04', 'NYSE');

-- =============================================================================
-- ADD RECENT COORDINATED TRADES (LAST 7 DAYS FOR GRAPH ANALYSIS)
-- =============================================================================

-- Recent coordinated activity for Graph RAG analysis
INSERT INTO trades (trade_id, order_id, account_id, instrument_id, side, quantity, price, trade_value, trade_time, settlement_date, trader_id, execution_venue) VALUES
-- Yesterday's coordination - NVDA (within 10 minutes)
('TRADE_RECENT_001', 'ORD_RECENT_001', 'ACC_RING_001', 'INST_NVDA', 'BUY', 800, 455.25, 364200, CURRENT_TIMESTAMP() - INTERVAL '1 day', CURRENT_DATE() + INTERVAL '1 day', 'TRADER_RING_01', 'NASDAQ'),
('TRADE_RECENT_002', 'ORD_RECENT_002', 'ACC_RING_002', 'INST_NVDA', 'BUY', 820, 455.30, 373346, CURRENT_TIMESTAMP() - INTERVAL '1 day' + INTERVAL '3 minutes', CURRENT_DATE() + INTERVAL '1 day', 'TRADER_RING_02', 'NASDAQ'),
('TRADE_RECENT_003', 'ORD_RECENT_003', 'ACC_RING_003', 'INST_NVDA', 'BUY', 790, 455.35, 359826, CURRENT_TIMESTAMP() - INTERVAL '1 day' + INTERVAL '7 minutes', CURRENT_DATE() + INTERVAL '1 day', 'TRADER_RING_03', 'NASDAQ'),
('TRADE_RECENT_004', 'ORD_RECENT_004', 'ACC_RING_005', 'INST_NVDA', 'BUY', 810, 455.40, 368874, CURRENT_TIMESTAMP() - INTERVAL '1 day' + INTERVAL '9 minutes', CURRENT_DATE() + INTERVAL '1 day', 'TRADER_RING_05', 'NASDAQ'),

-- Today's family wash trading pattern - Apple
('TRADE_TODAY_001', 'ORD_TODAY_001', 'ACC_FAM_001', 'INST_AAPL', 'BUY', 600, 176.50, 105900, CURRENT_TIMESTAMP() - INTERVAL '2 hours', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_FAM_01', 'NASDAQ'),
('TRADE_TODAY_002', 'ORD_TODAY_002', 'ACC_FAM_002', 'INST_AAPL', 'SELL', 600, 176.50, 105900, CURRENT_TIMESTAMP() - INTERVAL '2 hours' + INTERVAL '5 minutes', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_FAM_02', 'NASDAQ'),
('TRADE_TODAY_003', 'ORD_TODAY_003', 'ACC_FAM_003', 'INST_AAPL', 'BUY', 600, 176.55, 105930, CURRENT_TIMESTAMP() - INTERVAL '2 hours' + INTERVAL '8 minutes', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_FAM_03', 'NASDAQ'),
('TRADE_TODAY_004', 'ORD_TODAY_004', 'ACC_FAM_004', 'INST_AAPL', 'SELL', 600, 176.55, 105930, CURRENT_TIMESTAMP() - INTERVAL '2 hours' + INTERVAL '12 minutes', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_FAM_04', 'NASDAQ'),

-- This morning's PEP coordination - Tesla
('TRADE_MORNING_001', 'ORD_MORNING_001', 'ACC_PEP_001', 'INST_TSLA', 'BUY', 500, 249.75, 124875, CURRENT_TIMESTAMP() - INTERVAL '4 hours', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_PEP_01', 'NASDAQ'),
('TRADE_MORNING_002', 'ORD_MORNING_002', 'ACC_PEP_002', 'INST_TSLA', 'BUY', 480, 249.80, 119904, CURRENT_TIMESTAMP() - INTERVAL '4 hours' + INTERVAL '6 minutes', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_PEP_02', 'NASDAQ'),
('TRADE_MORNING_003', 'ORD_MORNING_003', 'ACC_PEP_003', 'INST_TSLA', 'BUY', 950, 249.85, 237357, CURRENT_TIMESTAMP() - INTERVAL '4 hours' + INTERVAL '11 minutes', CURRENT_DATE() + INTERVAL '2 days', 'TRADER_PEP_03', 'NASDAQ');

-- =============================================================================
-- UPDATE AI SCORES FOR COORDINATED TRADES
-- =============================================================================

-- Add high-risk AI scores for coordinated trades
INSERT INTO ai_surveillance_scores (score_id, model_name, account_id, trade_id, instrument_id, score_date, risk_score, confidence_level, model_features, model_version)
SELECT
    CONCAT('SCORE_COORD_', trade_id) AS score_id,
    'COORDINATION_DETECTION_V1' AS model_name,
    account_id,
    trade_id,
    instrument_id,
    DATE(trade_time) AS score_date,
    0.85 + UNIFORM(0.0, 0.12, RANDOM()) AS risk_score, -- High coordination risk
    0.90 + UNIFORM(0.0, 0.08, RANDOM()) AS confidence_level, -- High confidence
    OBJECT_CONSTRUCT(
        'coordination_pattern', 'TIMING_BASED',
        'time_window_minutes', CASE
            WHEN trade_id LIKE '%RING%' THEN 15
            WHEN trade_id LIKE '%FAM%' THEN 8
            WHEN trade_id LIKE '%PEP%' THEN 12
            ELSE 20
        END,
        'similar_quantity_flag', TRUE,
        'similar_price_flag', TRUE,
        'cross_account_correlation', 0.85 + UNIFORM(0.0, 0.12, RANDOM()),
        'coordination_strength', CASE
            WHEN trade_id LIKE '%RING%' THEN 'HIGH'
            WHEN trade_id LIKE '%FAM%' THEN 'MEDIUM'
            WHEN trade_id LIKE '%PEP%' THEN 'CRITICAL'
            ELSE 'LOW'
        END
    ) AS model_features,
    'v1.2.0' AS model_version
FROM trades
WHERE trade_id LIKE '%RING%'
   OR trade_id LIKE '%FAM%'
   OR trade_id LIKE '%PEP%'
   OR trade_id LIKE '%COORD%'
   OR trade_id LIKE '%RECENT%'
   OR trade_id LIKE '%TODAY%'
   OR trade_id LIKE '%MORNING%';

-- =============================================================================
-- VERIFICATION QUERIES
-- =============================================================================

SELECT 'Enhanced suspicious data generation completed!' AS status;

-- Show coordination statistics
SELECT
    'Coordination Summary' AS analysis_type,
    COUNT(DISTINCT account_id) AS coordinated_accounts,
    COUNT(*) AS coordinated_trades,
    COUNT(DISTINCT instrument_id) AS coordinated_instruments,
    MIN(trade_time) AS earliest_coordination,
    MAX(trade_time) AS latest_coordination
FROM trades
WHERE trade_id LIKE '%RING%'
   OR trade_id LIKE '%FAM%'
   OR trade_id LIKE '%PEP%'
   OR trade_id LIKE '%COORD%'
   OR trade_id LIKE '%RECENT%'
   OR trade_id LIKE '%TODAY%'
   OR trade_id LIKE '%MORNING%';

-- Show coordination by pattern type
SELECT
    CASE
        WHEN trade_id LIKE '%RING%' THEN 'TRADING_RING'
        WHEN trade_id LIKE '%FAM%' THEN 'FAMILY_NETWORK'
        WHEN trade_id LIKE '%PEP%' THEN 'PEP_COORDINATION'
        WHEN trade_id LIKE '%COORD%' THEN 'CROSS_COORDINATION'
        WHEN trade_id LIKE '%RECENT%' THEN 'RECENT_ACTIVITY'
        WHEN trade_id LIKE '%TODAY%' THEN 'TODAY_ACTIVITY'
        WHEN trade_id LIKE '%MORNING%' THEN 'MORNING_ACTIVITY'
        ELSE 'OTHER'
    END AS pattern_type,
    COUNT(*) AS trade_count,
    COUNT(DISTINCT account_id) AS account_count,
    ROUND(AVG(trade_value), 0) AS avg_trade_value
FROM trades
WHERE trade_id LIKE '%RING%'
   OR trade_id LIKE '%FAM%'
   OR trade_id LIKE '%PEP%'
   OR trade_id LIKE '%COORD%'
   OR trade_id LIKE '%RECENT%'
   OR trade_id LIKE '%TODAY%'
   OR trade_id LIKE '%MORNING%'
GROUP BY pattern_type
ORDER BY trade_count DESC;

-- Show recent coordination (last 7 days)
SELECT
    'Recent Coordination Activity' AS summary,
    COUNT(*) AS recent_suspicious_trades,
    COUNT(DISTINCT account_id) AS recent_accounts,
    ROUND(SUM(trade_value), 0) AS total_suspicious_value
FROM trades
WHERE (trade_id LIKE '%RING%'
    OR trade_id LIKE '%FAM%'
    OR trade_id LIKE '%PEP%'
    OR trade_id LIKE '%COORD%'
    OR trade_id LIKE '%RECENT%'
    OR trade_id LIKE '%TODAY%'
    OR trade_id LIKE '%MORNING%')
  AND trade_time >= CURRENT_DATE() - 7;
