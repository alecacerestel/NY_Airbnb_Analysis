-- ============================================================================
-- NYC Airbnb Market Analysis - Business Questions
-- ============================================================================
-- This file contains SQL queries to answer key business questions
-- You can execute these in any SQL client or within Python notebooks
-- ============================================================================

-- ============================================================================
-- SECTION 1: MARKET OVERVIEW
-- ============================================================================

-- Q1: What is the overall distribution of listings by borough?
-- Purpose: Understand market concentration
SELECT 
    neighbourhood_group,
    COUNT(*) as total_listings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2) as pct_of_market,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(AVG(availability_365), 1) as avg_availability_days
FROM listings
GROUP BY neighbourhood_group
ORDER BY total_listings DESC;

-- Q2: What are the top 15 most popular neighborhoods?
-- Purpose: Identify high-demand areas
SELECT 
    neighbourhood,
    neighbourhood_group as borough,
    COUNT(*) as total_listings,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(AVG(reviews_per_month), 2) as avg_reviews_per_month
FROM listings
WHERE reviews_per_month > 0  -- Only active listings
GROUP BY neighbourhood, neighbourhood_group
ORDER BY total_listings DESC
LIMIT 15;

-- ============================================================================
-- SECTION 2: PRICING ANALYSIS
-- ============================================================================

-- Q3: Distribution of listings by price category
-- Purpose: Market segmentation analysis
SELECT 
    price_category,
    COUNT(*) as total_listings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2) as pct_of_market,
    ROUND(AVG(price), 2) as avg_price_in_category,
    MIN(price) as min_price,
    MAX(price) as max_price
FROM listings
GROUP BY price_category
ORDER BY 
    CASE price_category
        WHEN 'Budget' THEN 1
        WHEN 'Standard' THEN 2
        WHEN 'Premium' THEN 3
        WHEN 'Luxury' THEN 4
    END;

-- Q4: Price analysis by room type across boroughs
-- Purpose: Understand pricing dynamics by property type
SELECT 
    neighbourhood_group,
    room_type,
    COUNT(*) as listings,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(AVG(CASE WHEN reviews_per_month > 0 THEN reviews_per_month END), 2) as avg_reviews
FROM listings
GROUP BY neighbourhood_group, room_type
ORDER BY neighbourhood_group, avg_price DESC;

-- Q5: Identify "Hidden Gems" - Low price but high engagement
-- Purpose: Find undervalued investment opportunities
WITH price_stats AS (
    SELECT 
        AVG(price) as median_price,
        AVG(reviews_per_month) as median_reviews
    FROM listings
    WHERE reviews_per_month > 0
)
SELECT 
    l.name,
    l.neighbourhood_group,
    l.neighbourhood,
    l.room_type,
    l.price,
    l.reviews_per_month,
    l.number_of_reviews
FROM listings l, price_stats ps
WHERE l.reviews_per_month > 0
    AND l.price < ps.median_price
    AND l.reviews_per_month > ps.median_reviews
ORDER BY l.reviews_per_month DESC
LIMIT 20;

-- ============================================================================
-- SECTION 3: HOST ANALYSIS
-- ============================================================================

-- Q6: Top 20 hosts by number of listings (likely property managers)
-- Purpose: Identify major market players
SELECT 
    host_id,
    host_name,
    COUNT(*) as total_listings,
    calculated_host_listings_count as reported_count,
    ROUND(AVG(price), 2) as avg_price,
    COUNT(DISTINCT neighbourhood_group) as boroughs_present,
    COUNT(DISTINCT neighbourhood) as neighbourhoods_present
FROM listings
GROUP BY host_id, host_name, calculated_host_listings_count
ORDER BY total_listings DESC
LIMIT 20;

-- Q7: Host type distribution (Individual vs Property Manager)
-- Purpose: Understand market structure
SELECT 
    CASE 
        WHEN calculated_host_listings_count = 1 THEN 'Single Owner'
        WHEN calculated_host_listings_count BETWEEN 2 AND 5 THEN 'Small (2-5)'
        WHEN calculated_host_listings_count BETWEEN 6 AND 10 THEN 'Medium (6-10)'
        WHEN calculated_host_listings_count BETWEEN 11 AND 100 THEN 'Large (11-100)'
        ELSE 'Enterprise (100+)'
    END as host_type,
    COUNT(*) as total_listings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2) as pct_of_market,
    ROUND(AVG(price), 2) as avg_price
FROM listings
GROUP BY host_type
ORDER BY 
    CASE host_type
        WHEN 'Single Owner' THEN 1
        WHEN 'Small (2-5)' THEN 2
        WHEN 'Medium (6-10)' THEN 3
        WHEN 'Large (11-100)' THEN 4
        ELSE 5
    END;

-- ============================================================================
-- SECTION 4: OCCUPANCY & REVENUE ESTIMATION
-- ============================================================================

-- Q8: Estimated monthly revenue by borough
-- Purpose: Investment opportunity assessment
-- Assumption: 50% of stays result in a review
SELECT 
    neighbourhood_group,
    COUNT(*) as active_listings,
    ROUND(AVG(reviews_per_month / 0.5), 2) as est_monthly_bookings,
    ROUND(AVG(price * (reviews_per_month / 0.5) * 12), 2) as est_annual_revenue,
    ROUND(AVG(price), 2) as avg_nightly_price
FROM listings
WHERE reviews_per_month > 0
GROUP BY neighbourhood_group
ORDER BY est_annual_revenue DESC;

