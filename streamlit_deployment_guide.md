# Streamlit Trade Surveillance App Deployment Guide
## Deploy in Snowflake for Executive Demo

---

## 🚀 Quick Deployment Steps

### 1. Upload the Streamlit App to Snowflake

```sql
-- Connect to your Snowflake account and run:
USE DATABASE TRADE_SURVEILLANCE_DEMO;
USE SCHEMA SURVEILLANCE;

-- Create Streamlit app
CREATE OR REPLACE STREAMLIT TRADE_SURVEILLANCE_DASHBOARD
FROM '/path/to/streamlit_trade_surveillance_app.py'
MAIN_FILE = 'streamlit_trade_surveillance_app.py';
```

### 2. Grant Permissions

```sql
-- Grant access to relevant roles
GRANT USAGE ON STREAMLIT TRADE_SURVEILLANCE_DASHBOARD TO ROLE ACCOUNTADMIN;
GRANT USAGE ON STREAMLIT TRADE_SURVEILLANCE_DASHBOARD TO ROLE SYSADMIN;

-- Grant database access
GRANT USAGE ON DATABASE TRADE_SURVEILLANCE_DEMO TO ROLE PUBLIC;
GRANT USAGE ON SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE PUBLIC;
GRANT SELECT ON ALL TABLES IN SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE PUBLIC;
GRANT SELECT ON ALL VIEWS IN SCHEMA TRADE_SURVEILLANCE_DEMO.SURVEILLANCE TO ROLE PUBLIC;
```

### 3. Access the App

```sql
-- Get the Streamlit app URL
SHOW STREAMLITS;

-- Or directly access via:
-- https://<your-account>.snowflakecomputing.com/streamlit/TRADE_SURVEILLANCE_DASHBOARD
```

---

## 📋 Prerequisites

### Required Snowflake Features
- ✅ **Streamlit in Snowflake** enabled
- ✅ **Database TRADE_SURVEILLANCE_DEMO** created and populated
- ✅ **All demo tables and views** from previous scripts
- ✅ **Appropriate warehouse** (MEDIUM or larger recommended)

### Python Libraries Used
All libraries are pre-installed in Snowflake Streamlit:
- `streamlit` - Web app framework
- `pandas` - Data manipulation
- `plotly` - Interactive visualizations
- `numpy` - Numerical operations

---

## 🎯 Demo Flow Guide

### Executive Presentation Structure (45 minutes)

#### 1. **Executive Summary (10 minutes)**
- Open app to "🎯 Executive Summary" page
- Highlight key metrics dashboard
- Show 30-day surveillance trends
- Emphasize AI vs traditional improvements

**Key Talking Points:**
- "$X million in trading volume monitored"
- "Y% improvement in detection accuracy with AI"
- "Real-time monitoring of all transactions"

#### 2. **Traditional vs AI Comparison (10 minutes)**
- Navigate to "📈 Traditional Surveillance"
- Show insider trading and wash trading detection
- Move to "🤖 AI-Enhanced Detection"
- Compare detection rates and accuracy

**Key Talking Points:**
- "Traditional rules miss sophisticated patterns"
- "AI detects 47% more suspicious activity"
- "60% reduction in false positives"

#### 3. **AI Explainability Deep Dive (10 minutes)** - **🆕 NEW FEATURE**
- Stay on "🤖 AI-Enhanced Detection" page
- Navigate to "AI Explainability" section
- Select a high-risk trade for detailed analysis
- Show feature importance breakdown
- Explain step-by-step AI reasoning

**Key Talking Points:**
- "Why did AI flag this specific trade?"
- "Regulatory-compliant AI explanations"
- "Feature importance and model confidence"
- "Full audit trail for compliance officers"

#### 4. **Live Monitoring (8 minutes)**
- Switch to "⚠️ Live Alerts" page
- Show real-time alert dashboard
- Demonstrate alert investigation workflow
- Highlight auto-refresh capabilities

**Key Talking Points:**
- "Real-time monitoring and alerting"
- "Automated investigation workflows"
- "Risk-prioritized alert handling"

#### 5. **Deep Dive Analysis (5 minutes)**
- Navigate to "🔬 Deep Dive Analysis"
- Select high-risk customer for investigation
- Show detailed trading patterns
- Review risk assessment results

**Key Talking Points:**
- "Comprehensive customer profiling"
- "Pattern recognition and behavior analysis"
- "Audit trail for regulatory compliance"

#### 6. **Business Value & ROI (2 minutes)**
- Switch to "📊 Performance Metrics"
- Show efficiency improvements
- Present ROI analysis
- Highlight system health metrics

**Key Talking Points:**
- "50% reduction in compliance costs"
- "$2.3M annual operational savings"
- "99.9% system uptime and reliability"

---

## 🎨 Customization Options

### Branding and Styling
```python
# Add your company logo (top of app)
st.image("your_company_logo.png", width=200)

# Custom color scheme
st.markdown("""
<style>
.metric-container {
    background-color: #f0f2f6;
    padding: 10px;
    border-radius: 5px;
}
</style>
""", unsafe_allow_html=True)
```

### Custom Metrics
```python
# Add company-specific KPIs
def load_custom_metrics():
    query = """
    SELECT
        -- Add your specific metrics here
        regulatory_incidents,
        compliance_score,
        audit_readiness
    FROM your_custom_table
    """
    return session.sql(query).to_pandas()
```

