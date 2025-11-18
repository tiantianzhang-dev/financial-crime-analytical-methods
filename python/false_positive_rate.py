"""
False Positive Rate Calculation

Purpose: Measures the proportion of clean transactions incorrectly flagged as suspicious
Formula: False Positives / (False Positives + True Negatives)

Business Context:
- False Positive: Clean transaction that generated an alert (investigated as non-suspicious)
- True Negative: Clean transaction that did NOT generate an alert

Target: < 0.05 (5%) to maintain operational efficiency and analyst workload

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
    Load transaction, alert, and investigation data from CSV files.
    
    Args:
        data_dir (str): Path to data directory
        
    Returns:
        tuple: (transactions_df, alerts_df, investigations_df)
    """
    # Construct file paths
    script_dir = os.path.dirname(os.path.abspath(__file__))
    transactions_path = os.path.join(script_dir, data_dir, 'transactions.csv')
    alerts_path = os.path.join(script_dir, data_dir, 'alerts.csv')
    investigations_path = os.path.join(script_dir, data_dir, 'investigations.csv')
    
    # Load data
    transactions_df = pd.read_csv(transactions_path)
    alerts_df = pd.read_csv(alerts_path)
    investigations_df = pd.read_csv(investigations_path)
    
    # Convert date columns to datetime
    transactions_df['transaction_date'] = pd.to_datetime(transactions_df['transaction_date'])
    alerts_df['alert_date'] = pd.to_datetime(alerts_df['alert_date'])
    investigations_df['closed_date'] = pd.to_datetime(investigations_df['closed_date'])
    
    # Convert boolean column
    transactions_df['is_suspicious'] = transactions_df['is_suspicious'].astype(bool)
    
    return transactions_df, alerts_df, investigations_df

def calculate_false_positive_rate(transactions_df, alerts_df, investigations_df):
    """
    Calculate false positive rate metrics.
    
    Args:
        transactions_df (pd.DataFrame): Transaction data
        alerts_df (pd.DataFrame): Alert data
        investigations_df (pd.DataFrame): Investigation outcomes
        
    Returns:
        dict: False positive rate metrics
    """
    # Merge alerts with investigations to get outcomes
    alerts_with_outcomes = alerts_df.merge(
        investigations_df[['alert_id', 'outcome']], 
        on='alert_id', 
        how='left'
    )
    
    # Merge transactions with alerts and outcomes
    merged_df = transactions_df.merge(
        alerts_with_outcomes[['transaction_id', 'alert_id', 'outcome']], 
        on='transaction_id', 
        how='left'
    )
    
    # Filter to clean (non-suspicious) transactions only
    clean_txns = merged_df[merged_df['is_suspicious'] == False].copy()
    
    # Calculate metrics
    # False Positives: Clean transactions with alerts that were investigated as false positives
    false_positives = clean_txns[
        (clean_txns['alert_id'].notna()) & 
        (clean_txns['outcome'] == 'FALSE_POSITIVE')
    ]['transaction_id'].nunique()
    
    # True Negatives: Clean transactions without any alerts
    true_negatives = clean_txns[clean_txns['alert_id'].isna()]['transaction_id'].nunique()
    
    # Total clean transactions
    total_clean = clean_txns['transaction_id'].nunique()
    
    # Total alerts on clean transactions
    total_clean_alerts = clean_txns[clean_txns['alert_id'].notna()]['alert_id'].nunique()
    
    # Calculate false positive rate
    if (false_positives + true_negatives) > 0:
        fpr = false_positives / (false_positives + true_negatives)
    else:
        fpr = None
    
    # Determine performance status
    if fpr is None:
        performance_status = 'INSUFFICIENT DATA'
    elif fpr <= 0.05:
        performance_status = 'MEETS TARGET'
    elif fpr <= 0.10:
        performance_status = 'NEEDS IMPROVEMENT'
    else:
        performance_status = 'CRITICAL - TOO HIGH'
    
    return {
        'false_positives': false_positives,
        'true_negatives': true_negatives,
        'total_clean': total_clean,
        'total_clean_alerts': total_clean_alerts,
        'false_positive_rate': fpr,
        'false_positive_rate_pct': f"{fpr * 100:.2f}%" if fpr is not None else 'N/A',
        'performance_status': performance_status
    }

