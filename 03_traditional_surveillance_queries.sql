-- =============================================================================
-- TRADE SURVEILLANCE DEMO: TRADITIONAL SURVEILLANCE QUERIES
-- Demonstrates rule-based surveillance patterns before AI enhancement
-- =============================================================================

USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- 1. INSIDER TRADING DETECTION
-- =============================================================================

-- Detect large trades before material events
CREATE OR REPLACE VIEW insider_trading_alerts AS
SELECT
    t.trade_id
    , t.account_id
    , c.customer_name
    , t.instrument_id
    , i.symbol
    , t.side
    , t.quantity
    , t.trade_value
    , t.trade_time
    , me.event_type
    , me.event_date
    , me.announcement_time
    , me.price_impact_percent
    , DATEDIFF(hour, t.trade_time, me.announcement_time) AS hours_before_event
    , CASE
        WHEN t.trade_value > 100000 AND DATEDIFF(hour, t.trade_time, me.announcement_time) BETWEEN 1 AND 72
        THEN 'HIGH'
        WHEN t.trade_value > 50000 AND DATEDIFF(hour, t.trade_time, me.announcement_time) BETWEEN 1 AND 168
        THEN 'MEDIUM'
        ELSE 'LOW'
    END AS insider_risk_level
FROM trades t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    JOIN instruments i ON t.instrument_id = i.instrument_id
    JOIN market_events me ON t.instrument_id = me.instrument_id
WHERE
    -- Trade occurred before the event announcement
    t.trade_time < me.announcement_time
    -- Trade occurred within 7 days before the event
    AND DATEDIFF(hour, t.trade_time, me.announcement_time) <= 168
    -- Material events only
    AND me.is_material = TRUE
    -- Significant trade size
    AND t.trade_value > 50000
ORDER BY t.trade_value DESC, hours_before_event ASC;

-- Query the insider trading alerts
SELECT
    'Insider Trading Detection Results' AS analysis_type
    , COUNT(*) AS total_alerts
    , COUNT(CASE WHEN insider_risk_level = 'HIGH' THEN 1 END) AS high_risk_alerts
    , COUNT(CASE WHEN insider_risk_level = 'MEDIUM' THEN 1 END) AS medium_risk_alerts
    , SUM(trade_value) AS total_suspicious_value
FROM insider_trading_alerts;

SELECT 1;

-- Show specific high-risk insider trading cases
SELECT
    customer_name
    , symbol
    , side
    , quantity
    , trade_value
    , TO_CHAR(trade_time, 'YYYY-MM-DD HH24:MI') AS trade_time
    , event_type
    , TO_CHAR(announcement_time, 'YYYY-MM-DD HH24:MI') AS announcement_time
    , hours_before_event
    , price_impact_percent || '%' AS price_impact
    , insider_risk_level
FROM insider_trading_alerts
WHERE insider_risk_level = 'HIGH'
ORDER BY trade_value DESC;

SELECT 2;

-- =============================================================================
-- 2. WASH TRADING DETECTION
-- =============================================================================

-- Detect potential wash trading patterns
CREATE OR REPLACE VIEW wash_trading_detection AS
WITH trading_pairs AS (
    SELECT
        t1.trade_id AS buy_trade_id
        , t2.trade_id AS sell_trade_id
        , t1.account_id AS buy_account
        , t2.account_id AS sell_account
        , t1.instrument_id
        , i.symbol
        , t1.quantity AS buy_quantity
        , t2.quantity AS sell_quantity
        , t1.price AS buy_price
        , t2.price AS sell_price
        , t1.trade_time AS buy_time
        , t2.trade_time AS sell_time
        , ABS(DATEDIFF(minute, t1.trade_time, t2.trade_time)) AS time_diff_minutes
        , ABS(t1.price - t2.price) / t1.price * 100 AS price_diff_percent
    FROM trades t1
        JOIN trades t2 ON t1.instrument_id = t2.instrument_id
        JOIN instruments i ON t1.instrument_id = i.instrument_id
    WHERE
        -- One buy, one sell
        t1.side = 'BUY' AND t2.side = 'SELL'
        -- Different accounts (but could be same beneficial owner)
        AND t1.account_id != t2.account_id
        -- Similar quantities (within 5%)
        AND ABS(t1.quantity - t2.quantity) / t1.quantity <= 0.05
        -- Similar prices (within 1%)
        AND ABS(t1.price - t2.price) / t1.price <= 0.01
        -- Trades within 30 minutes of each other
        AND ABS(DATEDIFF(minute, t1.trade_time, t2.trade_time)) <= 30
        -- Recent trades only
        AND t1.trade_time >= CURRENT_DATE() - 30
)
SELECT
    *
    , CASE
        WHEN time_diff_minutes <= 5 AND price_diff_percent <= 0.1 THEN 'CRITICAL'
        WHEN time_diff_minutes <= 15 AND price_diff_percent <= 0.5 THEN 'HIGH'
        WHEN time_diff_minutes <= 30 AND price_diff_percent <= 1.0 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS wash_trading_risk
