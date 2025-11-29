"""
ETL Script: 
Extract, Transform, Load NYC Airbnb Data
=====================================================

It downloads raw data, cleans it, and loads it into a SQLite database.

Run ONCE: python database/load_data.py

After this, all notebooks can work independently from the database.
"""

import pandas as pd
import sqlite3
import os
from pathlib import Path
import kagglehub

# ============================================================================
# CONFIGURATION
# ============================================================================
PROJECT_ROOT = Path(__file__).parent.parent
RAW_DATA_DIR = PROJECT_ROOT / 'data' / 'raw'
PROCESSED_DATA_DIR = PROJECT_ROOT / 'data' / 'processed'
DB_PATH = PROCESSED_DATA_DIR / 'airbnb_nyc.db'
SQL_SCHEMA_PATH = PROJECT_ROOT / 'database' / 'create_tables.sql'

# ============================================================================
# STEP 1: EXTRACT - Download raw data from Kaggle
# ============================================================================
def extract_data():
    """Download raw CSV from Kaggle if not already present"""
    print("="*80)
    print("STEP 1: EXTRACT - Downloading Raw Data")
    print("="*80)
    
    # Check if raw data already exists
    csv_files = list(RAW_DATA_DIR.glob('*.csv'))
    
    if csv_files:
        print(f"[OK] Raw data already exists: {csv_files[0].name}")
        return csv_files[0]
    
    # Download from Kaggle
    print("Downloading from Kaggle...")
    path = kagglehub.dataset_download("dgomonov/new-york-city-airbnb-open-data")
    
    # Find CSV file
    downloaded_csv = list(Path(path).glob('*.csv'))[0]
    
    # Copy to our raw data folder
    RAW_DATA_DIR.mkdir(parents=True, exist_ok=True)
    destination = RAW_DATA_DIR / downloaded_csv.name
    
    import shutil
    shutil.copy(downloaded_csv, destination)
    
    print(f"[OK] Data downloaded to: {destination}")
    return destination

# ============================================================================
# STEP 2: TRANSFORM - Clean and enrich the data
# ============================================================================
def transform_data(csv_path):
    """Clean raw data and add derived columns"""
    print("\n" + "="*80)
    print("STEP 2: TRANSFORM - Cleaning and Enriching Data")
    print("="*80)
    
    # Load raw data
    print(f"\nLoading raw data from {csv_path}...")
    df = pd.read_csv(csv_path)
    print(f"[OK] Loaded {len(df):,} rows, {len(df.columns)} columns")
    
    # ---- Data Type Fixes ----
    print("\n--- Type Casting ---")
    df['last_review'] = pd.to_datetime(df['last_review'], errors='coerce')
    print("[OK] Converted last_review to datetime")
    
    # ---- Handle Missing Values ----
    print("\n--- Handling Missing Values ---")
    nulls_before = df['reviews_per_month'].isnull().sum()
    df['reviews_per_month'] = df['reviews_per_month'].fillna(0.0)
    print(f"[OK] Filled {nulls_before:,} NULL reviews_per_month with 0")
    
    df['name'] = df['name'].fillna('No Name Provided')
    df['host_name'] = df['host_name'].fillna('Unknown Host')
    print("[OK] Filled missing names")
    
    # ---- Data Quality Checks ----
    print("\n--- Data Quality Checks ---")
    price_zero = (df['price'] == 0).sum()
    print("[WARNING] Found {price_zero} listings with price = 0 (keeping for analysis)")
    
    # ---- Add Derived Columns ----
    print("\n--- Adding Derived Business Columns ---")
    
    # Price Category (CASE WHEN in Pandas)
    def categorize_price(price):
        if price <= 75:
            return 'Budget'
        elif price <= 150:
            return 'Standard'
        elif price <= 300:
            return 'Premium'
        else:
            return 'Luxury'
    
    df['price_category'] = df['price'].apply(categorize_price)
    print("[OK] Added price_category (Budget/Standard/Premium/Luxury)")
    
    # Availability Category
    def categorize_availability(days):
        if days <= 60:
            return 'Rarely Available'
        elif days <= 180:
            return 'Occasionally Available'
        elif days <= 300:
            return 'Frequently Available'
        else:
            return 'Always Available'
    
    df['availability_category'] = df['availability_365'].apply(categorize_availability)
    print("[OK] Added availability_category")
    
    # 30-day compliance flag (0 or 1 for SQL)
    df['is_compliant_30day'] = (df['minimum_nights'] >= 30).astype(int)
    compliant_count = df['is_compliant_30day'].sum()
    print(f"[OK] Added is_compliant_30day ({compliant_count:,} compliant listings)")
    
    print(f"\n[OK] Final dataset: {len(df):,} rows, {len(df.columns)} columns")
    return df

