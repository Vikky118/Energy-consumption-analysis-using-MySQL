CREATE DATABASE ENERGYDB;
USE ENERGYDB;
-- CREATING REQUIRED TABLES
-- COUNTRY TABLE
CREATE TABLE country (
    cid VARCHAR(10) PRIMARY KEY,
    country VARCHAR(100) UNIQUE
);
-- consumption
CREATE TABLE consumption (
    country VARCHAR(100),
    energy VARCHAR(100),
    year INT,
    consumption FLOAT,
    FOREIGN KEY (country) REFERENCES country(country)
);

-- Energy Production
CREATE TABLE production (
    country VARCHAR(100),
    energy VARCHAR(100),
    year INT,
    production FLOAT,
    FOREIGN KEY (country) REFERENCES country(country)
);

-- Emissions
CREATE TABLE emission (
    country VARCHAR(100),
    energy_type VARCHAR(150),
    year INT,
    total_emission FLOAT,
    per_capita_emission FLOAT,
    FOREIGN KEY (country) REFERENCES country(country)
);

-- GDP Data
CREATE TABLE gdp (
    country VARCHAR(100),
    year INT,
    gdp FLOAT,
    FOREIGN KEY (country) REFERENCES country(country)
);

-- Population Data
CREATE TABLE population (
    country VARCHAR(100),
    year INT,
    population BIGINT,
    FOREIGN KEY (country) REFERENCES country(country)
);

SELECT * FROM country;
SELECT * FROM consumption;
SELECT * FROM emission;
SELECT * FROM gdp;
SELECT * FROM population;
SELECT * FROM production;


-- GENERAL AND COMPARITIVE ANALYSIS
-- what is the total emission per country for the most recent year available?
-- Find most recent year first
SELECT MAX(year) AS latest_year FROM emission;
-- THE LATEST YEAR IS 2023
-- Then get total emissions per country for that year
SELECT c.country, e.year, SUM(e.total_emission) AS total_emission
FROM emission e
JOIN country c ON e.country = c.country
WHERE e.year = (SELECT MAX(year) FROM emission)
GROUP BY c.country, e.year
ORDER BY total_emission DESC;


-- what are the top 5 countries by GDP in the most recent year?

-- Top 5 countries by GDP in the most recent year
SELECT c.country, g.year, g.gdp
FROM gdp g
JOIN country c ON g.country = c.country
WHERE g.year = (SELECT MAX(year) FROM gdp)
ORDER BY g.gdp DESC
LIMIT 5;

-- compare energy production and consumption by country and year

SELECT c.country, 
       p.year,
       SUM(p.production) AS total_production,
       SUM(cons.consumption) AS total_consumption,
       (SUM(p.production) - SUM(cons.consumption)) AS balance
FROM production p
JOIN consumption cons 
     ON p.country = cons.country AND p.year = cons.year
JOIN country c 
     ON p.country = c.country
GROUP BY c.country, p.year
ORDER BY p.year DESC, balance DESC;


-- which energy types contribute most to emissions across all countries?
SELECT e.energy_type,
       SUM(e.total_emission) AS total_emission
FROM emission e
JOIN country c ON e.country = c.country
GROUP BY e.energy_type
ORDER BY total_emission DESC;

-- how have global emissions changed over year?
SELECT e.year,
       SUM(e.total_emission) AS global_emissions
FROM emission e
JOIN country c ON e.country = c.country
GROUP BY e.year
ORDER BY e.year;

-- what is the trend in gdp for each country over the given years?

SELECT c.country,
       g.year,
       g.gdp
FROM gdp g
JOIN country c ON g.country = c.country
ORDER BY c.country, g.year;


-- How has population growth affected total emissions in each country?

SELECT c.country,
       e.year,
       SUM(e.total_emission) AS total_emission,
       p.population,
       (SUM(e.total_emission) / p.population) AS emission_per_capita
FROM emission e
JOIN population p 
     ON e.country = p.country AND e.year = p.year
JOIN country c 
     ON e.country = c.country
GROUP BY c.country, e.year, p.population
ORDER BY c.country, e.year;


-- Has energy consumption increased or decreased over the year for major economies?

SELECT c.country,
       cons.year,
       SUM(cons.consumption) AS total_consumption
FROM consumption cons
JOIN country c ON cons.country = c.country
WHERE c.country IN ('United States', 'China', 'India', 'Germany', 'Japan')  -- Major economies
GROUP BY c.country, cons.year
ORDER BY c.country, cons.year;


-- What is the average yearly change in emissions per capita for each country?

SELECT country,
       AVG(yearly_change) AS avg_yearly_change
FROM (
    SELECT e1.country,
           e1.year,
           (e1.per_capita_emission - e2.per_capita_emission) AS yearly_change
    FROM emission e1
    JOIN emission e2 
         ON e1.country = e2.country 
        AND e1.year = e2.year + 1  -- Compare with previous year
) changes
GROUP BY country
ORDER BY avg_yearly_change DESC;

-- What is the emission to GDP ratio for each country by year?

SELECT c.country,
       e.year,
       SUM(e.total_emission) AS total_emission,
       g.gdp,
       (SUM(e.total_emission) / g.gdp) AS emission_to_gdp_ratio
FROM emission e
JOIN gdp g 
     ON e.country = g.country AND e.year = g.year
JOIN country c 
     ON e.country = c.country