FROM trading_pairs;

-- Show wash trading analysis
SELECT
    'Wash Trading Detection Results' AS analysis_type
    , COUNT(*) AS potential_wash_pairs
    , COUNT(CASE WHEN wash_trading_risk = 'CRITICAL' THEN 1 END) AS critical_risk
    , COUNT(CASE WHEN wash_trading_risk = 'HIGH' THEN 1 END) AS high_risk
    , SUM(buy_quantity * buy_price) AS total_volume_value
FROM wash_trading_detection;

SELECT 3;

-- Show specific wash trading cases
SELECT
    symbol
    , buy_account
    , sell_account
    , buy_quantity
    , sell_quantity
    , ROUND(buy_price, 2) AS buy_price
    , ROUND(sell_price, 2) AS sell_price
    , time_diff_minutes
    , ROUND(price_diff_percent, 4) AS price_diff_percent
    , wash_trading_risk
FROM wash_trading_detection
WHERE wash_trading_risk IN ('CRITICAL', 'HIGH')
ORDER BY wash_trading_risk DESC, time_diff_minutes ASC;

SELECT 4;

-- =============================================================================
-- 3. POSITION LIMIT MONITORING
-- =============================================================================

-- Calculate current positions and check against limits
CREATE OR REPLACE VIEW position_limit_monitoring AS
WITH current_positions AS (
    SELECT
        t.account_id
        , c.customer_name
        , t.instrument_id
        , i.symbol
        , SUM(CASE WHEN t.side = 'BUY' THEN t.quantity ELSE -t.quantity END) AS net_position
        , SUM(CASE WHEN t.side = 'BUY' THEN t.trade_value ELSE -t.trade_value END) AS net_value
        , COUNT(*) AS total_trades
        , MAX(t.trade_time) AS last_trade_time
    FROM trades t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN customers c ON a.customer_id = c.customer_id
        JOIN instruments i ON t.instrument_id = i.instrument_id
    WHERE t.trade_time >= CURRENT_DATE() - 30
    GROUP BY t.account_id, c.customer_name, t.instrument_id, i.symbol
),
position_limits AS (
    SELECT
        cp.*
        , CASE c.customer_type
            WHEN 'RETAIL' THEN 50000 -- $50K limit for retail
            WHEN 'INSTITUTIONAL' THEN 10000000 -- $10M limit for institutional
            ELSE 100000 -- $100K default limit
        END AS position_limit
        , ABS(net_value) / CASE c.customer_type
            WHEN 'RETAIL' THEN 50000
            WHEN 'INSTITUTIONAL' THEN 10000000
            ELSE 100000
        END AS limit_utilization_percent
    FROM current_positions cp
        JOIN accounts a ON cp.account_id = a.account_id
        JOIN customers c ON a.customer_id = c.customer_id
)
SELECT
    *
    , CASE
        WHEN limit_utilization_percent > 1.0 THEN 'VIOLATION'
        WHEN limit_utilization_percent > 0.9 THEN 'WARNING'
        WHEN limit_utilization_percent > 0.75 THEN 'WATCH'
        ELSE 'NORMAL'
    END AS limit_status
FROM position_limits;

