/*
 * Alert Latency Calculation
 * 
 * Purpose: Measures the time delay between transaction occurrence and alert generation
 * Formula: Alert Timestamp - Transaction Timestamp
 * 
 * Business Context:
 * - Lower latency enables faster intervention and investigation
 * - Critical for preventing fund movement in money laundering scenarios
 * - DNB and WWFT require timely detection and reporting
 * 
 * Target: 
 * - < 1 hour for high-risk transactions (>= EUR 50,000)
 * - < 24 hours for standard transactions
 */

-- Create temporary tables from CSV data for testing
-- In production, replace with actual table names

DROP TABLE IF EXISTS transactions_temp;
DROP TABLE IF EXISTS alerts_temp;

CREATE TEMP TABLE transactions_temp (
    transaction_id VARCHAR(50) PRIMARY KEY,
    account_id VARCHAR(50),
    transaction_date TIMESTAMP,
    amount DECIMAL(15,2),
    counterparty VARCHAR(100),
    is_suspicious BOOLEAN
);

CREATE TEMP TABLE alerts_temp (
    alert_id VARCHAR(50) PRIMARY KEY,
    transaction_id VARCHAR(50),
    alert_date TIMESTAMP,
    alert_type VARCHAR(50),
    risk_score INTEGER
);

-- Load sample data for testing
INSERT INTO transactions_temp VALUES
('TXN002', 'ACC002', '2024-11-01 10:30:00', 25000.00, 'Unknown Entity Cyprus', TRUE),
('TXN004', 'ACC003', '2024-11-02 08:45:00', 89000.00, 'Offshore Company Ltd', TRUE),
('TXN006', 'ACC002', '2024-11-02 15:33:00', 18000.00, 'Cash Deposit', TRUE),
('TXN008', 'ACC006', '2024-11-03 10:20:00', 125000.00, 'High Risk Jurisdiction Entity', TRUE),
('TXN009', 'ACC001', '2024-11-03 13:44:00', 2100.00, 'Coolblue B.V.', FALSE),
('TXN010', 'ACC007', '2024-11-04 08:15:00', 67000.00, 'Structuring Pattern Entity', TRUE),
('TXN012', 'ACC009', '2024-11-04 14:55:00', 45000.00, 'Shell Company Malta', TRUE),
('TXN015', 'ACC003', '2024-11-05 11:45:00', 93000.00, 'Sanctioned Entity Front', TRUE),
('TXN017', 'ACC012', '2024-11-06 09:40:00', 52000.00, 'PEP Related Transfer', TRUE),
('TXN019', 'ACC013', '2024-11-06 15:50:00', 34000.00, 'Layering Transaction', TRUE),
('TXN021', 'ACC015', '2024-11-07 10:35:00', 71000.00, 'Trade Based ML Indicator', TRUE),
('TXN024', 'ACC002', '2024-11-08 11:42:00', 28000.00, 'Smurfing Pattern', TRUE),
('TXN026', 'ACC018', '2024-11-09 08:50:00', 156000.00, 'Unusual Source of Funds', TRUE),
('TXN027', 'ACC001', '2024-11-09 10:25:00', 2300.00, 'Booking.com', FALSE),
('TXN028', 'ACC019', '2024-11-09 15:12:00', 43000.00, 'Round Dollar Amounts Pattern', TRUE),
('TXN030', 'ACC021', '2024-11-10 11:48:00', 88000.00, 'Complex Ownership Structure', TRUE);

INSERT INTO alerts_temp VALUES
('ALT001', 'TXN002', '2024-11-01 10:35:00', 'HIGH_VALUE_TRANSFER', 85),
('ALT002', 'TXN004', '2024-11-02 09:15:00', 'OFFSHORE_JURISDICTION', 92),
('ALT003', 'TXN006', '2024-11-02 15:45:00', 'CASH_INTENSIVE', 78),
('ALT004', 'TXN008', '2024-11-03 10:30:00', 'HIGH_RISK_COUNTRY', 95),
('ALT005', 'TXN009', '2024-11-03 14:00:00', 'UNUSUAL_PATTERN', 45),
('ALT006', 'TXN010', '2024-11-04 08:45:00', 'STRUCTURING', 88),
('ALT007', 'TXN012', '2024-11-04 15:10:00', 'SHELL_COMPANY', 82),
('ALT008', 'TXN015', '2024-11-05 12:00:00', 'SANCTIONS_SCREENING', 98),
('ALT009', 'TXN017', '2024-11-06 10:05:00', 'PEP_RELATED', 76),
('ALT010', 'TXN019', '2024-11-06 16:15:00', 'LAYERING_INDICATOR', 81),
('ALT011', 'TXN021', '2024-11-07 11:00:00', 'TRADE_BASED_ML', 79),
('ALT012', 'TXN024', '2024-11-08 12:10:00', 'SMURFING', 74),
('ALT013', 'TXN026', '2024-11-09 09:20:00', 'SOURCE_OF_FUNDS', 89),
('ALT014', 'TXN027', '2024-11-09 10:40:00', 'VELOCITY_RULE', 42),
('ALT015', 'TXN028', '2024-11-09 15:35:00', 'ROUND_AMOUNT', 68),
('ALT016', 'TXN030', '2024-11-10 12:15:00', 'COMPLEX_STRUCTURE', 83);

