-- ============================================================================
-- NYC Airbnb Database Schema
-- ============================================================================
-- This file creates the table structure for the Airbnb analysis database
-- Run this ONCE to set up the SQLite database structure
-- ============================================================================

-- Drop table if exists 
DROP TABLE IF EXISTS listings;

-- Create main listings table
CREATE TABLE listings (
    id INTEGER PRIMARY KEY,
    name TEXT,
    host_id INTEGER NOT NULL,
    host_name TEXT,
    neighbourhood_group TEXT NOT NULL,
    neighbourhood TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    room_type TEXT NOT NULL CHECK(room_type IN ('Entire home/apt', 'Private room', 'Shared room')),
    price INTEGER NOT NULL CHECK(price >= 0),
    minimum_nights INTEGER NOT NULL CHECK(minimum_nights > 0),
    number_of_reviews INTEGER NOT NULL DEFAULT 0,
    last_review DATE,
    reviews_per_month REAL DEFAULT 0.0,
    calculated_host_listings_count INTEGER NOT NULL DEFAULT 1,
    availability_365 INTEGER NOT NULL CHECK(availability_365 BETWEEN 0 AND 365),
    
    -- Derived columns (calculated during ETL)
    price_category TEXT CHECK(price_category IN ('Budget', 'Standard', 'Premium', 'Luxury')),
    availability_category TEXT CHECK(availability_category IN ('Rarely Available', 'Occasionally Available', 'Frequently Available', 'Always Available')),
    is_compliant_30day INTEGER CHECK(is_compliant_30day IN (0, 1)),
    
    -- Timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better query performance
CREATE INDEX idx_neighbourhood_group ON listings(neighbourhood_group);
CREATE INDEX idx_neighbourhood ON listings(neighbourhood);
CREATE INDEX idx_room_type ON listings(room_type);
CREATE INDEX idx_price ON listings(price);
CREATE INDEX idx_host_id ON listings(host_id);
CREATE INDEX idx_price_category ON listings(price_category);

-- ============================================================================
-- Business Views 
-- ============================================================================

-- View: Borough Summary
CREATE VIEW IF NOT EXISTS vw_borough_summary AS
SELECT 
    neighbourhood_group,
    COUNT(*) as total_listings,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(AVG(CASE WHEN reviews_per_month > 0 THEN reviews_per_month ELSE NULL END), 2) as avg_reviews_per_month,
    COUNT(CASE WHEN price = 0 THEN 1 END) as price_errors,
    COUNT(CASE WHEN is_compliant_30day = 1 THEN 1 END) as compliant_listings,
    ROUND(100.0 * COUNT(CASE WHEN is_compliant_30day = 1 THEN 1 END) / COUNT(*), 2) as compliance_rate
FROM listings
GROUP BY neighbourhood_group
ORDER BY avg_price DESC;

-- View: Room Type Analysis
CREATE VIEW IF NOT EXISTS vw_room_type_analysis AS
SELECT 
    room_type,
    COUNT(*) as total_listings,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2) as percentage_of_market
FROM listings
GROUP BY room_type
ORDER BY total_listings DESC;

-- View: Top Hosts (likely property managers)
CREATE VIEW IF NOT EXISTS vw_top_hosts AS
SELECT 
    host_id,
    host_name,
    COUNT(*) as total_listings,
    calculated_host_listings_count as reported_listings,
    ROUND(AVG(price), 2) as avg_listing_price,
    COUNT(DISTINCT neighbourhood_group) as boroughs_present
FROM listings
GROUP BY host_id, host_name, calculated_host_listings_count
HAVING total_listings >= 10
ORDER BY total_listings DESC
LIMIT 50;

-- ============================================================================
-- Utility: Database Info
-- ============================================================================
CREATE VIEW IF NOT EXISTS vw_database_info AS
SELECT 
    (SELECT COUNT(*) FROM listings) as total_listings,
    (SELECT COUNT(DISTINCT host_id) FROM listings) as unique_hosts,
    (SELECT COUNT(DISTINCT neighbourhood) FROM listings) as unique_neighbourhoods,
    (SELECT COUNT(*) FROM listings WHERE last_review IS NULL) as listings_never_reviewed,
    (SELECT MIN(price) FROM listings WHERE price > 0) as min_price,
    (SELECT MAX(price) FROM listings) as max_price,
    (SELECT ROUND(AVG(price), 2) FROM listings WHERE price > 0) as avg_price;
