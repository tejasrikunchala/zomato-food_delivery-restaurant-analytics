-- ==============================================================================
-- FOOD DELIVERY & RESTAURANT ANALYTICS - BANGALORE

-- ==============================================================================


-- Step 1: Create the database if it does not already exist
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'FoodDeliveryAnalytics')
BEGIN
    CREATE DATABASE FoodDeliveryAnalytics;
END
GO

-- Step 2: Switch to the FoodDeliveryAnalytics database
USE FoodDeliveryAnalytics;
GO

-- Step 3: Drop table if re-running this script cleanly
IF OBJECT_ID('dbo.Restaurants', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.Restaurants;
END
GO

-- Step 4: Create the Restaurants table matching Output/cleaned_restaurants.csv
CREATE TABLE dbo.Restaurants (
    restaurant_name NVARCHAR(255) NOT NULL,
    address         NVARCHAR(500) NOT NULL,
    location        NVARCHAR(100) NOT NULL,
    rest_type       NVARCHAR(100) NOT NULL,
    cuisines        NVARCHAR(255) NOT NULL,
    online_order    VARCHAR(10)   NOT NULL,
    book_table      VARCHAR(10)   NOT NULL,
    rating          DECIMAL(3, 2) NULL,       -- NULL allowed for unrated/NEW restaurants
    votes           INT           NOT NULL,
    cost_for_two    INT           NOT NULL,
    listed_in_type  NVARCHAR(50)  NOT NULL,
    listed_in_city  NVARCHAR(50)  NOT NULL,
    price_category  VARCHAR(20)   NOT NULL,
    rating_category VARCHAR(30)   NOT NULL,
    cuisine_count   INT           NOT NULL
);
GO


USE FoodDeliveryAnalytics;
GO

-- 1. Total unique restaurants
SELECT COUNT(*) AS Total_Restaurants
FROM dbo.Restaurants;
GO

-- 2. Total unique locations
SELECT COUNT(DISTINCT location) AS Total_Locations
FROM dbo.Restaurants;
GO

-- 3. Overall average rating (ignoring unrated/NULL rows automatically)
SELECT
    COUNT(rating) AS Rated_Restaurants,
    ROUND(AVG(CAST(rating AS FLOAT)), 2) AS Average_Rating
FROM dbo.Restaurants;
GO

-- 4. Top 10 locations by restaurant count
SELECT TOP 10
    location,
    COUNT(*) AS Restaurant_Count
FROM dbo.Restaurants
GROUP BY location
ORDER BY Restaurant_Count DESC;
GO

-- 5. Top 10 cuisines (splitting comma-separated cuisines into individual cuisines)
SELECT TOP 10
    LTRIM(RTRIM(s.value)) AS Cuisine,
    COUNT(*) AS Restaurant_Count
FROM dbo.Restaurants AS r
CROSS APPLY STRING_SPLIT(r.cuisines, ',') AS s
GROUP BY LTRIM(RTRIM(s.value))
ORDER BY Restaurant_Count DESC;
GO

-- 6. Online order availability
SELECT
    online_order,
    COUNT(*) AS Restaurant_Count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Restaurants), 2) AS Percentage
FROM dbo.Restaurants
GROUP BY online_order
ORDER BY Restaurant_Count DESC;
GO

-- 7. Table booking availability
SELECT
    book_table,
    COUNT(*) AS Restaurant_Count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Restaurants), 2) AS Percentage
FROM dbo.Restaurants
GROUP BY book_table
ORDER BY Restaurant_Count DESC;
GO

-- 8. Average rating by location (minimum 30 rated restaurants for reliable averages)
SELECT TOP 15
    location,
    COUNT(*) AS Total_Restaurants,
    COUNT(rating) AS Rated_Restaurants,
    ROUND(AVG(CAST(rating AS FLOAT)), 2) AS Average_Rating
FROM dbo.Restaurants
GROUP BY location
HAVING COUNT(rating) >= 30
ORDER BY Average_Rating DESC;
GO

