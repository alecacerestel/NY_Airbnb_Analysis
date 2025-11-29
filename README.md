# NYC Airbnb Analysis

SQL-driven analysis of NYC Airbnb listings. Identifies investment opportunities, pricing patterns, and market trends.

## Quick Start

```bash
# 1. Install dependencies
pip install -r requirements.txt

# 2. Create database (run once)
python database/load_data.py

# 3. Open any notebook
jupyter notebook notebooks/
```

## Project Structure

```
├── data/processed/airbnb_nyc.db    # SQLite database
├── database/
│   ├── create_tables.sql           # Schema + views
│   └── load_data.py                # ETL pipeline
├── notebooks/
│   ├── playground_clean.ipynb      # SQL testing
│   ├── analysis_price_clean.ipynb  # Price analysis
│   ├── analysis_geo_clean.ipynb    # Geographic patterns
│   └── analysis_hosts_clean.ipynb  # Host behavior
└── sql_queries/
    └── business_questions.sql      # Pure SQL queries
```

## Key Findings

- **9,915 hidden gems**: Low price + high engagement
- **Manhattan premium**: 2x average price ($152 vs $75)
- **Market concentration**: Top 10 hosts own 269 properties
- **90.78% listings** potentially non-compliant (<30 day minimum)

## Technical Stack

- **Database**: SQLite with pre-built views
- **Analysis**: SQL → Pandas → Visualization
- **Tools**: Python, Jupyter, Matplotlib, Seaborn, Folium

**Dataset**: [NYC Airbnb Open Data](https://www.kaggle.com/datasets/dgomonov/new-york-city-airbnb-open-data) | 48,895 listings | 2019
