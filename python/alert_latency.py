"""
Alert Latency Calculation

Purpose: Measures the time delay between transaction occurrence and alert generation
Formula: Alert Timestamp - Transaction Timestamp

Business Context:
- Lower latency enables faster intervention and investigation
- Critical for preventing fund movement in money laundering scenarios
- DNB and WWFT require timely detection and reporting

Target:
- < 1 hour for high-risk transactions (>= EUR 50,000)
- < 24 hours for standard transactions

Requirements:
- pandas
- numpy
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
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

def calculate_latency_metrics(transactions_df, alerts_df):
    """
    Calculate alert latency metrics.
    
    Args:
        transactions_df (pd.DataFrame): Transaction data
        alerts_df (pd.DataFrame): Alert data
        
    Returns:
        pd.DataFrame: Enriched alert data with latency calculations
    """
    # Merge alerts with transactions
    latency_df = alerts_df.merge(
        transactions_df[['transaction_id', 'transaction_date', 'amount']], 
        on='transaction_id', 
        how='inner'
    )
    
    # Calculate latency in different units
    latency_df['latency_timedelta'] = latency_df['alert_date'] - latency_df['transaction_date']
    latency_df['latency_seconds'] = latency_df['latency_timedelta'].dt.total_seconds()
    latency_df['latency_minutes'] = latency_df['latency_seconds'] / 60
    latency_df['latency_hours'] = latency_df['latency_seconds'] / 3600
    
    # Categorize transactions by value
    latency_df['transaction_category'] = np.where(
        latency_df['amount'] >= 50000, 
        'HIGH_VALUE', 
        'STANDARD'
    )
    
    # Determine compliance status
    def determine_compliance(row):
        if row['transaction_category'] == 'HIGH_VALUE':
            return 'COMPLIANT' if row['latency_hours'] < 1 else 'NON-COMPLIANT (HIGH VALUE)'
        else:
            return 'COMPLIANT' if row['latency_hours'] < 24 else 'NON-COMPLIANT (STANDARD)'
    
    latency_df['compliance_status'] = latency_df.apply(determine_compliance, axis=1)
    
    return latency_df

def calculate_overall_statistics(latency_df):
    """
    Calculate overall latency statistics.
    
    Args:
        latency_df (pd.DataFrame): Latency data
        
    Returns:
        dict: Overall statistics
    """
    total_alerts = len(latency_df)
    
    stats = {
        'total_alerts': total_alerts,
        'avg_latency_minutes': latency_df['latency_minutes'].mean(),
        'avg_latency_hours': latency_df['latency_hours'].mean(),
        'min_latency_minutes': latency_df['latency_minutes'].min(),
        'max_latency_minutes': latency_df['latency_minutes'].max(),
        'median_latency_minutes': latency_df['latency_minutes'].median(),
        'p90_latency_minutes': latency_df['latency_minutes'].quantile(0.90),
        'p95_latency_minutes': latency_df['latency_minutes'].quantile(0.95),
        'alerts_under_1_hour': (latency_df['latency_hours'] < 1).sum(),
        'alerts_under_24_hours': (latency_df['latency_hours'] < 24).sum(),
        'pct_under_1_hour': (latency_df['latency_hours'] < 1).sum() / total_alerts * 100,
        'pct_under_24_hours': (latency_df['latency_hours'] < 24).sum() / total_alerts * 100
    }
    
    return stats

def calculate_category_statistics(latency_df):
    """
    Calculate latency statistics by transaction category.
    
    Args:
        latency_df (pd.DataFrame): Latency data
        
    Returns:
        pd.DataFrame: Statistics by category
    """
    category_stats = latency_df.groupby('transaction_category').agg({
        'alert_id': 'count',
        'latency_minutes': ['mean', 'median'],
        'latency_hours': ['mean', lambda x: (x < 1).sum()]
    }).round(2)
    
    category_stats.columns = ['alert_count', 'avg_latency_minutes', 'median_latency_minutes', 
                              'avg_latency_hours', 'alerts_under_1_hour']
    
    category_stats = category_stats.reset_index()
    
    # Calculate percentage under 1 hour
    category_stats['pct_under_1_hour'] = (
        category_stats['alerts_under_1_hour'] / category_stats['alert_count'] * 100
    ).round(2)
    
    # Determine performance status
    def assess_performance(row):
        if row['transaction_category'] == 'HIGH_VALUE':
            if row['avg_latency_hours'] < 1:
                return 'MEETS TARGET'
            elif row['avg_latency_hours'] < 4:
                return 'NEEDS IMPROVEMENT'
            else:
                return 'CRITICAL - TOO SLOW'
        else:  # STANDARD
            if row['avg_latency_hours'] < 24:
                return 'MEETS TARGET'
            else:
                return 'NEEDS IMPROVEMENT'
    
    category_stats['performance_status'] = category_stats.apply(assess_performance, axis=1)
    
    return category_stats

def calculate_alert_type_statistics(latency_df):
    """
    Calculate latency statistics by alert type.
    
    Args:
        latency_df (pd.DataFrame): Latency data
        
    Returns:
        pd.DataFrame: Statistics by alert type
    """
    type_stats = latency_df.groupby('alert_type').agg({
        'alert_id': 'count',
        'latency_minutes': ['mean', 'min', 'max', 'median'],
        'latency_hours': 'mean'
    }).round(2)
    
    type_stats.columns = ['alert_count', 'avg_latency_minutes', 'min_latency_minutes', 
                         'max_latency_minutes', 'median_latency_minutes', 'avg_latency_hours']
    
    type_stats = type_stats.reset_index()
    type_stats = type_stats.sort_values('avg_latency_hours', ascending=False)
    
    return type_stats

def main():
    """
    Main execution function.
    """
    print("=" * 70)
    print("Financial Crime Alert Latency Analysis")
    print("=" * 70)
    print()
    
    # Load data
    print("Loading data...")
    transactions_df, alerts_df = load_data()
    print(f"Loaded {len(transactions_df)} transactions and {len(alerts_df)} alerts")
    print()
    
    # Calculate latency metrics
    print("Calculating latency metrics...")
    latency_df = calculate_latency_metrics(transactions_df, alerts_df)
    print()
    
    # Overall statistics
    print("Calculating overall statistics...")
    overall_stats = calculate_overall_statistics(latency_df)
    
    print("-" * 70)
    print("OVERALL ALERT LATENCY METRICS")
    print("-" * 70)
    print(f"Total Alerts:              {overall_stats['total_alerts']:>10}")
    print(f"Avg Latency (minutes):     {overall_stats['avg_latency_minutes']:>10.2f}")
    print(f"Avg Latency (hours):       {overall_stats['avg_latency_hours']:>10.2f}")
    print(f"Min Latency (minutes):     {overall_stats['min_latency_minutes']:>10.2f}")
    print(f"Max Latency (minutes):     {overall_stats['max_latency_minutes']:>10.2f}")
    print(f"Median Latency (minutes):  {overall_stats['median_latency_minutes']:>10.2f}")
    print(f"P90 Latency (minutes):     {overall_stats['p90_latency_minutes']:>10.2f}")
    print(f"P95 Latency (minutes):     {overall_stats['p95_latency_minutes']:>10.2f}")
    print(f"Alerts Under 1 Hour:       {overall_stats['alerts_under_1_hour']:>10}")
    print(f"Alerts Under 24 Hours:     {overall_stats['alerts_under_24_hours']:>10}")
    print(f"% Under 1 Hour:            {overall_stats['pct_under_1_hour']:>10.2f}%")
    print(f"% Under 24 Hours:          {overall_stats['pct_under_24_hours']:>10.2f}%")
    print("-" * 70)
    print()
    
    # Statistics by transaction category
    print("Calculating statistics by transaction category...")
    category_stats = calculate_category_statistics(latency_df)
    
    print("-" * 70)
    print("LATENCY BREAKDOWN BY TRANSACTION CATEGORY")
    print("-" * 70)
    print(category_stats.to_string(index=False))
    print("-" * 70)
    print()
    
    # Statistics by alert type
    print("Calculating statistics by alert type...")
    type_stats = calculate_alert_type_statistics(latency_df)
    
    print("-" * 70)
    print("LATENCY BREAKDOWN BY ALERT TYPE")
    print("-" * 70)
    print(type_stats.to_string(index=False))
    print("-" * 70)
    print()
    
    # Compliance summary
    compliance_summary = latency_df['compliance_status'].value_counts()
    print("-" * 70)
    print("COMPLIANCE SUMMARY")
    print("-" * 70)
    for status, count in compliance_summary.items():
        print(f"{status}: {count} alerts ({count / len(latency_df) * 100:.2f}%)")
    print("-" * 70)
    print()
    
    print("Analysis complete.")

if __name__ == "__main__":
    main()