-- Show position limit analysis
SELECT
    'Position Limit Monitoring Results' AS analysis_type
    , COUNT(*) AS total_positions
    , COUNT(CASE WHEN limit_status = 'VIOLATION' THEN 1 END) AS violations
    , COUNT(CASE WHEN limit_status = 'WARNING' THEN 1 END) AS warnings
    , COUNT(CASE WHEN limit_status = 'WATCH' THEN 1 END) AS watch_list
FROM position_limit_monitoring;

SELECT 5;

-- Show specific position limit issues
SELECT
    customer_name
    , symbol
    , net_position
    , ROUND(net_value, 2) AS net_value
    , ROUND(position_limit, 2) AS position_limit
    , ROUND(limit_utilization_percent * 100, 1) || '%' AS utilization_percent
    , limit_status
    , TO_CHAR(last_trade_time, 'YYYY-MM-DD HH24:MI') AS last_trade
FROM position_limit_monitoring
WHERE limit_status IN ('VIOLATION', 'WARNING')
ORDER BY limit_utilization_percent DESC;

SELECT 6;

-- =============================================================================
-- 4. LARGE TRADER MONITORING
-- =============================================================================

-- Identify large traders requiring additional monitoring
CREATE OR REPLACE VIEW large_trader_analysis AS
WITH daily_trading_volume AS (
    SELECT
        t.account_id
        , c.customer_name
        , DATE(t.trade_time) AS trade_date
        , COUNT(*) AS trade_count
        , SUM(t.trade_value) AS daily_volume
        , SUM(CASE WHEN t.side = 'BUY' THEN t.trade_value ELSE 0 END) AS buy_volume
        , SUM(CASE WHEN t.side = 'SELL' THEN t.trade_value ELSE 0 END) AS sell_volume
    FROM trades t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN customers c ON a.customer_id = c.customer_id
    WHERE t.trade_time >= CURRENT_DATE() - 30
    GROUP BY t.account_id, c.customer_name, DATE(t.trade_time)
),
large_trader_thresholds AS (
    SELECT
        *
        , CASE
            WHEN daily_volume > 10000000 THEN 'BLOCK_TRADER' -- $10M+ per day
            WHEN daily_volume > 1000000 THEN 'LARGE_TRADER' -- $1M+ per day
            WHEN trade_count > 100 THEN 'HIGH_FREQUENCY'
            ELSE 'NORMAL'
        END AS trader_classification
    FROM daily_trading_volume
)
SELECT
    account_id
    , customer_name
    , trade_date
    , trade_count
    , ROUND(daily_volume, 2) AS daily_volume
    , ROUND(buy_volume, 2) AS buy_volume
    , ROUND(sell_volume, 2) AS sell_volume
    , trader_classification
FROM large_trader_thresholds
WHERE trader_classification != 'NORMAL';

-- Show large trader analysis
SELECT
    'Large Trader Analysis' AS analysis_type
    , COUNT(DISTINCT account_id) AS unique_large_traders
    , COUNT(CASE WHEN trader_classification = 'BLOCK_TRADER' THEN 1 END) AS block_traders
    , COUNT(CASE WHEN trader_classification = 'LARGE_TRADER' THEN 1 END) AS large_traders
    , COUNT(CASE WHEN trader_classification = 'HIGH_FREQUENCY' THEN 1 END) AS high_frequency_traders
    , SUM(daily_volume) AS total_large_trader_volume
FROM large_trader_analysis;

SELECT 7;

-- =============================================================================
-- 5. MARKET MANIPULATION DETECTION (SPOOFING)
-- =============================================================================