def calculate_fpr_by_alert_type(transactions_df, alerts_df, investigations_df):
    """
    Calculate false positive rate by alert type to identify problematic rules.
    
    Args:
        transactions_df (pd.DataFrame): Transaction data
        alerts_df (pd.DataFrame): Alert data
        investigations_df (pd.DataFrame): Investigation outcomes
        
    Returns:
        pd.DataFrame: False positive rate by alert type
    """
    # Merge all data
    merged_df = alerts_df.merge(
        transactions_df[['transaction_id', 'is_suspicious']], 
        on='transaction_id', 
        how='inner'
    ).merge(
        investigations_df[['alert_id', 'outcome']], 
        on='alert_id', 
        how='left'
    )
    
    # Group by alert type
    results = []
    for alert_type, group in merged_df.groupby('alert_type'):
        false_positives = group[
            (group['is_suspicious'] == False) & 
            (group['outcome'] == 'FALSE_POSITIVE')
        ]['transaction_id'].nunique()
        
        total_alerts = group['alert_id'].nunique()
        
        fpr_by_type = false_positives / total_alerts if total_alerts > 0 else None
        
        results.append({
            'alert_type': alert_type,
            'false_positives': false_positives,
            'total_alerts': total_alerts,
            'false_positive_rate': fpr_by_type
        })
    
    results_df = pd.DataFrame(results)
    results_df = results_df.sort_values('false_positive_rate', ascending=False, na_position='last')
    
    return results_df

def main():
    """
    Main execution function.
    """
    print("=" * 70)
    print("Financial Crime False Positive Rate Analysis")
    print("=" * 70)
    print()
    
    # Load data
    print("Loading data...")
    transactions_df, alerts_df, investigations_df = load_data()
    print(f"Loaded {len(transactions_df)} transactions, {len(alerts_df)} alerts, "
          f"and {len(investigations_df)} investigations")
    print()
    
    # Calculate overall false positive rate
    print("Calculating overall false positive rate...")
    metrics = calculate_false_positive_rate(transactions_df, alerts_df, investigations_df)
    
    print("-" * 70)
    print("OVERALL FALSE POSITIVE RATE METRICS")
    print("-" * 70)
    print(f"False Positives:      {metrics['false_positives']:>8}")
    print(f"True Negatives:       {metrics['true_negatives']:>8}")
    print(f"Total Clean:          {metrics['total_clean']:>8}")
    print(f"Total Clean Alerts:   {metrics['total_clean_alerts']:>8}")
    print(f"False Positive Rate:  {metrics['false_positive_rate']:>8.4f}" if metrics['false_positive_rate'] is not None else f"False Positive Rate:  {'N/A':>8}")
    print(f"FPR Percentage:       {metrics['false_positive_rate_pct']:>8}")
    print(f"Performance Status:   {metrics['performance_status']}")
    print("-" * 70)
    print()
    
    # Calculate false positive rate by alert type
    print("Calculating false positive rate by alert type...")
    fpr_by_type = calculate_fpr_by_alert_type(transactions_df, alerts_df, investigations_df)
    
    if not fpr_by_type.empty:
        print("-" * 70)
        print("FALSE POSITIVE RATE BY ALERT TYPE")
        print("-" * 70)
        print(fpr_by_type.to_string(index=False))
        print("-" * 70)
        print()
        
        # Identify high-risk alert types
        high_fpr_types = fpr_by_type[
            fpr_by_type['false_positive_rate'].notna() & 
            (fpr_by_type['false_positive_rate'] > 0.10)
        ]
        
        if not high_fpr_types.empty:
            print("ALERT TYPES REQUIRING TUNING (FPR > 10%):")
            print("-" * 70)
            for _, row in high_fpr_types.iterrows():
                print(f"- {row['alert_type']}: {row['false_positive_rate']:.2%}")
            print("-" * 70)
    else:
        print("No alert type data available for analysis.")
    
    print()
    print("Analysis complete.")

if __name__ == "__main__":
    main()