-- 9. Average cost for two by location
SELECT TOP 15
    location,
    COUNT(*) AS Total_Restaurants,
    ROUND(AVG(CAST(cost_for_two AS FLOAT)), 2) AS Average_Cost_For_Two
FROM dbo.Restaurants
GROUP BY location
ORDER BY Average_Cost_For_Two DESC;
GO

-- 10. Price category analysis
SELECT
    price_category,
    COUNT(*) AS Restaurant_Count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Restaurants), 2) AS Percentage,
    ROUND(AVG(CAST(rating AS FLOAT)), 2) AS Average_Rating,
    ROUND(AVG(CAST(cost_for_two AS FLOAT)), 2) AS Average_Cost_For_Two,
    ROUND(AVG(CAST(votes AS FLOAT)), 2) AS Average_Votes
FROM dbo.Restaurants
GROUP BY price_category
ORDER BY Restaurant_Count DESC;
GO

-- 11. Top 10 restaurants by votes
SELECT TOP 10
    restaurant_name,
    location,
    cuisines,
    rating,
    votes,
    cost_for_two,
    price_category
FROM dbo.Restaurants
ORDER BY votes DESC;
GO

-- 12. Restaurants above overall average rating
SELECT
    restaurant_name,
    location,
    rating,
    votes,
    cost_for_two,
    price_category
FROM dbo.Restaurants
WHERE rating > (SELECT AVG(rating) FROM dbo.Restaurants WHERE rating IS NOT NULL)
ORDER BY rating DESC, votes DESC;
GO

-- 13. Location-wise competition (count, online ordering %, average cost, average rating)
SELECT TOP 15
    location,
    COUNT(*) AS Total_Restaurants,
    SUM(CASE WHEN online_order = 'Yes' THEN 1 ELSE 0 END) AS Online_Order_Count,
    ROUND(SUM(CASE WHEN online_order = 'Yes' THEN 1.0 ELSE 0.0 END) * 100.0 / COUNT(*), 2) AS Online_Order_Pct,
    ROUND(AVG(CAST(cost_for_two AS FLOAT)), 2) AS Average_Cost_For_Two,
    ROUND(AVG(CAST(rating AS FLOAT)), 2) AS Average_Rating
FROM dbo.Restaurants
GROUP BY location
ORDER BY Total_Restaurants DESC;
GO

-- 14. Cuisine-wise ratings (for popular cuisines with at least 100 rated restaurants)
SELECT TOP 15
    LTRIM(RTRIM(s.value)) AS Cuisine,
    COUNT(*) AS Total_Restaurants,
    COUNT(r.rating) AS Rated_Restaurants,
    ROUND(AVG(CAST(r.rating AS FLOAT)), 2) AS Average_Rating,
    ROUND(AVG(CAST(r.cost_for_two AS FLOAT)), 2) AS Average_Cost_For_Two
FROM dbo.Restaurants AS r
CROSS APPLY STRING_SPLIT(r.cuisines, ',') AS s
GROUP BY LTRIM(RTRIM(s.value))
HAVING COUNT(r.rating) >= 100
ORDER BY Average_Rating DESC;
GO


USE FoodDeliveryAnalytics;
GO

-- 1. ROW_NUMBER(), RANK(), and DENSE_RANK() side by side within each location
-- Shows how ties in votes are handled differently by the three ranking functions
SELECT
    restaurant_name,
    location,
    votes,
    rating,
    ROW_NUMBER() OVER (
        PARTITION BY location
        ORDER BY votes DESC
    ) AS Row_Num,
    RANK() OVER (
        PARTITION BY location
        ORDER BY votes DESC
    ) AS Vote_Rank,
    DENSE_RANK() OVER (
        PARTITION BY location
        ORDER BY votes DESC
    ) AS Vote_Dense_Rank
FROM dbo.Restaurants
WHERE location IN ('Whitefield', 'Indiranagar', 'Koramangala 5th Block', 'HSR');
GO