-- Q9: Top 10 highest revenue-generating listings
-- Purpose: Understand what makes a successful listing
SELECT 
    name,
    neighbourhood_group,
    neighbourhood,
    room_type,
    price,
    reviews_per_month,
    ROUND(price * (reviews_per_month / 0.5) * 12, 2) as est_annual_revenue
FROM listings
WHERE reviews_per_month > 0
ORDER BY est_annual_revenue DESC
LIMIT 10;

-- ============================================================================
-- SECTION 5: REGULATORY COMPLIANCE
-- ============================================================================

-- Q10: 30-day minimum stay compliance by borough
-- Purpose: Assess regulatory risk
SELECT 
    neighbourhood_group,
    COUNT(*) as total_listings,
    SUM(is_compliant_30day) as compliant_listings,
    COUNT(*) - SUM(is_compliant_30day) as non_compliant,
    ROUND(100.0 * SUM(is_compliant_30day) / COUNT(*), 2) as compliance_rate
FROM listings
GROUP BY neighbourhood_group
ORDER BY compliance_rate DESC;

-- Q11: Distribution by minimum nights requirement
-- Purpose: Understand rental duration patterns
SELECT 
    CASE 
        WHEN minimum_nights BETWEEN 1 AND 2 THEN 'Ultra Short (1-2 nights)'
        WHEN minimum_nights BETWEEN 3 AND 7 THEN 'Short (3-7 nights)'
        WHEN minimum_nights BETWEEN 8 AND 29 THEN 'Medium (8-29 nights)'
        WHEN minimum_nights >= 30 THEN 'Long-term (30+ nights)'
    END as rental_type,
    COUNT(*) as listings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2) as pct_of_market,
    ROUND(AVG(price), 2) as avg_price
FROM listings
GROUP BY rental_type
ORDER BY 
    CASE rental_type
        WHEN 'Ultra Short (1-2 nights)' THEN 1
        WHEN 'Short (3-7 nights)' THEN 2
        WHEN 'Medium (8-29 nights)' THEN 3
        ELSE 4
    END;

-- Q12: Compliance by room type
-- Purpose: Which property types are most compliant?
SELECT 
    room_type,
    COUNT(*) as total_listings,
    SUM(is_compliant_30day) as compliant_listings,
    ROUND(100.0 * SUM(is_compliant_30day) / COUNT(*), 2) as compliance_rate,
    ROUND(AVG(minimum_nights), 1) as avg_min_nights
FROM listings
GROUP BY room_type
ORDER BY compliance_rate DESC;

-- ============================================================================
-- SECTION 6: AVAILABILITY PATTERNS
-- ============================================================================

-- Q13: Availability trends by borough
-- Purpose: Understand supply patterns
SELECT 
    neighbourhood_group,
    availability_category,
    COUNT(*) as listings,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY neighbourhood_group), 2) as pct_in_borough
FROM listings
GROUP BY neighbourhood_group, availability_category
ORDER BY neighbourhood_group, 
    CASE availability_category
        WHEN 'Rarely Available' THEN 1
        WHEN 'Occasionally Available' THEN 2
        WHEN 'Frequently Available' THEN 3
        ELSE 4
    END;

-- Q14: Correlation between availability and price
-- Purpose: Does high availability indicate lower demand?
SELECT 
    availability_category,
    COUNT(*) as listings,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(AVG(reviews_per_month), 2) as avg_reviews_per_month,
    ROUND(AVG(number_of_reviews), 1) as avg_total_reviews
FROM listings
GROUP BY availability_category
ORDER BY 
    CASE availability_category
        WHEN 'Rarely Available' THEN 1
        WHEN 'Occasionally Available' THEN 2
        WHEN 'Frequently Available' THEN 3
        ELSE 4
    END;

-- ============================================================================
-- SECTION 7: DATA QUALITY CHECKS
-- ============================================================================

-- Q15: Identify data quality issues
-- Purpose: Find anomalies for further investigation
SELECT 
    'Zero Price Listings' as issue,
    COUNT(*) as count
FROM listings
WHERE price = 0

UNION ALL

SELECT 
    'Never Reviewed',
    COUNT(*)
FROM listings
WHERE number_of_reviews = 0

UNION ALL

SELECT 
    'No Name Provided',
    COUNT(*)
FROM listings
WHERE name = 'No Name Provided'

UNION ALL

SELECT 
    'Very High Minimum Nights (>365)',
    COUNT(*)
FROM listings
WHERE minimum_nights > 365;

-- ============================================================================
-- SECTION 8: ADVANCED ANALYTICS
-- ============================================================================

-- Q16: Market share of top 10 hosts
-- Purpose: Market concentration analysis
WITH top_hosts AS (
    SELECT host_id
    FROM listings
    GROUP BY host_id
    ORDER BY COUNT(*) DESC
    LIMIT 10
)
SELECT 
    'Top 10 Hosts' as segment,
    COUNT(*) as listings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2) as market_share
FROM listings
WHERE host_id IN (SELECT host_id FROM top_hosts)

UNION ALL

SELECT 
    'All Other Hosts',
    COUNT(*),
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM listings), 2)
FROM listings
WHERE host_id NOT IN (SELECT host_id FROM top_hosts);

-- Q17: Price premium analysis by location
-- Purpose: Quantify location value
SELECT 
    neighbourhood_group,
    room_type,
    ROUND(AVG(price), 2) as avg_price,
    ROUND(AVG(price) - (SELECT AVG(price) FROM listings WHERE room_type = l.room_type), 2) as price_premium_vs_avg
FROM listings l
GROUP BY neighbourhood_group, room_type
ORDER BY neighbourhood_group, room_type;
