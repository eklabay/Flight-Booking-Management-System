
-- =========================================================
-- FLIGHT BOOKING MANAGEMENT SYSTEM
-- ORIGINAL DATABASE CREATION SCRIPT
-- =========================================================

-- 1. SELECT DATABASE
USE FlightBookingDB;


-- 2. CREATE AIRPORT TABLE
CREATE TABLE Airport (
    airport_id INT AUTO_INCREMENT PRIMARY KEY,
    airport_code VARCHAR(10) UNIQUE NOT NULL,
    airport_name VARCHAR(100) NOT NULL,
    city VARCHAR(50) NOT NULL
);


-- 3. CREATE FLIGHT TABLE
CREATE TABLE Flight (
    flight_id INT AUTO_INCREMENT PRIMARY KEY,
    airline VARCHAR(100) NOT NULL,
    flight_number VARCHAR(20) NOT NULL,
    departure_airport INT NOT NULL,
    arrival_airport INT NOT NULL,
    departure_time DATETIME NOT NULL,
    arrival_time DATETIME NOT NULL,
    ticket_price DECIMAL(10,2) NOT NULL,
    total_seats INT NOT NULL,

    FOREIGN KEY (departure_airport)
        REFERENCES Airport(airport_id),

    FOREIGN KEY (arrival_airport)
        REFERENCES Airport(airport_id)
);


-- 4. CREATE PASSENGER TABLE
CREATE TABLE Passenger (
    passenger_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(15) NOT NULL
);


-- 5. CREATE BOOKING TABLE
CREATE TABLE Booking (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    passenger_id INT NOT NULL,
    flight_id INT NOT NULL,
    booking_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    seats_booked INT NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    booking_status VARCHAR(20) DEFAULT 'CONFIRMED',

    FOREIGN KEY (passenger_id)
        REFERENCES Passenger(passenger_id),

    FOREIGN KEY (flight_id)
        REFERENCES Flight(flight_id)
);


-- 6. CREATE PAYMENT TABLE
CREATE TABLE Payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    payment_amount DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(20) DEFAULT 'SUCCESS',

    FOREIGN KEY (booking_id)
        REFERENCES Booking(booking_id)
);


-- 7. INSERT AIRPORT RECORDS
INSERT INTO Airport
(airport_code, airport_name, city)
VALUES
('BLR', 'Kempegowda International Airport', 'Bangalore'),
('DEL', 'Indira Gandhi International Airport', 'Delhi'),
('BOM', 'Chhatrapati Shivaji Maharaj International Airport', 'Mumbai'),
('MAA', 'Chennai International Airport', 'Chennai'),
('HYD', 'Rajiv Gandhi International Airport', 'Hyderabad'),
('CCU', 'Netaji Subhas Chandra Bose International Airport', 'Kolkata');


-- 8. INSERT FLIGHT RECORDS
INSERT INTO Flight
(airline, flight_number, departure_airport, arrival_airport,
 departure_time, arrival_time, ticket_price, total_seats)
VALUES
('IndiGo', '6E101', 1, 2, '2026-12-20 06:00:00', '2026-12-20 08:45:00', 4500, 120),
('Air India', 'AI202', 2, 3, '2026-12-20 10:00:00', '2026-12-20 12:15:00', 5200, 100),
('Vistara', 'UK303', 1, 3, '2026-12-21 09:00:00', '2026-12-21 11:30:00', 4800, 90),
('IndiGo', '6E404', 3, 4, '2026-12-21 14:00:00', '2026-12-21 16:00:00', 3900, 110),
('Air India', 'AI505', 4, 5, '2026-12-22 07:30:00', '2026-12-22 09:00:00', 3500, 100),
('IndiGo', '6E606', 5, 6, '2026-12-22 13:00:00', '2026-12-22 15:30:00', 4100, 100);


-- 9. VERIFY DATABASE TABLES
SHOW TABLES;


-- 10. VERIFY AIRPORT RECORDS
SELECT * FROM Airport;


-- 11. VERIFY FLIGHT RECORDS
SELECT * FROM Flight;


-- 12. VERIFY FLIGHTS WITH AIRPORT DETAILS
SELECT
    F.flight_number,
    F.airline,
    A1.city AS departure_city,
    A2.city AS arrival_city,
    F.ticket_price
FROM Flight F
JOIN Airport A1
    ON F.departure_airport = A1.airport_id
JOIN Airport A2
    ON F.arrival_airport = A2.airport_id;


-- 13. VERIFY PASSENGER, BOOKING AND PAYMENT TABLES
SELECT * FROM Passenger;

SELECT * FROM Booking;

SELECT * FROM Payment;


-- =========================================================
-- END OF ORIGINAL DATABASE CREATION SCRIPT
-- =========================================================