-- 2. Practical Business Query: Top 3 restaurants by votes in each location
WITH Ranked_Restaurants AS (
    SELECT
        restaurant_name,
        location,
        cuisines,
        rating,
        votes,
        cost_for_two,
        price_category,
        ROW_NUMBER() OVER (
            PARTITION BY location
            ORDER BY votes DESC, rating DESC
        ) AS Location_Rank
    FROM dbo.Restaurants
)
SELECT
    location,
    Location_Rank,
    restaurant_name,
    cuisines,
    rating,
    votes,
    cost_for_two,
    price_category
FROM Ranked_Restaurants
WHERE Location_Rank <= 3
ORDER BY location, Location_Rank;
GO

-- 3. Practical Business Query: Top 3 highest-rated restaurants in each price category
-- (Filtered to restaurants with at least 100 votes to avoid low-vote outliers)
WITH Price_Leaders AS (
    SELECT
        price_category,
        restaurant_name,
        location,
        rating,
        votes,
        cost_for_two,
        DENSE_RANK() OVER (
            PARTITION BY price_category
            ORDER BY rating DESC, votes DESC
        ) AS Rating_Rank
    FROM dbo.Restaurants
    WHERE rating IS NOT NULL
      AND votes >= 100
)
SELECT
    price_category,
    Rating_Rank,
    restaurant_name,
    location,
    rating,
    votes,
    cost_for_two
FROM Price_Leaders
WHERE Rating_Rank <= 3
ORDER BY price_category, Rating_Rank;
GO

-- 4. LAG() Example 1: Compare each top restaurant's votes with the restaurant ranked right above it in the same location
WITH Location_Top_10 AS (
    SELECT
        restaurant_name,
        location,
        votes,
        rating,
        ROW_NUMBER() OVER (
            PARTITION BY location
            ORDER BY votes DESC
        ) AS Rank_In_Location
    FROM dbo.Restaurants
    WHERE location IN ('Indiranagar', 'Whitefield', 'HSR', 'Koramangala 5th Block')
)
SELECT
    location,
    Rank_In_Location,
    restaurant_name,
    votes,
    LAG(votes) OVER (
        PARTITION BY location
        ORDER BY Rank_In_Location
    ) AS Previous_Rank_Votes,
    LAG(votes) OVER (
        PARTITION BY location
        ORDER BY Rank_In_Location
    ) - votes AS Vote_Gap_From_Above
FROM Location_Top_10
WHERE Rank_In_Location <= 5
ORDER BY location, Rank_In_Location;
GO

-- 5. LAG() Example 2: Compare average rating & cost across ordered price tiers
WITH Price_Summary AS (
    SELECT
        price_category,
        CASE price_category
            WHEN 'Budget' THEN 1
            WHEN 'Affordable' THEN 2
            WHEN 'Moderate' THEN 3
            WHEN 'Expensive' THEN 4
        END AS Tier_Order,
        COUNT(*) AS Restaurant_Count,
        ROUND(AVG(CAST(rating AS FLOAT)), 2) AS Avg_Rating,
        ROUND(AVG(CAST(cost_for_two AS FLOAT)), 2) AS Avg_Cost
    FROM dbo.Restaurants
    GROUP BY price_category
)
SELECT
    price_category,
    Restaurant_Count,
    Avg_Cost,
    Avg_Rating,
    LAG(Avg_Rating) OVER (ORDER BY Tier_Order) AS Prev_Tier_Rating,
    ROUND(Avg_Rating - LAG(Avg_Rating) OVER (ORDER BY Tier_Order), 2) AS Rating_Change_From_Prev_Tier
FROM Price_Summary
ORDER BY Tier_Order;
GO

-- 6. PARTITION BY Example: Compare each restaurant's cost and rating against its location average
SELECT TOP 25
    restaurant_name,
    location,
    cost_for_two,
    ROUND(AVG(CAST(cost_for_two AS FLOAT)) OVER (PARTITION BY location), 2) AS Location_Avg_Cost,
    rating,
    ROUND(AVG(CAST(rating AS FLOAT)) OVER (PARTITION BY location), 2) AS Location_Avg_Rating,
    COUNT(*) OVER (PARTITION BY location) AS Location_Total_Competitors
FROM dbo.Restaurants
WHERE rating IS NOT NULL
ORDER BY votes DESC;
GO