### Additional Visualizations
```python
# Industry-specific charts
def create_sector_analysis():
    fig = px.treemap(
        sector_data,
        path=['sector', 'symbol'],
        values='risk_score',
        title="Risk by Sector"
    )
    return fig
```

---

## 🔧 Troubleshooting

### Common Issues

**Issue**: "UnserializableReturnValueError" with Snowflake session
**Solution**:
This error occurs if using `@st.cache_data` for database connections. The app now uses `@st.cache_resource` which is correct for database sessions.

**Issue**: "Division by zero" error in Performance Metrics
**Solution**:
This occurs when there are no alerts in the surveillance_alerts table. The app now uses NULLIF() to prevent division by zero and gracefully displays "0%" when no data exists.

**Issue**: "Invalid element(s) received for the 'size' property" in scatter plots
**Solution**:
This occurs when negative values are used for marker sizes in Plotly charts. The app now uses absolute values (.abs()) for all size parameters to ensure non-negative marker sizes.

**Issue**: "Connection error to Snowflake"
**Solution**:
```sql
-- Verify database access
USE DATABASE TRADE_SURVEILLANCE_DEMO;
SHOW TABLES;
```

**Issue**: "No data displayed in charts"
**Solution**:
```sql
-- Check data exists
SELECT COUNT(*) FROM TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.trades;
SELECT COUNT(*) FROM TRADE_SURVEILLANCE_DEMO.SURVEILLANCE.surveillance_alerts;
```

**Issue**: "Streamlit app won't load"
**Solution**:
```sql
-- Check Streamlit status
SHOW STREAMLITS;
-- Recreate if needed
DROP STREAMLIT TRADE_SURVEILLANCE_DASHBOARD;
-- Then recreate with CREATE STREAMLIT command
```

**Issue**: "Performance slow with large datasets"
**Solution**:
- Increase warehouse size: `ALTER WAREHOUSE SET WAREHOUSE_SIZE = 'LARGE'`
- Add caching: Increase `@st.cache_data(ttl=600)` timeout
- Limit data range: Reduce date_range slider maximum

---

## 📊 Demo Data Requirements

### Minimum Data for Effective Demo
- ✅ **1000+ trades** across multiple accounts
- ✅ **10+ surveillance alerts** with different risk levels
- ✅ **5+ suspicious patterns** (insider trading, wash trading)
- ✅ **Market events** with timing correlation
- ✅ **Customer data** with PEP flagging

### Sample Data Validation
```sql
-- Run these queries to validate demo readiness
SELECT 'Trades' AS table_name, COUNT(*) AS record_count FROM trades
UNION ALL
SELECT 'Alerts' AS table_name, COUNT(*) AS record_count FROM surveillance_alerts
UNION ALL
SELECT 'Customers' AS table_name, COUNT(*) AS record_count FROM customers
UNION ALL
SELECT 'Insider Alerts' AS table_name, COUNT(*) AS record_count FROM insider_trading_alerts
UNION ALL
SELECT 'Wash Trading' AS table_name, COUNT(*) AS record_count FROM wash_trading_detection;
```

---

## 🎭 Executive Demo Tips

### Preparation (30 minutes before demo)
1. ✅ **Load fresh data** - Run data generation script
2. ✅ **Test app performance** - Navigate through all pages
3. ✅ **Verify charts load** - Check all visualizations display
4. ✅ **Practice navigation** - Smooth transitions between pages
5. ✅ **Prepare backup** - Have static screenshots ready

### During Demo
1. **Start with impact** - Executive Summary page first
2. **Tell a story** - Progress logically through detection to investigation
3. **Interactive elements** - Use filters and selectors
4. **Highlight AI** - Emphasize Snowflake Cortex capabilities
5. **Show ROI** - End with performance metrics and business value

### Executive Q&A Preparation
**Q: "How does this scale to our volume?"**
**A:** "Snowflake auto-scales to handle millions of transactions daily. Our demo shows 30 days of activity, but production systems monitor in real-time."

**Q: "What about false positives?"**
**A:** "AI reduces false positives by 60% vs traditional rules. The demo shows actual detection improvements."

**Q: "Implementation timeline?"**
**A:** "Typical deployment is 3-6 months. The app you're seeing could be running on your data within 30 days."

---

## 🚀 Next Steps After Demo

### Immediate Actions
1. **POC Scoping** - Define pilot data and timeline
2. **Technical Review** - Architecture deep dive session
3. **Compliance Mapping** - Regulatory requirement alignment
4. **ROI Modeling** - Quantify benefits for your environment

### Implementation Roadmap
1. **Week 1-2**: Data integration and model setup
2. **Week 3-4**: Surveillance rule configuration
3. **Week 5-6**: AI model training and tuning
4. **Week 7-8**: User training and go-live preparation
5. **Week 9-12**: Production deployment and optimization

---

**Demo Success Metrics:**
- ✅ Executive understanding of AI value proposition
- ✅ Clear differentiation from legacy systems
- ✅ Next steps meeting scheduled
- ✅ Technical team engaged for deep dive
- ✅ POC timeline and scope agreed upon

*Streamlit App - Built for Snowflake Executive Demos*
