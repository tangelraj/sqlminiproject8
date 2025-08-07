-- Customers Table
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(15),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Theaters Table
CREATE TABLE theaters (
    theater_id INT PRIMARY KEY,
    name VARCHAR(100),
    city VARCHAR(50),
    capacity INT
);

-- Movies Table
CREATE TABLE movies (
    movie_id INT PRIMARY KEY,
    title VARCHAR(100),
    genre VARCHAR(50),
    language VARCHAR(30),
    duration_minutes INT,
    release_date DATE
);

-- Shows Table
CREATE TABLE shows (
    show_id INT PRIMARY KEY,
    movie_id INT,
    theater_id INT,
    show_time TIMESTAMP,
    ticket_price DECIMAL(10,2),
    currency VARCHAR(10),
    FOREIGN KEY (movie_id) REFERENCES movies(movie_id),
    FOREIGN KEY (theater_id) REFERENCES theaters(theater_id)
);

-- Bookings Table
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    show_id INT,
    num_tickets INT,
    booking_time TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (show_id) REFERENCES shows(show_id)
);
CREATE TABLE fact_bookings (
    booking_id INT PRIMARY KEY,
    movie_id INT,
    customer_id INT,
    theater_id INT,
    show_time_id INT,
    tickets_sold INT,
    total_revenue_usd DECIMAL(10,2),
    FOREIGN KEY (movie_id) REFERENCES dim_movie(movie_id),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (theater_id) REFERENCES dim_theater(theater_id),
    FOREIGN KEY (show_time_id) REFERENCES dim_time(time_id)
);
-- Movie Dimension
CREATE TABLE dim_movie (
    movie_id INT PRIMARY KEY,
    title VARCHAR(100),
    genre VARCHAR(50),
    language VARCHAR(30),
    release_year INT
);

-- Customer Dimension
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(15)
);

-- Theater Dimension
CREATE TABLE dim_theater (
    theater_id INT PRIMARY KEY,
    name VARCHAR(100),
    city VARCHAR(50),
    capacity INT
);

-- Time Dimension
CREATE TABLE dim_time (
    time_id INT PRIMARY KEY,
    full_timestamp TIMESTAMP,
    date DATE,
    day_of_week VARCHAR(10),
    month INT,
    year INT,
    hour INT
);
-- Insert distinct show times into dim_time
INSERT INTO dim_time (time_id, full_timestamp, date, day_of_week, month, year, hour)
SELECT DISTINCT
    EXTRACT(EPOCH FROM show_time)::INT AS time_id,
    show_time,
    DATE(show_time),
    TO_CHAR(show_time, 'Day'),
    EXTRACT(MONTH FROM show_time),
    EXTRACT(YEAR FROM show_time),
    EXTRACT(HOUR FROM show_time)
FROM shows;
-- Exchange Rates Table (for simplicity)
CREATE TABLE exchange_rates (
    currency VARCHAR(10),
    rate_to_usd DECIMAL(10,4)
);

-- ETL to convert ticket price to USD and populate fact_bookings
INSERT INTO fact_bookings (booking_id, movie_id, customer_id, theater_id, show_time_id, tickets_sold, total_revenue_usd)
SELECT
    b.booking_id,
    s.movie_id,
    b.customer_id,
    s.theater_id,
    b.num_tickets,
    b.num_tickets * s.ticket_price * er.rate_to_usd
FROM bookings b
JOIN shows s ON b.show_id = s.show_id
JOIN exchange_rates er ON s.currency = er.currency;

SELECT 
    dm.genre,
    dt.month,
    dt.year,
    SUM(fb.tickets_sold) AS tickets_sold
FROM fact_bookings fb
JOIN dim_movie dm ON fb.movie_id = dm.movie_id
JOIN dim_time dt ON fb.show_time_id = dt.time_id
GROUP BY dm.genre, dt.month, dt.year
ORDER BY dt.year, dt.month;
