-- =============================================================================
-- TRADE SURVEILLANCE DEMO: DATABASE SETUP
-- Executive Demo for Financial Services Firm
-- =============================================================================

-- Create the main database and schema for trade surveillance
CREATE DATABASE IF NOT EXISTS TRADE_SURVEILLANCE_DEMO;
USE DATABASE TRADE_SURVEILLANCE_DEMO;

CREATE SCHEMA IF NOT EXISTS SURVEILLANCE;
USE SCHEMA SURVEILLANCE;

-- =============================================================================
-- CORE MARKET DATA TABLES
-- =============================================================================

-- Instruments table (stocks, bonds, options, etc.)
CREATE OR REPLACE TABLE instruments (
    instrument_id STRING PRIMARY KEY
    , symbol STRING NOT NULL
    , instrument_type STRING NOT NULL -- 'EQUITY', 'BOND', 'OPTION', 'FUTURE'
    , exchange STRING NOT NULL
    , sector STRING
    , market_cap NUMBER(15,2)
    , is_active BOOLEAN DEFAULT TRUE
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Market data for pricing
CREATE OR REPLACE TABLE market_data (
    market_data_id STRING PRIMARY KEY
    , instrument_id STRING NOT NULL
    , trade_date DATE NOT NULL
    , open_price NUMBER(12,4)
    , high_price NUMBER(12,4)
    , low_price NUMBER(12,4)
    , close_price NUMBER(12,4)
    , volume NUMBER(15,0)
    , vwap NUMBER(12,4) -- Volume Weighted Average Price
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

-- =============================================================================
-- CUSTOMER AND ACCOUNT DATA
-- =============================================================================

-- Customer master data
CREATE OR REPLACE TABLE customers (
    customer_id STRING PRIMARY KEY
    , customer_type STRING NOT NULL -- 'RETAIL', 'INSTITUTIONAL', 'INTERNAL'
    , customer_name STRING NOT NULL
    , registration_date DATE NOT NULL
    , kyc_status STRING DEFAULT 'PENDING' -- 'APPROVED', 'PENDING', 'REJECTED'
    , risk_rating STRING DEFAULT 'MEDIUM' -- 'LOW', 'MEDIUM', 'HIGH'
    , aum NUMBER(15,2) -- Assets Under Management
    , country STRING
    , is_pep BOOLEAN DEFAULT FALSE -- Politically Exposed Person
    , is_active BOOLEAN DEFAULT TRUE
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Trading accounts
CREATE OR REPLACE TABLE accounts (
    account_id STRING PRIMARY KEY
    , customer_id STRING NOT NULL
    , account_type STRING NOT NULL -- 'INDIVIDUAL', 'JOINT', 'CORPORATE', 'FUND'
    , account_status STRING DEFAULT 'ACTIVE' -- 'ACTIVE', 'SUSPENDED', 'CLOSED'
    , opening_date DATE NOT NULL
    , cash_balance NUMBER(15,2) DEFAULT 0
    , margin_limit NUMBER(15,2) DEFAULT 0
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- =============================================================================
-- TRADING DATA TABLES
-- =============================================================================

-- Orders table (buy/sell intentions)
CREATE OR REPLACE TABLE orders (
    order_id STRING PRIMARY KEY
    , account_id STRING NOT NULL
    , instrument_id STRING NOT NULL
    , order_type STRING NOT NULL -- 'MARKET', 'LIMIT', 'STOP', 'STOP_LIMIT'
    , side STRING NOT NULL -- 'BUY', 'SELL'
    , quantity NUMBER(15,0) NOT NULL
    , price NUMBER(12,4) -- NULL for market orders
    , time_in_force STRING DEFAULT 'DAY' -- 'DAY', 'GTC', 'IOC', 'FOK'
    , order_status STRING DEFAULT 'NEW' -- 'NEW', 'FILLED', 'CANCELLED', 'REJECTED'
    , order_time TIMESTAMP_NTZ NOT NULL
    , trader_id STRING
    , execution_venue STRING
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (account_id) REFERENCES accounts(account_id)
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

-- Trades table (actual executions)
CREATE OR REPLACE TABLE trades (
    trade_id STRING PRIMARY KEY
    , order_id STRING NOT NULL
    , account_id STRING NOT NULL
    , instrument_id STRING NOT NULL
    , side STRING NOT NULL -- 'BUY', 'SELL'
    , quantity NUMBER(15,0) NOT NULL
    , price NUMBER(12,4) NOT NULL
    , trade_value NUMBER(15,2) NOT NULL
    , trade_time TIMESTAMP_NTZ NOT NULL
    , settlement_date DATE NOT NULL
    , commission NUMBER(8,2) DEFAULT 0
    , trader_id STRING
    , counterparty STRING
    , execution_venue STRING NOT NULL
    , trade_flags ARRAY -- For marking special conditions
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (order_id) REFERENCES orders(order_id)
    , FOREIGN KEY (account_id) REFERENCES accounts(account_id)
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

-- =============================================================================
-- SURVEILLANCE AND COMPLIANCE TABLES
-- =============================================================================

-- Position tracking for limit monitoring
CREATE OR REPLACE TABLE positions (
    position_id STRING PRIMARY KEY
    , account_id STRING NOT NULL
    , instrument_id STRING NOT NULL
    , position_date DATE NOT NULL
    , long_quantity NUMBER(15,0) DEFAULT 0
    , short_quantity NUMBER(15,0) DEFAULT 0
    , net_quantity NUMBER(15,0) DEFAULT 0
    , market_value NUMBER(15,2)
    , unrealized_pnl NUMBER(15,2)
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , UNIQUE (account_id, instrument_id, position_date)
    , FOREIGN KEY (account_id) REFERENCES accounts(account_id)
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

-- News and events for insider trading detection
CREATE OR REPLACE TABLE market_events (
    event_id STRING PRIMARY KEY
    , instrument_id STRING NOT NULL
    , event_type STRING NOT NULL -- 'EARNINGS', 'MERGER', 'SPLIT', 'DIVIDEND', 'NEWS'
    , event_date DATE NOT NULL
    , announcement_time TIMESTAMP_NTZ
    , event_description STRING
    , price_impact_percent NUMBER(8,4) -- Price change after announcement
    , is_material BOOLEAN DEFAULT FALSE -- Material information
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

-- Surveillance alerts table
CREATE OR REPLACE TABLE surveillance_alerts (
    alert_id STRING PRIMARY KEY
    , alert_type STRING NOT NULL -- 'INSIDER_TRADING', 'WASH_TRADING', 'FRONT_RUNNING', etc.
    , account_id STRING
    , instrument_id STRING
    , trade_id STRING
    , alert_time TIMESTAMP_NTZ NOT NULL
    , severity STRING NOT NULL -- 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL'
    , status STRING DEFAULT 'OPEN' -- 'OPEN', 'INVESTIGATING', 'CLOSED', 'ESCALATED'
    , description STRING NOT NULL
    , risk_score NUMBER(5,2) -- AI-generated risk score 0-100
    , assigned_to STRING
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (account_id) REFERENCES accounts(account_id)
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
    , FOREIGN KEY (trade_id) REFERENCES trades(trade_id)
);

-- AI model results for enhanced surveillance
CREATE OR REPLACE TABLE ai_surveillance_scores (
    score_id STRING PRIMARY KEY
    , model_name STRING NOT NULL -- 'ANOMALY_DETECTION', 'INSIDER_TRADING_CLASSIFIER', etc.
    , account_id STRING
    , trade_id STRING
    , instrument_id STRING
    , score_date DATE NOT NULL
    , risk_score NUMBER(8,4) -- Normalized 0-1 risk score
    , confidence_level NUMBER(8,4) -- Model confidence 0-1
    , model_features OBJECT -- JSON of features used
    , model_version STRING
    , created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
    , FOREIGN KEY (account_id) REFERENCES accounts(account_id)
    , FOREIGN KEY (trade_id) REFERENCES trades(trade_id)
    , FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

-- =============================================================================
-- CREATE INDEXES FOR PERFORMANCE
-- =============================================================================

-- Trades table indexes (critical for surveillance queries)
CREATE INDEX IF NOT EXISTS idx_trades_time ON trades(trade_time);
CREATE INDEX IF NOT EXISTS idx_trades_account ON trades(account_id);
CREATE INDEX IF NOT EXISTS idx_trades_instrument ON trades(instrument_id);
CREATE INDEX IF NOT EXISTS idx_trades_account_time ON trades(account_id, trade_time);

-- Market data indexes
CREATE INDEX IF NOT EXISTS idx_market_data_date ON market_data(trade_date);
CREATE INDEX IF NOT EXISTS idx_market_data_instrument ON market_data(instrument_id);

-- Surveillance alerts indexes
CREATE INDEX IF NOT EXISTS idx_alerts_time ON surveillance_alerts(alert_time);
CREATE INDEX IF NOT EXISTS idx_alerts_type ON surveillance_alerts(alert_type);
CREATE INDEX IF NOT EXISTS idx_alerts_status ON surveillance_alerts(status);

SELECT 'Database schema created successfully for Trade Surveillance Demo' AS status;

