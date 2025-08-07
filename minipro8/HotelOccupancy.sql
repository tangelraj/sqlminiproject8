-- Guests Table
CREATE TABLE guests (
    guest_id INT PRIMARY KEY,
    full_name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20)
);

-- Rooms Table
CREATE TABLE rooms (
    room_id INT PRIMARY KEY,
    room_type VARCHAR(50),
    rate_per_night DECIMAL(10, 2),
    occupancy INT
);

-- Bookings Table
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    guest_id INT,
    room_id INT,
    check_in DATE,
    check_out DATE,
    FOREIGN KEY (guest_id) REFERENCES guests(guest_id),
    FOREIGN KEY (room_id) REFERENCES rooms(room_id)
);

-- Services Table
CREATE TABLE services (
    service_id INT PRIMARY KEY,
    booking_id INT,
    service_name VARCHAR(100),
    cost DECIMAL(10, 2),
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
);
-- Dim Guest
CREATE TABLE dim_guest (
    guest_key INT PRIMARY KEY,
    full_name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20)
);

-- Dim Room Type
CREATE TABLE dim_room_type (
    room_type_key INT PRIMARY KEY,
    room_type VARCHAR(50)
);

-- Dim Date
CREATE TABLE dim_date (
    date_key INT PRIMARY KEY,
    full_date DATE,
    day INT,
    month INT,
    year INT,
    season VARCHAR(20)
);
-- Fact Bookings
CREATE TABLE fact_bookings (
    booking_key INT PRIMARY KEY,
    guest_key INT,
    room_type_key INT,
    date_key INT,
    stay_duration INT,
    room_revenue DECIMAL(10,2),
    service_revenue DECIMAL(10,2),
    total_revenue DECIMAL(10,2),
    FOREIGN KEY (guest_key) REFERENCES dim_guest(guest_key),
    FOREIGN KEY (room_type_key) REFERENCES dim_room_type(room_type_key),
    FOREIGN KEY (date_key) REFERENCES dim_date(date_key)
);
-- Insert into dim_guest
INSERT INTO dim_guest (guest_key, full_name, email, phone)
SELECT DISTINCT guest_id, full_name, email, phone FROM guests;

-- Insert into dim_room_type
INSERT INTO dim_room_type (room_type_key, room_type)
SELECT DISTINCT room_id, room_type FROM rooms;

-- Insert into dim_date
INSERT INTO dim_date (date_key, full_date, day, month, year, season)
SELECT DISTINCT
    EXTRACT(YEAR FROM check_in) * 10000 + EXTRACT(MONTH FROM check_in) * 100 + EXTRACT(DAY FROM check_in) AS date_key,
    check_in AS full_date,
    EXTRACT(DAY FROM check_in),
    EXTRACT(MONTH FROM check_in),
    EXTRACT(YEAR FROM check_in),
    CASE
        WHEN EXTRACT(MONTH FROM check_in) BETWEEN 3 AND 5 THEN 'Spring'
        WHEN EXTRACT(MONTH FROM check_in) BETWEEN 6 AND 8 THEN 'Summer'
        WHEN EXTRACT(MONTH FROM check_in) BETWEEN 9 AND 11 THEN 'Fall'
        ELSE 'Winter'
    END AS season
FROM bookings;

-- Insert into fact_bookings
INSERT INTO fact_bookings (
    booking_key, guest_key, room_type_key, date_key,
    stay_duration, room_revenue, service_revenue, total_revenue
)
SELECT
    b.booking_id AS booking_key,
    b.guest_id AS guest_key,
    r.room_id AS room_type_key,
    EXTRACT(YEAR FROM b.check_in) * 10000 + EXTRACT(MONTH FROM b.check_in) * 100 + EXTRACT(DAY FROM b.check_in) AS date_key,
    DATEDIFF(b.check_out, b.check_in) AS stay_duration,
    DATEDIFF(b.check_out, b.check_in) * r.rate_per_night AS room_revenue,
    COALESCE(SUM(s.cost), 0) AS service_revenue,
    DATEDIFF(b.check_out, b.check_in) * r.rate_per_night + COALESCE(SUM(s.cost), 0) AS total_revenue
FROM bookings b
JOIN rooms r ON b.room_id = r.room_id
LEFT JOIN services s ON b.booking_id = s.booking_id
GROUP BY b.booking_id, b.guest_id, r.room_id, b.check_in, b.check_out, r.rate_per_night;
SELECT d.season, COUNT(*) AS total_bookings, SUM(fb.stay_duration) AS total_nights
FROM fact_bookings fb
JOIN dim_date d ON fb.date_key = d.date_key
GROUP BY d.season;
SELECT rt.room_type, 
       COUNT(*) AS bookings,
       SUM(fb.room_revenue) AS total_room_revenue,
       SUM(fb.service_revenue) AS total_service_revenue,
       SUM(fb.total_revenue) AS total_revenue
FROM fact_bookings fb
JOIN dim_room_type rt ON fb.room_type_key = rt.room_type_key
GROUP BY rt.room_type
ORDER BY total_revenue DESC;
SELECT d.season,
       ROUND(SUM(fb.total_revenue) / NULLIF(SUM(fb.stay_duration), 0), 2) AS avg_revenue_per_night
FROM fact_bookings fb
JOIN dim_date d ON fb.date_key = d.date_key
GROUP BY d.season
ORDER BY avg_revenue_per_night DESC;
