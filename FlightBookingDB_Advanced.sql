
-- =========================================================
-- PROJECT : FLIGHT BOOKING MANAGEMENT SYSTEM
-- DATABASE: FlightBookingDB
-- PURPOSE : Advanced DBMS Queries, Views and Triggers
-- =========================================================

USE FlightBookingDB;

-- =========================================================
-- SECTION 1: IMPORTANT DBMS QUERIES
-- =========================================================

-- 1. Display all airports
SELECT * FROM Airport;


-- 2. Display all flights with airport names
SELECT
    f.flight_id,
    f.airline,
    f.flight_number,
    a1.city AS departure_city,
    a2.city AS arrival_city,
    f.departure_time,
    f.arrival_time,
    f.ticket_price,
    f.total_seats
FROM Flight f
JOIN Airport a1
    ON f.departure_airport = a1.airport_id
JOIN Airport a2
    ON f.arrival_airport = a2.airport_id;


-- 3. Display all passengers
SELECT * FROM Passenger;


-- 4. Display bookings with passenger details
SELECT
    b.booking_id,
    p.full_name,
    p.email,
    b.booking_date,
    b.seats_booked,
    b.total_amount,
    b.booking_status
FROM Booking b
JOIN Passenger p
    ON b.passenger_id = p.passenger_id;


-- 5. Display complete booking and flight details
SELECT
    b.booking_id,
    p.full_name,
    f.airline,
    f.flight_number,
    a1.city AS departure_city,
    a2.city AS arrival_city,
    b.seats_booked,
    b.total_amount,
    b.booking_status
FROM Booking b
JOIN Passenger p
    ON b.passenger_id = p.passenger_id
JOIN Flight f
    ON b.flight_id = f.flight_id
JOIN Airport a1
    ON f.departure_airport = a1.airport_id
JOIN Airport a2
    ON f.arrival_airport = a2.airport_id;


-- 6. Find flights between two cities
SELECT
    f.flight_number,
    f.airline,
    a1.city AS departure_city,
    a2.city AS arrival_city,
    f.ticket_price
FROM Flight f
JOIN Airport a1
    ON f.departure_airport = a1.airport_id
JOIN Airport a2
    ON f.arrival_airport = a2.airport_id
WHERE a1.city = 'Bangalore'
  AND a2.city = 'Delhi';


-- 7. Count the total bookings for each flight
SELECT
    f.flight_number,
    f.airline,
    COUNT(b.booking_id) AS total_bookings
FROM Flight f
LEFT JOIN Booking b
    ON f.flight_id = b.flight_id
GROUP BY f.flight_id, f.flight_number, f.airline;


-- 8. Calculate total confirmed booking revenue
SELECT
    SUM(total_amount) AS total_revenue
FROM Booking
WHERE booking_status = 'CONFIRMED';


-- 9. Find passengers who have made more than one booking
SELECT
    p.passenger_id,
    p.full_name,
    COUNT(b.booking_id) AS booking_count
FROM Passenger p
JOIN Booking b
    ON p.passenger_id = b.passenger_id
GROUP BY p.passenger_id, p.full_name
HAVING COUNT(b.booking_id) > 1;


-- 10. Find flights priced above the average ticket price
SELECT
    flight_number,
    airline,
    ticket_price
FROM Flight
WHERE ticket_price > (
    SELECT AVG(ticket_price)
    FROM Flight
);


-- 11. Find flights that have never been booked
SELECT
    flight_id,
    flight_number,
    airline
FROM Flight
WHERE flight_id NOT IN (
    SELECT flight_id
    FROM Booking
);


-- 12. Find the most expensive flight
SELECT
    flight_number,
    airline,
    ticket_price
FROM Flight
WHERE ticket_price = (
    SELECT MAX(ticket_price)
    FROM Flight
);


-- 13. Display payment details with booking information
SELECT
    p.payment_id,
    b.booking_id,
    p.payment_date,
    p.payment_amount,
    p.payment_method,
    p.payment_status
FROM Payment p
JOIN Booking b
    ON p.booking_id = b.booking_id;


-- 14. Count bookings according to their status
SELECT
    booking_status,
    COUNT(*) AS total
FROM Booking
GROUP BY booking_status;


-- 15. Find the total number of passengers booked on each flight
SELECT
    f.flight_number,
    SUM(
        CASE
            WHEN b.booking_status = 'CONFIRMED'
            THEN b.seats_booked
            ELSE 0
        END
    ) AS confirmed_seats