# ============================================================================
# STEP 3: LOAD - Create database and load data
# ============================================================================
def load_data(df):
    """Load data into SQLite database"""
    print("\n" + "="*80)
    print("STEP 3: LOAD - Creating Database")
    print("="*80)
    
    # Create processed directory
    PROCESSED_DATA_DIR.mkdir(parents=True, exist_ok=True)
    
    # Remove old database if exists
    if DB_PATH.exists():
        DB_PATH.unlink()
        print(f"[OK] Removed old database")
    
    # Create connection
    print(f"\nCreating database at: {DB_PATH}")
    conn = sqlite3.connect(DB_PATH)
    
    # Execute schema
    print("Executing SQL schema...")
    with open(SQL_SCHEMA_PATH, 'r') as f:
        schema_sql = f.read()
    
    conn.executescript(schema_sql)
    print("[OK] Tables and views created")
    
    # Load data
    print(f"\nLoading {len(df):,} rows into database...")
    df.to_sql('listings', conn, if_exists='replace', index=False)
    
    # Verify
    cursor = conn.execute("SELECT COUNT(*) FROM listings")
    count = cursor.fetchone()[0]
    print(f"[OK] Loaded {count:,} rows successfully")
    
    # Show database info
    print("\n--- Database Summary ---")
    cursor = conn.execute("SELECT * FROM vw_database_info")
    info = cursor.fetchone()
    print(f"Total listings: {info[0]:,}")
    print(f"Unique hosts: {info[1]:,}")
    print(f"Unique neighbourhoods: {info[2]:,}")
    print(f"Never reviewed: {info[3]:,}")
    print(f"Price range: ${info[4]} - ${info[5]:,}")
    print(f"Average price: ${info[6]}")
    
    conn.close()
    
    # Also save as CSV backup
    csv_path = PROCESSED_DATA_DIR / 'airbnb_nyc_clean.csv'
    df.to_csv(csv_path, index=False)
    print(f"\n[OK] Also saved clean CSV: {csv_path}")

# ============================================================================
# MAIN ETL PIPELINE
# ============================================================================
def main():
    """Run complete ETL pipeline"""
    print("╔" + "="*78 + "╗")
    print("║" + " "*20 + "NYC AIRBNB ETL PIPELINE" + " "*35 + "║")
    print("╚" + "="*78 + "╝")
    
    try:
        # Extract
        csv_path = extract_data()
        
        # Transform
        df_clean = transform_data(csv_path)
        
        # Load
        load_data(df_clean)
        
        print("\n" + "="*80)
        print("[SUCCESS] ETL COMPLETE!")
        print("="*80)
        print("\nYou can now use the database in any notebook:")
        print(f"  Database: {DB_PATH}")
        print(f"  Clean CSV: {PROCESSED_DATA_DIR / 'airbnb_nyc_clean.csv'}")
        print("\nAll notebooks can now work independently!")
        print("\nNext steps:")
        print("  - Open notebooks/00_playground.ipynb to test queries")
        print("  - Explore sql_queries/business_questions.sql")
        print("  - Start any analysis notebook you want!")
        
    except Exception as e:
        print(f"\n[ERROR] ETL FAILED: {e}")
        raise

if __name__ == "__main__":
    main()
