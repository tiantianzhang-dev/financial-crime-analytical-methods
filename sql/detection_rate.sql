/*
 * Detection Rate (True Positive Rate / Sensitivity) Calculation
 * 
 * Purpose: Measures the proportion of actual financial crimes that were detected
 * Formula: True Positives / (True Positives + False Negatives)
 * 
 * Business Context:
 * - True Positive: Suspicious transaction that generated an alert
 * - False Negative: Suspicious transaction that did NOT generate an alert
 * 
 * Target: > 0.85 for effective financial crime detection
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

-- Load data (adjust path as needed)
-- COPY transactions_temp FROM '/path/to/transactions.csv' DELIMITER ',' CSV HEADER;
-- COPY alerts_temp FROM '/path/to/alerts.csv' DELIMITER ',' CSV HEADER;

-- For testing with inline data:
INSERT INTO transactions_temp VALUES
('TXN002', 'ACC002', '2024-11-01 10:30:00', 25000.00, 'Unknown Entity Cyprus', TRUE),
('TXN004', 'ACC003', '2024-11-02 08:45:00', 89000.00, 'Offshore Company Ltd', TRUE),
('TXN006', 'ACC002', '2024-11-02 15:33:00', 18000.00, 'Cash Deposit', TRUE),
('TXN008', 'ACC006', '2024-11-03 10:20:00', 125000.00, 'High Risk Jurisdiction Entity', TRUE),
('TXN010', 'ACC007', '2024-11-04 08:15:00', 67000.00, 'Structuring Pattern Entity', TRUE),
('TXN012', 'ACC009', '2024-11-04 14:55:00', 45000.00, 'Shell Company Malta', TRUE),
('TXN015', 'ACC003', '2024-11-05 11:45:00', 93000.00, 'Sanctioned Entity Front', TRUE),
('TXN017', 'ACC012', '2024-11-06 09:40:00', 52000.00, 'PEP Related Transfer', TRUE),
('TXN019', 'ACC013', '2024-11-06 15:50:00', 34000.00, 'Layering Transaction', TRUE),
('TXN021', 'ACC015', '2024-11-07 10:35:00', 71000.00, 'Trade Based ML Indicator', TRUE),
('TXN024', 'ACC002', '2024-11-08 11:42:00', 28000.00, 'Smurfing Pattern', TRUE),
('TXN026', 'ACC018', '2024-11-09 08:50:00', 156000.00, 'Unusual Source of Funds', TRUE),
('TXN028', 'ACC019', '2024-11-09 15:12:00', 43000.00, 'Round Dollar Amounts Pattern', TRUE),
('TXN030', 'ACC021', '2024-11-10 11:48:00', 88000.00, 'Complex Ownership Structure', TRUE);

INSERT INTO alerts_temp VALUES
('ALT001', 'TXN002', '2024-11-01 10:35:00', 'HIGH_VALUE_TRANSFER', 85),
('ALT002', 'TXN004', '2024-11-02 09:15:00', 'OFFSHORE_JURISDICTION', 92),
('ALT003', 'TXN006', '2024-11-02 15:45:00', 'CASH_INTENSIVE', 78),
('ALT004', 'TXN008', '2024-11-03 10:30:00', 'HIGH_RISK_COUNTRY', 95),
('ALT006', 'TXN010', '2024-11-04 08:45:00', 'STRUCTURING', 88),
('ALT007', 'TXN012', '2024-11-04 15:10:00', 'SHELL_COMPANY', 82),
('ALT008', 'TXN015', '2024-11-05 12:00:00', 'SANCTIONS_SCREENING', 98),
('ALT009', 'TXN017', '2024-11-06 10:05:00', 'PEP_RELATED', 76),
('ALT010', 'TXN019', '2024-11-06 16:15:00', 'LAYERING_INDICATOR', 81),
('ALT011', 'TXN021', '2024-11-07 11:00:00', 'TRADE_BASED_ML', 79),
('ALT012', 'TXN024', '2024-11-08 12:10:00', 'SMURFING', 74),
('ALT013', 'TXN026', '2024-11-09 09:20:00', 'SOURCE_OF_FUNDS', 89),
('ALT015', 'TXN028', '2024-11-09 15:35:00', 'ROUND_AMOUNT', 68),
('ALT016', 'TXN030', '2024-11-10 12:15:00', 'COMPLEX_STRUCTURE', 83);

-- Calculate Detection Rate
WITH detection_metrics AS (
    SELECT 
        -- True Positives: Suspicious transactions with alerts
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = TRUE AND a.alert_id IS NOT NULL 
            THEN t.transaction_id 
        END) AS true_positives,
        
        -- False Negatives: Suspicious transactions without alerts
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = TRUE AND a.alert_id IS NULL 
            THEN t.transaction_id 
        END) AS false_negatives,
        
        -- Total suspicious transactions
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = TRUE 
            THEN t.transaction_id 
        END) AS total_suspicious
    FROM 
        transactions_temp t
    LEFT JOIN 
        alerts_temp a ON t.transaction_id = a.transaction_id
)
SELECT 
    true_positives,
    false_negatives,
    total_suspicious,
    -- Detection Rate calculation with null safety
    CASE 
        WHEN total_suspicious > 0 
        THEN ROUND(true_positives::NUMERIC / total_suspicious::NUMERIC, 4)
        ELSE NULL 
    END AS detection_rate,
    -- Percentage format
    CASE 
        WHEN total_suspicious > 0 
        THEN ROUND((true_positives::NUMERIC / total_suspicious::NUMERIC) * 100, 2) || '%'
        ELSE 'N/A' 
    END AS detection_rate_pct,
    -- Performance assessment
    CASE 
        WHEN total_suspicious > 0 AND (true_positives::NUMERIC / total_suspicious::NUMERIC) >= 0.85 
        THEN 'MEETS TARGET'
        WHEN total_suspicious > 0 AND (true_positives::NUMERIC / total_suspicious::NUMERIC) >= 0.70 
        THEN 'NEEDS IMPROVEMENT'
        WHEN total_suspicious > 0 
        THEN 'CRITICAL - BELOW STANDARD'
        ELSE 'INSUFFICIENT DATA'
    END AS performance_status
FROM 
    detection_metrics;

-- Optional: Breakdown by time period for trend analysis
SELECT 
    DATE_TRUNC('day', t.transaction_date) AS transaction_day,
    COUNT(DISTINCT CASE 
        WHEN t.is_suspicious = TRUE AND a.alert_id IS NOT NULL 
        THEN t.transaction_id 
    END) AS true_positives,
    COUNT(DISTINCT CASE 
        WHEN t.is_suspicious = TRUE AND a.alert_id IS NULL 
        THEN t.transaction_id 
    END) AS false_negatives,
    COUNT(DISTINCT CASE 
        WHEN t.is_suspicious = TRUE 
        THEN t.transaction_id 
    END) AS total_suspicious,
    CASE 
        WHEN COUNT(DISTINCT CASE WHEN t.is_suspicious = TRUE THEN t.transaction_id END) > 0 
        THEN ROUND(
            COUNT(DISTINCT CASE WHEN t.is_suspicious = TRUE AND a.alert_id IS NOT NULL THEN t.transaction_id END)::NUMERIC / 
            COUNT(DISTINCT CASE WHEN t.is_suspicious = TRUE THEN t.transaction_id END)::NUMERIC, 
            4
        )
        ELSE NULL 
    END AS daily_detection_rate
FROM 
    transactions_temp t
LEFT JOIN 
    alerts_temp a ON t.transaction_id = a.transaction_id
WHERE 
    t.is_suspicious = TRUE
GROUP BY 
    DATE_TRUNC('day', t.transaction_date)
ORDER BY 
    transaction_day;
