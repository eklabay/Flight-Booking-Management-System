
-- =====================================================
-- FLIGHT BOOKING MANAGEMENT SYSTEM
-- DBMS DEMONSTRATION / QUICK REFERENCE QUERIES
-- =====================================================


-- 1. SELECT THE PROJECT DATABASE
USE FlightBookingDB;

SELECT DATABASE();


-- 2. SHOW ALL TABLES AND VIEWS
SHOW FULL TABLES;


-- 3. SHOW ALL TRIGGERS
SHOW TRIGGERS;


-- 4. SHOW ALL TABLE STRUCTURES
DESC Airport;
DESC Flight;
DESC Passenger;
DESC Booking;
DESC Payment;
DESC Booking_Audit;


-- 5. DISPLAY ALL TABLE RECORDS
SELECT * FROM Airport;

SELECT * FROM Flight;

SELECT * FROM Passenger;

SELECT * FROM Booking;

SELECT * FROM Payment;

SELECT * FROM Booking_Audit;


-- 6. DISPLAY FLIGHTS WITH AIRPORT DETAILS (JOIN)
SELECT
    F.flight_id,
    F.airline,
    F.flight_number,
    A1.city AS departure_city,
    A2.city AS arrival_city,
    F.departure_time,
    F.arrival_time,
    F.ticket_price,
    F.total_seats
FROM Flight F
JOIN Airport A1
    ON F.departure_airport = A1.airport_id
JOIN Airport A2
    ON F.arrival_airport = A2.airport_id;


-- 7. DISPLAY BOOKINGS WITH PASSENGER DETAILS (JOIN)
SELECT
    B.booking_id,
    P.full_name,
    P.email,
    B.flight_id,
    B.seats_booked,
    B.total_amount,
    B.booking_status
FROM Booking B
JOIN Passenger P
    ON B.passenger_id = P.passenger_id;


-- 8. DISPLAY COMPLETE BOOKING DETAILS
SELECT * FROM Booking_Details_View;


-- 9. DISPLAY FLIGHT DETAILS USING VIEW
SELECT * FROM Flight_Details_View;


-- 10. COUNT BOOKINGS FOR EACH FLIGHT
SELECT
    flight_id,
    COUNT(*) AS total_bookings
FROM Booking
GROUP BY flight_id;


-- 11. CALCULATE CONFIRMED BOOKING REVENUE
SELECT
    SUM(total_amount) AS total_revenue
FROM Booking
WHERE booking_status = 'CONFIRMED';


-- 12. FIND FLIGHTS THAT HAVE NEVER BEEN BOOKED
SELECT *
FROM Flight
WHERE flight_id NOT IN (
    SELECT flight_id
    FROM Booking
);


-- 13. FIND FLIGHTS ABOVE AVERAGE TICKET PRICE
SELECT *
FROM Flight
WHERE ticket_price > (
    SELECT AVG(ticket_price)
    FROM Flight
);


-- 14. FIND PASSENGERS WITH MORE THAN ONE BOOKING
SELECT
    passenger_id,
    COUNT(*) AS booking_count
FROM Booking
GROUP BY passenger_id
HAVING COUNT(*) > 1;


-- 15. DISPLAY PAYMENT DETAILS WITH BOOKING ID
SELECT
    P.payment_id,
    P.booking_id,
    P.payment_amount,
    P.payment_method,
    P.payment_status
FROM Payment P
JOIN Booking B
    ON P.booking_id = B.booking_id;


-- 16. DISPLAY BOOKINGS BY STATUS
SELECT *
FROM Booking
ORDER BY booking_status;


-- 17. DISPLAY AUDIT HISTORY
SELECT *
FROM Booking_Audit
ORDER BY action_time DESC;


-- 18. SHOW FOREIGN KEY RELATIONSHIPS
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'FlightBookingDB'
AND REFERENCED_TABLE_NAME IS NOT NULL;


-- 19. SHOW CREATE TABLE STATEMENTS
SHOW CREATE TABLE Airport;
SHOW CREATE TABLE Flight;
SHOW CREATE TABLE Passenger;
SHOW CREATE TABLE Booking;
SHOW CREATE TABLE Payment;
SHOW CREATE TABLE Booking_Audit;


-- 20. SHOW CREATE VIEW STATEMENTS
SHOW CREATE VIEW Flight_Details_View;
SHOW CREATE VIEW Booking_Details_View;


-- 21. SHOW MAXIMUM TICKET PRICE
SELECT MAX(ticket_price) AS maximum_ticket_price
FROM Flight;


-- 22. SHOW TOTAL NUMBER OF RECORDS IN EACH MAIN TABLE
SELECT 'Airport' AS table_name, COUNT(*) AS total_records FROM Airport
UNION ALL
SELECT 'Flight', COUNT(*) FROM Flight
UNION ALL
SELECT 'Passenger', COUNT(*) FROM Passenger
UNION ALL
SELECT 'Booking', COUNT(*) FROM Booking
UNION ALL
SELECT 'Payment', COUNT(*) FROM Payment;
