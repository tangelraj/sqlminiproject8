-- Drop if exists
DROP TABLE IF EXISTS bookings, flights, customers;

-- Customers Table
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    full_name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20)
);

-- Flights Table
CREATE TABLE flights (
    flight_id INT PRIMARY KEY,
    flight_number VARCHAR(10),
    departure_time DATETIME,
    arrival_time DATETIME,
    origin VARCHAR(50),
    destination VARCHAR(50),
    carrier VARCHAR(50),
    scheduled_departure DATETIME,
    scheduled_arrival DATETIME
);

-- Bookings Table
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    flight_id INT,
    booking_date DATETIME,
    seat_number VARCHAR(10),
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (flight_id) REFERENCES flights(flight_id)
);
-- Drop if exists
DROP TABLE IF EXISTS fact_flights, dim_route, dim_aircraft;

-- Dim Route
CREATE TABLE dim_route (
    route_id INT PRIMARY KEY,
    origin VARCHAR(50),
    destination VARCHAR(50)
);

-- Dim Aircraft
CREATE TABLE dim_aircraft (
    aircraft_id INT PRIMARY KEY,
    carrier VARCHAR(50),
    flight_number VARCHAR(10)
);

-- Fact Flights
CREATE TABLE fact_flights (
    fact_id INT PRIMARY KEY,
    route_id INT,
    aircraft_id INT,
    actual_departure DATETIME,
    actual_arrival DATETIME,
    scheduled_departure DATETIME,
    scheduled_arrival DATETIME,
    delay_minutes INT,
    flight_duration_minutes INT,
    FOREIGN KEY (route_id) REFERENCES dim_route(route_id),
    FOREIGN KEY (aircraft_id) REFERENCES dim_aircraft(aircraft_id)
);
-- Sample insert into dim_route
INSERT INTO dim_route (route_id, origin, destination)
SELECT DISTINCT ROW_NUMBER() OVER (), origin, destination FROM flights;

-- Sample insert into dim_aircraft
INSERT INTO dim_aircraft (aircraft_id, carrier, flight_number)
SELECT DISTINCT ROW_NUMBER() OVER (), carrier, flight_number FROM flights;

-- Insert into fact_flights with delay and duration
INSERT INTO fact_flights (
    fact_id, route_id, aircraft_id,
    actual_departure, actual_arrival,
    scheduled_departure, scheduled_arrival,
    delay_minutes, flight_duration_minutes
)
SELECT
    ROW_NUMBER() OVER (),
    -- Route ID
    (SELECT route_id FROM dim_route r
     WHERE r.origin = f.origin AND r.destination = f.destination),
    -- Aircraft ID
    (SELECT aircraft_id FROM dim_aircraft a
     WHERE a.flight_number = f.flight_number AND a.carrier = f.carrier),
    f.departure_time,
    f.arrival_time,
    f.scheduled_departure,
    f.scheduled_arrival,
    TIMESTAMPDIFF(MINUTE, f.scheduled_departure, f.departure_time),
    TIMESTAMPDIFF(MINUTE, f.departure_time, f.arrival_time)
FROM flights f;
SELECT
    r.origin,
    r.destination,
    AVG(ff.delay_minutes) AS avg_delay_minutes
FROM fact_flights ff
JOIN dim_route r ON ff.route_id = r.route_id
GROUP BY r.origin, r.destination
ORDER BY avg_delay_minutes DESC;
SELECT
    a.carrier,
    AVG(ff.delay_minutes) AS avg_delay
FROM fact_flights ff
JOIN dim_aircraft a ON ff.aircraft_id = a.aircraft_id
GROUP BY a.carrier
ORDER BY avg_delay ASC;  -- Lowest delay is better