FROM Flight f
LEFT JOIN Booking b
    ON f.flight_id = b.flight_id
GROUP BY f.flight_id, f.flight_number;


-- =========================================================
-- SECTION 2: DATABASE VIEWS
-- =========================================================

-- View 1: Flight details with airport names

CREATE OR REPLACE VIEW Flight_Details_View AS
SELECT
    f.flight_id,
    f.airline,
    f.flight_number,
    a1.city AS departure_city,
    a2.city AS arrival_city,
    f.departure_time,
    f.arrival_time,
    f.ticket_price,
    f.total_seats
FROM Flight f
JOIN Airport a1
    ON f.departure_airport = a1.airport_id
JOIN Airport a2
    ON f.arrival_airport = a2.airport_id;


-- View 2: Booking details with passenger names

CREATE OR REPLACE VIEW Booking_Details_View AS
SELECT
    b.booking_id,
    p.full_name,
    p.email,
    f.flight_number,
    f.airline,
    b.booking_date,
    b.seats_booked,
    b.total_amount,
    b.booking_status
FROM Booking b
JOIN Passenger p
    ON b.passenger_id = p.passenger_id
JOIN Flight f
    ON b.flight_id = f.flight_id;


-- Display the views
SELECT * FROM Flight_Details_View;
SELECT * FROM Booking_Details_View;


-- =========================================================
-- SECTION 3: BOOKING AUDIT TABLE
-- =========================================================

CREATE TABLE IF NOT EXISTS Booking_Audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    action_type VARCHAR(30) NOT NULL,
    old_status VARCHAR(30),
    new_status VARCHAR(30),
    action_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- =========================================================
-- SECTION 4: TRIGGERS
-- =========================================================

-- Trigger 1:
-- Prevents confirmed bookings from exceeding flight capacity.
-- It checks existing confirmed seats before a new booking.

DROP TRIGGER IF EXISTS Check_Seat_Availability;

DELIMITER //

CREATE TRIGGER Check_Seat_Availability
BEFORE INSERT ON Booking
FOR EACH ROW
BEGIN
    DECLARE available_capacity INT;
    DECLARE already_booked INT DEFAULT 0;

    SELECT total_seats
    INTO available_capacity
    FROM Flight
    WHERE flight_id = NEW.flight_id;

    SELECT COALESCE(SUM(seats_booked), 0)
    INTO already_booked
    FROM Booking
    WHERE flight_id = NEW.flight_id
      AND booking_status = 'CONFIRMED';

    IF NEW.booking_status = 'CONFIRMED'
       AND already_booked + NEW.seats_booked > available_capacity
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Not enough seats available';
    END IF;
END //

DELIMITER ;


-- Trigger 2:
-- Records newly created bookings in the audit table.

DROP TRIGGER IF EXISTS Log_New_Booking;

DELIMITER //

CREATE TRIGGER Log_New_Booking
AFTER INSERT ON Booking
FOR EACH ROW
BEGIN
    INSERT INTO Booking_Audit
    (
        booking_id,
        action_type,
        old_status,
        new_status
    )
    VALUES
    (
        NEW.booking_id,
        'BOOKING CREATED',
        NULL,
        NEW.booking_status
    );
END //

DELIMITER ;


-- Trigger 3:
-- Records booking status changes, including cancellations.

DROP TRIGGER IF EXISTS Log_Booking_Status_Change;

DELIMITER //

CREATE TRIGGER Log_Booking_Status_Change
AFTER UPDATE ON Booking
FOR EACH ROW
BEGIN
    IF OLD.booking_status <> NEW.booking_status THEN
        INSERT INTO Booking_Audit
        (
            booking_id,
            action_type,
            old_status,
            new_status
        )
        VALUES
        (
            NEW.booking_id,
            'STATUS UPDATED',
            OLD.booking_status,
            NEW.booking_status
        );
    END IF;
END //

DELIMITER ;


-- =========================================================
-- SECTION 5: TRIGGER VERIFICATION
-- =========================================================

-- View all booking audit records
SELECT * FROM Booking_Audit;

-- Check whether the three triggers exist
SHOW TRIGGERS;

-- =========================================================
-- END OF ADVANCED DBMS SQL SCRIPT
-- =========================================================
