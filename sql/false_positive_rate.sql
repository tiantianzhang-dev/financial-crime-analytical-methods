/*
 * False Positive Rate Calculation
 * 
 * Purpose: Measures the proportion of clean transactions incorrectly flagged as suspicious
 * Formula: False Positives / (False Positives + True Negatives)
 * 
 * Business Context:
 * - False Positive: Clean transaction that generated an alert (investigated as non-suspicious)
 * - True Negative: Clean transaction that did NOT generate an alert
 * 
 * Target: < 0.05 (5%) to maintain operational efficiency and analyst workload
 */

-- Create temporary tables from CSV data for testing
-- In production, replace with actual table names

DROP TABLE IF EXISTS transactions_temp;
DROP TABLE IF EXISTS alerts_temp;
DROP TABLE IF EXISTS investigations_temp;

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

CREATE TEMP TABLE investigations_temp (
    investigation_id VARCHAR(50) PRIMARY KEY,
    alert_id VARCHAR(50),
    outcome VARCHAR(20),
    closed_date TIMESTAMP
);

-- Load sample data for testing
INSERT INTO transactions_temp VALUES
('TXN001', 'ACC001', '2024-11-01 09:15:00', 1500.00, 'Shell Nederland B.V.', FALSE),
('TXN002', 'ACC002', '2024-11-01 10:30:00', 25000.00, 'Unknown Entity Cyprus', TRUE),
('TXN003', 'ACC001', '2024-11-01 14:22:00', 450.00, 'Albert Heijn', FALSE),
('TXN004', 'ACC003', '2024-11-02 08:45:00', 89000.00, 'Offshore Company Ltd', TRUE),
('TXN005', 'ACC004', '2024-11-02 11:10:00', 3200.00, 'ING Bank N.V.', FALSE),
('TXN006', 'ACC002', '2024-11-02 15:33:00', 18000.00, 'Cash Deposit', TRUE),
('TXN007', 'ACC005', '2024-11-03 09:05:00', 750.00, 'Ziggo B.V.', FALSE),
('TXN008', 'ACC006', '2024-11-03 10:20:00', 125000.00, 'High Risk Jurisdiction Entity', TRUE),
('TXN009', 'ACC001', '2024-11-03 13:44:00', 2100.00, 'Coolblue B.V.', FALSE),
('TXN010', 'ACC007', '2024-11-04 08:15:00', 67000.00, 'Structuring Pattern Entity', TRUE),
('TXN011', 'ACC008', '2024-11-04 09:30:00', 890.00, 'KPN B.V.', FALSE),
('TXN012', 'ACC009', '2024-11-04 14:55:00', 45000.00, 'Shell Company Malta', TRUE),
('TXN013', 'ACC001', '2024-11-04 16:20:00', 320.00, 'Bol.com', FALSE),
('TXN014', 'ACC010', '2024-11-05 10:12:00', 8900.00, 'Rabobank', FALSE),
('TXN015', 'ACC003', '2024-11-05 11:45:00', 93000.00, 'Sanctioned Entity Front', TRUE),
('TXN016', 'ACC011', '2024-11-05 13:28:00', 1200.00, 'GAMMA Nederland B.V.', FALSE),
('TXN017', 'ACC012', '2024-11-06 09:40:00', 52000.00, 'PEP Related Transfer', TRUE),
('TXN018', 'ACC001', '2024-11-06 12:15:00', 680.00, 'Media Markt', FALSE),
('TXN019', 'ACC013', '2024-11-06 15:50:00', 34000.00, 'Layering Transaction', TRUE),
('TXN020', 'ACC014', '2024-11-07 08:22:00', 1450.00, 'ABN AMRO Bank N.V.', FALSE),
('TXN021', 'ACC015', '2024-11-07 10:35:00', 71000.00, 'Trade Based ML Indicator', TRUE),
('TXN022', 'ACC001', '2024-11-07 14:08:00', 520.00, 'Jumbo Supermarkten', FALSE),
('TXN023', 'ACC016', '2024-11-08 09:18:00', 4800.00, 'NS (Dutch Railways)', FALSE),
('TXN024', 'ACC002', '2024-11-08 11:42:00', 28000.00, 'Smurfing Pattern', TRUE),
('TXN025', 'ACC017', '2024-11-08 13:55:00', 990.00, 'Vodafone Ziggo', FALSE),
('TXN026', 'ACC018', '2024-11-09 08:50:00', 156000.00, 'Unusual Source of Funds', TRUE),
('TXN027', 'ACC001', '2024-11-09 10:25:00', 2300.00, 'Booking.com', FALSE),
('TXN028', 'ACC019', '2024-11-09 15:12:00', 43000.00, 'Round Dollar Amounts Pattern', TRUE),
('TXN029', 'ACC020', '2024-11-10 09:33:00', 1100.00, 'Eneco Energie', FALSE),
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