-- Detect potential spoofing patterns (large orders that get cancelled)
CREATE OR REPLACE VIEW spoofing_detection AS
WITH order_patterns AS (
    SELECT
        o.account_id
        , c.customer_name
        , o.instrument_id
        , i.symbol
        , DATE(o.order_time) AS order_date
        , COUNT(CASE WHEN o.order_status = 'CANCELLED' AND o.quantity > 1000 THEN 1 END) AS large_cancellations
        , COUNT(CASE WHEN o.order_status = 'FILLED' THEN 1 END) AS filled_orders
        , COUNT(*) AS total_orders
        , AVG(CASE WHEN o.order_status = 'CANCELLED' THEN o.quantity END) AS avg_cancelled_size
        , AVG(CASE WHEN o.order_status = 'FILLED' THEN o.quantity END) AS avg_filled_size
    FROM orders o
        JOIN accounts a ON o.account_id = a.account_id
        JOIN customers c ON a.customer_id = c.customer_id
        JOIN instruments i ON o.instrument_id = i.instrument_id
    WHERE o.order_time >= CURRENT_DATE() - 30
    GROUP BY o.account_id, c.customer_name, o.instrument_id, i.symbol, DATE(o.order_time)
    HAVING COUNT(*) > 10 -- Only accounts with significant order activity
)
SELECT
    *
    , CASE
        WHEN large_cancellations > 5 AND large_cancellations::FLOAT / total_orders > 0.3 THEN 'HIGH_SPOOFING_RISK'
        WHEN large_cancellations > 2 AND large_cancellations::FLOAT / total_orders > 0.2 THEN 'MEDIUM_SPOOFING_RISK'
        ELSE 'LOW_RISK'
    END AS spoofing_risk_level
    , ROUND(large_cancellations::FLOAT / total_orders * 100, 1) AS cancellation_rate_percent
FROM order_patterns
WHERE large_cancellations > 0;

-- Show spoofing analysis (if we had more order data)
SELECT
    'Spoofing Detection Analysis' AS analysis_type
    , COALESCE(COUNT(*), 0) AS potential_spoofing_days
    , COALESCE(COUNT(CASE WHEN spoofing_risk_level = 'HIGH_SPOOFING_RISK' THEN 1 END), 0) AS high_risk_days
    , COALESCE(SUM(large_cancellations), 0) AS total_large_cancellations
FROM spoofing_detection;

SELECT 8;

-- =============================================================================
-- 6. CROSS-MARKET SURVEILLANCE SUMMARY
-- =============================================================================

-- Comprehensive surveillance dashboard
CREATE OR REPLACE VIEW surveillance_dashboard AS
SELECT
    'Insider Trading' AS surveillance_type
    , COUNT(*) AS alert_count
    , SUM(CASE WHEN insider_risk_level = 'HIGH' THEN 1 ELSE 0 END) AS high_risk_count
    , NULL AS total_volume
FROM insider_trading_alerts
WHERE insider_risk_level IN ('HIGH', 'MEDIUM')

UNION ALL

SELECT
    'Wash Trading' AS surveillance_type
    , COUNT(*) AS alert_count
    , SUM(CASE WHEN wash_trading_risk IN ('CRITICAL', 'HIGH') THEN 1 ELSE 0 END) AS high_risk_count
    , SUM(buy_quantity * buy_price) AS total_volume
FROM wash_trading_detection

UNION ALL

SELECT
    'Position Limits' AS surveillance_type
    , COUNT(*) AS alert_count
    , SUM(CASE WHEN limit_status = 'VIOLATION' THEN 1 ELSE 0 END) AS high_risk_count
    , SUM(ABS(net_value)) AS total_volume
FROM position_limit_monitoring
WHERE limit_status IN ('VIOLATION', 'WARNING')

UNION ALL

SELECT
    'Large Trader' AS surveillance_type
    , COUNT(DISTINCT account_id) AS alert_count
    , SUM(CASE WHEN trader_classification = 'BLOCK_TRADER' THEN 1 ELSE 0 END) AS high_risk_count
    , SUM(daily_volume) AS total_volume
FROM large_trader_analysis;

-- Display the surveillance dashboard
SELECT
    surveillance_type
    , alert_count
    , high_risk_count
    , COALESCE(ROUND(total_volume, 0), 0) AS total_volume_involved
    , CASE
        WHEN high_risk_count > 0 THEN '🔴 Action Required'
        WHEN alert_count > 0 THEN '🟡 Monitor'
        ELSE '🟢 Normal'
    END AS status
FROM surveillance_dashboard
ORDER BY high_risk_count DESC, alert_count DESC;

SELECT 9;

SELECT 'Traditional surveillance queries completed successfully!' AS completion_status;

