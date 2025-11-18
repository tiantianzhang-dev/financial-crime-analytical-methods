"""
Detection Rate (True Positive Rate / Sensitivity) Calculation

Purpose: Measures the proportion of actual financial crimes that were detected
Formula: True Positives / (True Positives + False Negatives)

Business Context:
- True Positive: Suspicious transaction that generated an alert
- False Negative: Suspicious transaction that did NOT generate an alert

Target: > 0.85 for effective financial crime detection

Requirements:
- pandas
- numpy
"""

import pandas as pd
import numpy as np
from datetime import datetime
import os

def load_data(data_dir='../data'):
    """
    Load transaction and alert data from CSV files.
    
    Args:
        data_dir (str): Path to data directory
        
    Returns:
        tuple: (transactions_df, alerts_df)
    """
    # Construct file paths
    script_dir = os.path.dirname(os.path.abspath(__file__))
    transactions_path = os.path.join(script_dir, data_dir, 'transactions.csv')
    alerts_path = os.path.join(script_dir, data_dir, 'alerts.csv')
    
    # Load data
    transactions_df = pd.read_csv(transactions_path)
    alerts_df = pd.read_csv(alerts_path)
    
    # Convert date columns to datetime
    transactions_df['transaction_date'] = pd.to_datetime(transactions_df['transaction_date'])
    alerts_df['alert_date'] = pd.to_datetime(alerts_df['alert_date'])
    
    # Convert boolean column
    transactions_df['is_suspicious'] = transactions_df['is_suspicious'].astype(bool)
    
    return transactions_df, alerts_df

def calculate_detection_rate(transactions_df, alerts_df):
    """
    Calculate detection rate metrics.
    
    Args:
        transactions_df (pd.DataFrame): Transaction data
        alerts_df (pd.DataFrame): Alert data
        
    Returns:
        dict: Detection rate metrics
    """
    # Merge transactions with alerts to identify which suspicious transactions have alerts
    merged_df = transactions_df.merge(
        alerts_df[['transaction_id', 'alert_id']], 
        on='transaction_id', 
        how='left'
    )
    
    # Filter to suspicious transactions only
    suspicious_txns = merged_df[merged_df['is_suspicious'] == True].copy()
    
    # Calculate metrics
    true_positives = suspicious_txns[suspicious_txns['alert_id'].notna()]['transaction_id'].nunique()
    false_negatives = suspicious_txns[suspicious_txns['alert_id'].isna()]['transaction_id'].nunique()
    total_suspicious = suspicious_txns['transaction_id'].nunique()
    
    # Calculate detection rate
    if total_suspicious > 0:
        detection_rate = true_positives / total_suspicious
    else:
        detection_rate = None
    
    # Determine performance status
    if detection_rate is None:
        performance_status = 'INSUFFICIENT DATA'
    elif detection_rate >= 0.85:
        performance_status = 'MEETS TARGET'
    elif detection_rate >= 0.70:
        performance_status = 'NEEDS IMPROVEMENT'
    else:
        performance_status = 'CRITICAL - BELOW STANDARD'
    
    return {
        'true_positives': true_positives,
        'false_negatives': false_negatives,
        'total_suspicious': total_suspicious,
        'detection_rate': detection_rate,
        'detection_rate_pct': f"{detection_rate * 100:.2f}%" if detection_rate is not None else 'N/A',
        'performance_status': performance_status
    }

def calculate_detection_rate_by_period(transactions_df, alerts_df, period='D'):
    """
    Calculate detection rate by time period for trend analysis.
    
    Args:
        transactions_df (pd.DataFrame): Transaction data
        alerts_df (pd.DataFrame): Alert data
        period (str): Pandas date frequency ('D' for day, 'W' for week, 'M' for month)
        
    Returns:
        pd.DataFrame: Detection rate metrics by period
    """
    # Merge transactions with alerts
    merged_df = transactions_df.merge(
        alerts_df[['transaction_id', 'alert_id']], 
        on='transaction_id', 
        how='left'
    )
    
    # Filter to suspicious transactions
    suspicious_txns = merged_df[merged_df['is_suspicious'] == True].copy()
    
    # Set transaction_date as index for resampling
    suspicious_txns.set_index('transaction_date', inplace=True)
    
    # Group by period
    period_groups = suspicious_txns.groupby(pd.Grouper(freq=period))
    
    results = []
    for period_date, group in period_groups:
        if len(group) > 0:
            true_positives = group[group['alert_id'].notna()]['transaction_id'].nunique()
            false_negatives = group[group['alert_id'].isna()]['transaction_id'].nunique()
            total_suspicious = group['transaction_id'].nunique()
            
            detection_rate = true_positives / total_suspicious if total_suspicious > 0 else None
            
            results.append({
                'period': period_date.strftime('%Y-%m-%d'),
                'true_positives': true_positives,
                'false_negatives': false_negatives,
                'total_suspicious': total_suspicious,
                'detection_rate': detection_rate
            })
    
    return pd.DataFrame(results)

def main():
    """
    Main execution function.
    """
    print("=" * 70)
    print("Financial Crime Detection Rate Analysis")
    print("=" * 70)
    print()
    
    # Load data
    print("Loading data...")
    transactions_df, alerts_df = load_data()
    print(f"Loaded {len(transactions_df)} transactions and {len(alerts_df)} alerts")
    print()
    
    # Calculate overall detection rate
    print("Calculating overall detection rate...")
    metrics = calculate_detection_rate(transactions_df, alerts_df)
    
    print("-" * 70)
    print("OVERALL DETECTION RATE METRICS")
    print("-" * 70)
    print(f"True Positives:       {metrics['true_positives']:>8}")
    print(f"False Negatives:      {metrics['false_negatives']:>8}")
    print(f"Total Suspicious:     {metrics['total_suspicious']:>8}")
    print(f"Detection Rate:       {metrics['detection_rate']:>8.4f}" if metrics['detection_rate'] is not None else f"Detection Rate:       {'N/A':>8}")
    print(f"Detection Rate %:     {metrics['detection_rate_pct']:>8}")
    print(f"Performance Status:   {metrics['performance_status']}")
    print("-" * 70)
    print()
    
    # Calculate detection rate by day
    print("Calculating detection rate by day...")
    daily_metrics = calculate_detection_rate_by_period(transactions_df, alerts_df, period='D')
    
    if not daily_metrics.empty:
        print("-" * 70)
        print("DAILY DETECTION RATE BREAKDOWN")
        print("-" * 70)
        print(daily_metrics.to_string(index=False))
        print("-" * 70)
        print()
        
        # Summary statistics
        print("SUMMARY STATISTICS")
        print("-" * 70)
        print(f"Average Daily Detection Rate: {daily_metrics['detection_rate'].mean():.4f}")
        print(f"Median Daily Detection Rate:  {daily_metrics['detection_rate'].median():.4f}")
        print(f"Min Daily Detection Rate:     {daily_metrics['detection_rate'].min():.4f}")
        print(f"Max Daily Detection Rate:     {daily_metrics['detection_rate'].max():.4f}")
        print("-" * 70)
    else:
        print("No daily data available for analysis.")
    
    print()
    print("Analysis complete.")

if __name__ == "__main__":
    main()
