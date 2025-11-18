# Financial Crime Analytical Methods

A collection of analytical scripts for measuring and optimizing financial crime detection performance at financial institutions.

## Purpose

This repository provides tools to measure three critical metrics for financial crime detection systems:
- Detection Rate (True Positive Rate)
- False Positive Rate
- Alert Latency

## Structure

```
financial-crime-analytical-methods/
├── sql/                    # SQL implementations
│   ├── detection_rate.sql
│   ├── false_positive_rate.sql
│   └── alert_latency.sql
├── python/                 # Python implementations
│   ├── detection_rate.py
│   ├── false_positive_rate.py
│   └── alert_latency.py
├── data/                   # Sample datasets
│   ├── transactions.csv
│   ├── alerts.csv
│   └── investigations.csv
├── docs/                   # Documentation
│   └── metrics_definitions.md
└── README.md
```

## Metrics Overview

### Detection Rate
Measures the proportion of actual financial crimes that were successfully detected by the alert system.

Formula: True Positives / (True Positives + False Negatives)

### False Positive Rate
Measures the proportion of alerts that were raised but did not correspond to actual financial crimes.

Formula: False Positives / (False Positives + True Negatives)

### Alert Latency
Measures the time delay between when a suspicious transaction occurs and when an alert is generated.

Formula: Alert Timestamp - Transaction Timestamp

## Requirements

### SQL
- PostgreSQL 12+ or compatible database
- Access to transaction and alert tables

### Python
- Python 3.8+
- pandas
- numpy
- psycopg2 (for database connectivity)

Install Python dependencies:
```bash
pip install pandas numpy psycopg2-binary
```

## Usage

### SQL Scripts
Execute SQL scripts directly in your database environment:
```sql
\i sql/detection_rate.sql
```

### Python Scripts
Run Python scripts with sample data:
```bash
python python/detection_rate.py
```

## Data Schema

See `docs/metrics_definitions.md` for detailed data schema and business logic.

## Compliance

Scripts are designed for financial institutions operating under:
- EU AML Directives (5AMLD, 6AMLD)
- WWFT (Dutch Anti-Money Laundering and Anti-Terrorist Financing Act)
- DNB (De Nederlandsche Bank) guidelines

## License

MIT License - See LICENSE file for details
