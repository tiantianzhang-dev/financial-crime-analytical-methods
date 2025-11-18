# Metrics Definitions

## Data Schema

### Transactions Table
| Column | Type | Description |
|--------|------|-------------|
| transaction_id | VARCHAR(50) | Unique transaction identifier |
| account_id | VARCHAR(50) | Account identifier |
| transaction_date | TIMESTAMP | Transaction timestamp |
| amount | DECIMAL(15,2) | Transaction amount in EUR |
| counterparty | VARCHAR(100) | Counterparty name |
| is_suspicious | BOOLEAN | Ground truth: actual financial crime (for analysis only) |

### Alerts Table
| Column | Type | Description |
|--------|------|-------------|
| alert_id | VARCHAR(50) | Unique alert identifier |
| transaction_id | VARCHAR(50) | Related transaction ID |
| alert_date | TIMESTAMP | Alert generation timestamp |
| alert_type | VARCHAR(50) | Type of alert rule triggered |
| risk_score | INTEGER | Risk score (0-100) |

### Investigations Table
| Column | Type | Description |
|--------|------|-------------|
| investigation_id | VARCHAR(50) | Unique investigation identifier |
| alert_id | VARCHAR(50) | Related alert ID |
| outcome | VARCHAR(20) | Investigation result: 'TRUE_POSITIVE', 'FALSE_POSITIVE' |
| closed_date | TIMESTAMP | Investigation completion date |

## Metric Calculations

### Detection Rate (Sensitivity)
- **Definition**: Proportion of actual financial crimes detected by the alert system
- **Formula**: TP / (TP + FN)
- **Interpretation**: Higher is better (0-1 scale)
- **Target**: >0.85 for high-risk scenarios

Where:
- TP (True Positives): Suspicious transactions that generated alerts
- FN (False Negatives): Suspicious transactions that did NOT generate alerts

### False Positive Rate
- **Definition**: Proportion of clean transactions incorrectly flagged as suspicious
- **Formula**: FP / (FP + TN)
- **Interpretation**: Lower is better (0-1 scale)
- **Target**: <0.05 to maintain operational efficiency

Where:
- FP (False Positives): Clean transactions that generated alerts
- TN (True Negatives): Clean transactions that did NOT generate alerts

### Alert Latency
- **Definition**: Time between transaction occurrence and alert generation
- **Formula**: alert_date - transaction_date
- **Interpretation**: Lower is better (minutes/hours)
- **Target**: <24 hours for most scenarios, <1 hour for high-risk

## Business Logic

### Ground Truth Assignment
In production environments, `is_suspicious` field is populated through:
1. Confirmed SAR (Suspicious Activity Report) filings
2. Law enforcement confirmations
3. Internal investigation outcomes
4. Regulatory feedback

### Alert Quality
High-quality detection systems balance:
- High detection rate (catching real crimes)
- Low false positive rate (minimizing analyst workload)
- Low latency (enabling timely intervention)

### Dutch Regulatory Context
- DNB expects institutions to demonstrate effective detection systems
- WWFT requires transaction monitoring and timely reporting
- High false positive rates lead to regulatory scrutiny
- Detection rate must be evidenced through testing and validation
