-- DRIVERS
CREATE TABLE drivers (
    driver_id INT PRIMARY KEY,
    name VARCHAR(100),
    license_number VARCHAR(50),
    hire_date DATE
);

-- VEHICLES
CREATE TABLE vehicles (
    vehicle_id INT PRIMARY KEY,
    registration_no VARCHAR(50),
    model VARCHAR(50),
    fuel_type VARCHAR(20),
    capacity INT
);

-- ROUTES
CREATE TABLE routes (
    route_id INT PRIMARY KEY,
    origin VARCHAR(100),
    destination VARCHAR(100),
    distance_km DECIMAL(10,2)
);

-- DELIVERIES
CREATE TABLE deliveries (
    delivery_id INT PRIMARY KEY,
    driver_id INT,
    vehicle_id INT,
    route_id INT,
    start_time TIMESTAMP,
    end_time TIMESTAMP,
    fuel_used_litres DECIMAL(10,2),
    gps_start_lat DECIMAL(10,6),
    gps_start_lon DECIMAL(10,6),
    gps_end_lat DECIMAL(10,6),
    gps_end_lon DECIMAL(10,6),
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (vehicle_id) REFERENCES vehicles(vehicle_id),
    FOREIGN KEY (route_id) REFERENCES routes(route_id)
);
-- DIM_DRIVER
CREATE TABLE dim_driver (
    driver_key INT PRIMARY KEY,
    driver_id INT,
    name VARCHAR(100),
    hire_date DATE
);

-- DIM_VEHICLE
CREATE TABLE dim_vehicle (
    vehicle_key INT PRIMARY KEY,
    vehicle_id INT,
    model VARCHAR(50),
    fuel_type VARCHAR(20),
    capacity INT
);

-- DIM_ROUTE
CREATE TABLE dim_route (
    route_key INT PRIMARY KEY,
    route_id INT,
    origin VARCHAR(100),
    destination VARCHAR(100),
    distance_km DECIMAL(10,2)
);

-- DIM_TIME
CREATE TABLE dim_time (
    time_key INT PRIMARY KEY,
    date DATE,
    day INT,
    month INT,
    year INT,
    weekday VARCHAR(20)
);

-- FACT_DELIVERY
CREATE TABLE fact_delivery (
    delivery_key INT PRIMARY KEY,
    driver_key INT,
    vehicle_key INT,
    route_key INT,
    time_key INT,
    delivery_duration_minutes INT,
    fuel_used_litres DECIMAL(10,2),
    gps_cleaned_start TEXT,
    gps_cleaned_end TEXT,
    FOREIGN KEY (driver_key) REFERENCES dim_driver(driver_key),
    FOREIGN KEY (vehicle_key) REFERENCES dim_vehicle(vehicle_key),
    FOREIGN KEY (route_key) REFERENCES dim_route(route_key),
    FOREIGN KEY (time_key) REFERENCES dim_time(time_key)
);
-- STEP 1: Clean and extract GPS data, timestamps, duration
INSERT INTO fact_delivery (
    delivery_key, driver_key, vehicle_key, route_key, time_key,
    delivery_duration_minutes, fuel_used_litres, gps_cleaned_start, gps_cleaned_end
)
SELECT
    d.delivery_id,
    dd.driver_key,
    dv.vehicle_key,
    dr.route_key,
    dt.time_key,
    d.fuel_used_litres,
    CONCAT(d.gps_start_lat, ',', d.gps_start_lon),
    CONCAT(d.gps_end_lat, ',', d.gps_end_lon)
FROM deliveries d
JOIN dim_driver dd ON dd.driver_id = d.driver_id
JOIN dim_vehicle dv ON dv.vehicle_id = d.vehicle_id
JOIN dim_route dr ON dr.route_id = d.route_id
JOIN dim_time dt ON dt.date = DATE(d.start_time);
SELECT
    fd.delivery_key,
    dr.origin,
    dr.destination,
    fd.fuel_used_litres,
    fd.delivery_duration_minutes
FROM fact_delivery fd
JOIN dim_route dr ON fd.route_key = dr.route_key
ORDER BY fd.fuel_used_litres DESC;
SELECT
    dd.name AS driver_name,
    dt.month,
    dt.year,
    COUNT(fd.delivery_key) AS total_deliveries,
    SUM(fd.fuel_used_litres) AS total_fuel,
    AVG(fd.delivery_duration_minutes) AS avg_duration
FROM fact_delivery fd
JOIN dim_driver dd ON fd.driver_key = dd.driver_key
JOIN dim_time dt ON fd.time_key = dt.time_key
GROUP BY dd.name, dt.month, dt.year
ORDER BY dd.name, dt.year, dt.month;
SELECT
    dr.origin,
    dr.destination,
    COUNT(fd.delivery_key) AS total_trips,
    AVG(fd.fuel_used_litres) AS avg_fuel,
    AVG(fd.delivery_duration_minutes) AS avg_time
FROM fact_delivery fd
JOIN dim_route dr ON fd.route_key = dr.route_key
GROUP BY dr.origin, dr.destination
ORDER BY avg_time ASC;