GROUP BY c.country, e.year, g.gdp
ORDER BY e.year, emission_to_gdp_ratio DESC;


-- What is the energy consumption per capita for each country over the last decade?

SELECT c.country,
       cons.year,
       SUM(cons.consumption) AS total_consumption,
       p.population,
       (SUM(cons.consumption) / p.population) AS consumption_per_capita
FROM consumption cons
JOIN population p 
     ON cons.country = p.country AND cons.year = p.year
JOIN country c 
     ON cons.country = c.country
WHERE cons.year >= (SELECT MAX(year) FROM consumption) - 10
GROUP BY c.country, cons.year, p.population
ORDER BY cons.year DESC, c.country;


-- How does energy production per capita vary across countries?

SELECT c.country,
       p.year,
       SUM(prod.production) AS total_production,
       p.population,
       (SUM(prod.production) / p.population) AS production_per_capita
FROM production prod
JOIN population p 
     ON prod.country = p.country AND prod.year = p.year
JOIN country c 
     ON prod.country = c.country
GROUP BY c.country, p.year, p.population
ORDER BY production_per_capita DESC;


-- Which countries have the highest energy consumption relative to GDP?

SELECT c.country,
       cons.year,
       SUM(cons.consumption) AS total_consumption,
       g.gdp,
       (SUM(cons.consumption) / g.gdp) AS consumption_to_gdp_ratio
FROM consumption cons
JOIN gdp g 
     ON cons.country = g.country AND cons.year = g.year
JOIN country c 
     ON cons.country = c.country
GROUP BY c.country, cons.year, g.gdp
ORDER BY consumption_to_gdp_ratio DESC;


-- What is the correlation between GDP growth and energy production growth?

-- First, compute GDP growth
WITH gdp_growth AS (
    SELECT g1.country,
           g1.year,
           ((g1.gdp - g2.gdp) / g2.gdp) * 100 AS gdp_growth_pct
    FROM gdp g1
    JOIN gdp g2 
         ON g1.country = g2.country 
        AND g1.year = g2.year + 1
),

-- Then, compute Production growth
production_growth AS (
    SELECT p1.country,
           p1.year,
           ((SUM(p1.production) - SUM(p2.production)) / SUM(p2.production)) * 100 AS prod_growth_pct
    FROM production p1
    JOIN production p2 
         ON p1.country = p2.country 
        AND p1.year = p2.year + 1
    GROUP BY p1.country, p1.year
)

-- Join both growth metrics
SELECT c.country,
       g.year,
       g.gdp_growth_pct,
       pg.prod_growth_pct
FROM gdp_growth g
JOIN production_growth pg 
     ON g.country = pg.country AND g.year = pg.year
JOIN country c 
     ON g.country = c.country
ORDER BY c.country, g.year;

-- What are the top 10 countries by population and how do their emissions compare?


WITH top_population AS (
    SELECT p.country, p.population
    FROM population p
    WHERE p.year = (SELECT MAX(year) FROM population)
    ORDER BY p.population DESC
    LIMIT 10
),
latest_emissions AS (
    SELECT e.country, SUM(e.total_emission) AS total_emission
    FROM emission e
    WHERE e.year = (SELECT MAX(year) FROM emission)
    GROUP BY e.country
)
SELECT c.country,
       tp.population,
       le.total_emission
FROM top_population tp
LEFT JOIN latest_emissions le ON tp.country = le.country
JOIN country c ON tp.country = c.country
ORDER BY tp.population DESC;


-- Question: Which countries have improved (reduced) their per capita emissions the most over the last decade?

WITH emission_start AS (
    SELECT e.country, e.per_capita_emission
    FROM emission e
    WHERE e.year = (SELECT MIN(year) FROM emission)  
),
emission_end AS (
    SELECT e.country, e.per_capita_emission
    FROM emission e
    WHERE e.year = (SELECT MAX(year) FROM emission)  
)
SELECT c.country,
       es.per_capita_emission AS start_per_capita,
       ee.per_capita_emission AS end_per_capita,
       (ee.per_capita_emission - es.per_capita_emission) AS change_per_capita
FROM emission_start es
JOIN emission_end ee ON es.country = ee.country
JOIN country c ON es.country = c.country
ORDER BY change_per_capita ASC  
LIMIT 10;


--  What is the global share (%) of emissions by country?

SELECT c.country,
       SUM(e.total_emission) AS country_emissions,
       (SUM(e.total_emission) * 100.0 / 
        (SELECT SUM(total_emission) FROM emission)) AS emission_share_percent
FROM emission e
JOIN country c ON e.country = c.country
GROUP BY c.country
ORDER BY emission_share_percent DESC;

-- What is the global average GDP, emission, and population by year?

SELECT g.year,
       AVG(g.gdp) AS avg_gdp,
       AVG(e.total_emission) AS avg_emission,
       AVG(p.population) AS avg_population
FROM gdp g
JOIN emission e ON g.country = e.country AND g.year = e.year
JOIN population p ON g.country = p.country AND g.year = p.year
GROUP BY g.year
ORDER BY g.year;


-- This analysis explores the relationship between energy use, economic growth, population, and emissions across countries. 
-- The results show that while global emissions continue to rise, efficiency gains and renewable adoption have helped some economies reduce their per-capita and GDP-relative emissions. 
-- Major economies remain the largest consumers of energy, but their trends reveal diverging paths: some are decoupling growth from emissions, while others still rely heavily on fossil fuels to fuel expansion.