INSERT INTO investigations_temp VALUES
('INV001', 'ALT001', 'TRUE_POSITIVE', '2024-11-03 16:30:00'),
('INV002', 'ALT002', 'TRUE_POSITIVE', '2024-11-04 14:20:00'),
('INV003', 'ALT003', 'TRUE_POSITIVE', '2024-11-05 11:45:00'),
('INV004', 'ALT004', 'TRUE_POSITIVE', '2024-11-06 10:15:00'),
('INV005', 'ALT005', 'FALSE_POSITIVE', '2024-11-05 09:30:00'),
('INV006', 'ALT006', 'TRUE_POSITIVE', '2024-11-07 13:50:00'),
('INV007', 'ALT007', 'TRUE_POSITIVE', '2024-11-08 15:20:00'),
('INV008', 'ALT008', 'TRUE_POSITIVE', '2024-11-09 10:40:00'),
('INV009', 'ALT009', 'TRUE_POSITIVE', '2024-11-10 12:25:00'),
('INV010', 'ALT010', 'TRUE_POSITIVE', '2024-11-11 09:15:00'),
('INV011', 'ALT011', 'TRUE_POSITIVE', '2024-11-12 14:30:00'),
('INV012', 'ALT012', 'TRUE_POSITIVE', '2024-11-13 11:50:00'),
('INV013', 'ALT013', 'TRUE_POSITIVE', '2024-11-14 10:20:00'),
('INV014', 'ALT014', 'FALSE_POSITIVE', '2024-11-11 08:45:00'),
('INV015', 'ALT015', 'TRUE_POSITIVE', '2024-11-15 13:40:00'),
('INV016', 'ALT016', 'TRUE_POSITIVE', '2024-11-16 15:10:00');

-- Calculate False Positive Rate
WITH fpr_metrics AS (
    SELECT 
        -- False Positives: Clean transactions with alerts that were investigated as false
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = FALSE 
                AND a.alert_id IS NOT NULL 
                AND i.outcome = 'FALSE_POSITIVE'
            THEN t.transaction_id 
        END) AS false_positives,
        
        -- True Negatives: Clean transactions without any alerts
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = FALSE AND a.alert_id IS NULL 
            THEN t.transaction_id 
        END) AS true_negatives,
        
        -- Total clean transactions
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = FALSE 
            THEN t.transaction_id 
        END) AS total_clean,
        
        -- Total alerts on clean transactions
        COUNT(DISTINCT CASE 
            WHEN t.is_suspicious = FALSE AND a.alert_id IS NOT NULL 
            THEN a.alert_id 
        END) AS total_clean_alerts
    FROM 
        transactions_temp t
    LEFT JOIN 
        alerts_temp a ON t.transaction_id = a.transaction_id
    LEFT JOIN 
        investigations_temp i ON a.alert_id = i.alert_id
)
SELECT 
    false_positives,
    true_negatives,
    total_clean,
    total_clean_alerts,
    -- False Positive Rate calculation with null safety
    CASE 
        WHEN (false_positives + true_negatives) > 0 
        THEN ROUND(false_positives::NUMERIC / (false_positives + true_negatives)::NUMERIC, 4)
        ELSE NULL 
    END AS false_positive_rate,
    -- Percentage format
    CASE 
        WHEN (false_positives + true_negatives) > 0 
        THEN ROUND((false_positives::NUMERIC / (false_positives + true_negatives)::NUMERIC) * 100, 2) || '%'
        ELSE 'N/A' 
    END AS false_positive_rate_pct,
    -- Performance assessment (target < 5%)
    CASE 
        WHEN (false_positives + true_negatives) > 0 
            AND (false_positives::NUMERIC / (false_positives + true_negatives)::NUMERIC) <= 0.05 
        THEN 'MEETS TARGET'
        WHEN (false_positives + true_negatives) > 0 
            AND (false_positives::NUMERIC / (false_positives + true_negatives)::NUMERIC) <= 0.10 
        THEN 'NEEDS IMPROVEMENT'
        WHEN (false_positives + true_negatives) > 0 
        THEN 'CRITICAL - TOO HIGH'
        ELSE 'INSUFFICIENT DATA'
    END AS performance_status
FROM 
    fpr_metrics;

-- Optional: Breakdown by alert type to identify problematic rules
SELECT 
    a.alert_type,
    COUNT(DISTINCT CASE 
        WHEN t.is_suspicious = FALSE AND i.outcome = 'FALSE_POSITIVE' 
        THEN t.transaction_id 
    END) AS false_positives,
    COUNT(DISTINCT a.alert_id) AS total_alerts,
    CASE 
        WHEN COUNT(DISTINCT a.alert_id) > 0 
        THEN ROUND(
            COUNT(DISTINCT CASE WHEN t.is_suspicious = FALSE AND i.outcome = 'FALSE_POSITIVE' THEN t.transaction_id END)::NUMERIC / 
            COUNT(DISTINCT a.alert_id)::NUMERIC, 
            4
        )
        ELSE NULL 
    END AS false_positive_rate_by_type
FROM 
    alerts_temp a
INNER JOIN 
    transactions_temp t ON a.transaction_id = t.transaction_id
LEFT JOIN 
    investigations_temp i ON a.alert_id = i.alert_id
GROUP BY 
    a.alert_type
ORDER BY 
    false_positive_rate_by_type DESC NULLS LAST;