-- Calculate Alert Latency Metrics
WITH latency_data AS (
    SELECT 
        a.alert_id,
        a.transaction_id,
        t.transaction_date,
        a.alert_date,
        t.amount,
        a.alert_type,
        a.risk_score,
        -- Calculate latency in seconds
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) AS latency_seconds,
        -- Calculate latency in minutes
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 60 AS latency_minutes,
        -- Calculate latency in hours
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 3600 AS latency_hours,
        -- Categorize transaction value
        CASE 
            WHEN t.amount >= 50000 THEN 'HIGH_VALUE'
            ELSE 'STANDARD'
        END AS transaction_category
    FROM 
        alerts_temp a
    INNER JOIN 
        transactions_temp t ON a.transaction_id = t.transaction_id
)
SELECT 
    -- Overall statistics
    COUNT(*) AS total_alerts,
    ROUND(AVG(latency_minutes), 2) AS avg_latency_minutes,
    ROUND(AVG(latency_hours), 2) AS avg_latency_hours,
    ROUND(MIN(latency_minutes), 2) AS min_latency_minutes,
    ROUND(MAX(latency_minutes), 2) AS max_latency_minutes,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY latency_minutes), 2) AS median_latency_minutes,
    ROUND(PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY latency_minutes), 2) AS p90_latency_minutes,
    ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY latency_minutes), 2) AS p95_latency_minutes,
    
    -- Compliance metrics
    COUNT(CASE WHEN latency_hours < 1 THEN 1 END) AS alerts_under_1_hour,
    COUNT(CASE WHEN latency_hours < 24 THEN 1 END) AS alerts_under_24_hours,
    ROUND(100.0 * COUNT(CASE WHEN latency_hours < 1 THEN 1 END) / COUNT(*), 2) AS pct_under_1_hour,
    ROUND(100.0 * COUNT(CASE WHEN latency_hours < 24 THEN 1 END) / COUNT(*), 2) AS pct_under_24_hours
FROM 
    latency_data;

-- Latency breakdown by transaction category (high-value vs standard)
SELECT 
    transaction_category,
    COUNT(*) AS alert_count,
    ROUND(AVG(latency_minutes), 2) AS avg_latency_minutes,
    ROUND(AVG(latency_hours), 2) AS avg_latency_hours,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY latency_minutes), 2) AS median_latency_minutes,
    ROUND(PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY latency_minutes), 2) AS p90_latency_minutes,
    COUNT(CASE WHEN latency_hours < 1 THEN 1 END) AS alerts_under_1_hour,
    ROUND(100.0 * COUNT(CASE WHEN latency_hours < 1 THEN 1 END) / COUNT(*), 2) AS pct_under_1_hour,
    -- Performance assessment
    CASE 
        WHEN transaction_category = 'HIGH_VALUE' 
            AND AVG(latency_hours) < 1 
        THEN 'MEETS TARGET'
        WHEN transaction_category = 'HIGH_VALUE' 
            AND AVG(latency_hours) < 4 
        THEN 'NEEDS IMPROVEMENT'
        WHEN transaction_category = 'HIGH_VALUE' 
        THEN 'CRITICAL - TOO SLOW'
        WHEN transaction_category = 'STANDARD' 
            AND AVG(latency_hours) < 24 
        THEN 'MEETS TARGET'
        ELSE 'NEEDS IMPROVEMENT'
    END AS performance_status
FROM 
    (SELECT 
        a.alert_id,
        t.transaction_date,
        a.alert_date,
        t.amount,
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 60 AS latency_minutes,
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 3600 AS latency_hours,
        CASE 
            WHEN t.amount >= 50000 THEN 'HIGH_VALUE'
            ELSE 'STANDARD'
        END AS transaction_category
    FROM 
        alerts_temp a
    INNER JOIN 
        transactions_temp t ON a.transaction_id = t.transaction_id
    ) AS latency_data
GROUP BY 
    transaction_category
ORDER BY 
    transaction_category;

-- Latency breakdown by alert type
SELECT 
    alert_type,
    COUNT(*) AS alert_count,
    ROUND(AVG(latency_minutes), 2) AS avg_latency_minutes,
    ROUND(AVG(latency_hours), 2) AS avg_latency_hours,
    ROUND(MIN(latency_minutes), 2) AS min_latency_minutes,
    ROUND(MAX(latency_minutes), 2) AS max_latency_minutes,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY latency_minutes), 2) AS median_latency_minutes
FROM 
    (SELECT 
        a.alert_type,
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 60 AS latency_minutes,
        EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 3600 AS latency_hours
    FROM 
        alerts_temp a
    INNER JOIN 
        transactions_temp t ON a.transaction_id = t.transaction_id
    ) AS latency_by_type
GROUP BY 
    alert_type
ORDER BY 
    avg_latency_hours DESC;

-- Individual alert details for investigation
SELECT 
    a.alert_id,
    a.transaction_id,
    t.transaction_date,
    a.alert_date,
    ROUND(EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 60, 2) AS latency_minutes,
    ROUND(EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 3600, 2) AS latency_hours,
    t.amount,
    a.alert_type,
    a.risk_score,
    CASE 
        WHEN t.amount >= 50000 AND EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 3600 < 1 
        THEN 'COMPLIANT'
        WHEN t.amount >= 50000 
        THEN 'NON-COMPLIANT (HIGH VALUE)'
        WHEN EXTRACT(EPOCH FROM (a.alert_date - t.transaction_date)) / 3600 < 24 
        THEN 'COMPLIANT'
        ELSE 'NON-COMPLIANT (STANDARD)'
    END AS compliance_status
FROM 
    alerts_temp a
INNER JOIN 
    transactions_temp t ON a.transaction_id = t.transaction_id
ORDER BY 
    latency_hours DESC;
