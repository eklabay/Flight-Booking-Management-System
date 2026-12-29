
from flask import Flask, render_template, request, jsonify
from database import get_connection
from datetime import datetime

app = Flask(__name__)


@app.route("/")
def home():
    return render_template("index.html")


# SEARCH FLIGHTS
@app.route("/search", methods=["POST"])
def search_flights():
    data = request.get_json()

    source = data.get("source")
    destination = data.get("destination")
    date = data.get("date")
    passengers = int(data.get("passengers", 1))

    if not source or not destination or not date:
        return jsonify({"error": "Please fill all search fields."}), 400

    if source == destination:
        return jsonify({"error": "Departure and destination cannot be the same."}), 400

    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        query = """
            SELECT
                f.flight_id, f.airline, f.flight_number,
                a1.city AS departure_city,
                a2.city AS arrival_city,
                f.departure_time, f.arrival_time,
                f.ticket_price, f.total_seats
            FROM Flight f
            JOIN Airport a1 ON f.departure_airport = a1.airport_id
            JOIN Airport a2 ON f.arrival_airport = a2.airport_id
            WHERE a1.city = %s
              AND a2.city = %s
              AND DATE(f.departure_time) = %s
              AND f.total_seats >= %s
            ORDER BY f.ticket_price
        """

        cursor.execute(query, (source, destination, date, passengers))
        flights = cursor.fetchall()

        return jsonify({"flights": flights})

    except Exception as e:
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# BOOK FLIGHT
@app.route("/book", methods=["POST"])
def book_flight():
    data = request.get_json()

    flight_id = data.get("flight_id")
    name = data.get("name", "").strip()
    email = data.get("email", "").strip()
    phone = data.get("phone", "").strip()

    try:
        seats = int(data.get("seats", 1))
    except (TypeError, ValueError):
        return jsonify({"error": "Invalid seat count."}), 400

    if not flight_id or not name or not email or not phone:
        return jsonify({"error": "Please fill all passenger details."}), 400

    if seats < 1 or seats > 5:
        return jsonify({"error": "You can book between 1 and 5 seats."}), 400

    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute("""
            SELECT f.ticket_price, f.total_seats,
                   COALESCE(SUM(
                       CASE WHEN b.booking_status = 'CONFIRMED'
                       THEN b.seats_booked ELSE 0 END
                   ), 0) AS booked_seats
            FROM Flight f
            LEFT JOIN Booking b ON f.flight_id = b.flight_id
            WHERE f.flight_id = %s
            GROUP BY f.flight_id
            FOR UPDATE
        """, (flight_id,))

        flight = cursor.fetchone()

        if not flight:
            return jsonify({"error": "Flight not found."}), 404

        available = flight["total_seats"] - flight["booked_seats"]

        if available < seats:
            return jsonify({"error": "Not enough seats available."}), 400

        cursor.execute(
            "SELECT passenger_id FROM Passenger WHERE email = %s",
            (email,)
        )
        passenger = cursor.fetchone()

        if passenger:
            passenger_id = passenger["passenger_id"]
        else:
            cursor.execute("""
                INSERT INTO Passenger (full_name, email, phone)
                VALUES (%s, %s, %s)
            """, (name, email, phone))
            passenger_id = cursor.lastrowid

        total_amount = float(flight["ticket_price"]) * seats

        cursor.execute("""
            INSERT INTO Booking
            (passenger_id, flight_id, seats_booked, total_amount, booking_status)
            VALUES (%s, %s, %s, %s, 'CONFIRMED')
        """, (passenger_id, flight_id, seats, total_amount))

        booking_id = cursor.lastrowid

        cursor.execute("""
            INSERT INTO Payment
            (booking_id, payment_amount, payment_method, payment_status)
            VALUES (%s, %s, 'DEMO', 'SUCCESS')
        """, (booking_id, total_amount))

        conn.commit()

        return jsonify({
            "message": "Booking successful!",
            "booking_id": booking_id,
            "total_amount": total_amount
        })

    except Exception as e:
        if conn:
            conn.rollback()
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# VIEW MY BOOKINGS
@app.route("/my-bookings", methods=["POST"])
def my_bookings():
    data = request.get_json()
    email = data.get("email", "").strip()

    if not email:
        return jsonify({"error": "Please enter your email."}), 400

    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        query = """
            SELECT
                b.booking_id, f.airline, f.flight_number,
                a1.city AS departure_city,
                a2.city AS arrival_city,
                f.departure_time, b.seats_booked,
                b.total_amount, b.booking_status, b.booking_date
            FROM Booking b
            JOIN Passenger p ON b.passenger_id = p.passenger_id
            JOIN Flight f ON b.flight_id = f.flight_id
            JOIN Airport a1 ON f.departure_airport = a1.airport_id
            JOIN Airport a2 ON f.arrival_airport = a2.airport_id
            WHERE p.email = %s
            ORDER BY b.booking_date DESC
        """

        cursor.execute(query, (email,))
        bookings = cursor.fetchall()

        return jsonify({"bookings": bookings})

    except Exception as e:
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# CANCEL BOOKING
@app.route("/cancel-booking", methods=["POST"])
def cancel_booking():
    data = request.get_json()

    booking_id = data.get("booking_id")
    email = data.get("email", "").strip()

    if not booking_id or not email:
        return jsonify({"error": "Booking ID and email are required."}), 400

    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute("""
            SELECT b.booking_id, b.booking_status
            FROM Booking b
            JOIN Passenger p ON b.passenger_id = p.passenger_id
            WHERE b.booking_id = %s AND p.email = %s
            FOR UPDATE
        """, (booking_id, email))

        booking = cursor.fetchone()

        if not booking:
            return jsonify({"error": "Booking not found for this email."}), 404

        if booking["booking_status"] == "CANCELLED":
            return jsonify({"error": "This booking is already cancelled."}), 400

        cursor.execute("""
            UPDATE Booking
            SET booking_status = 'CANCELLED'
            WHERE booking_id = %s
        """, (booking_id,))

        conn.commit()

        return jsonify({"message": "Booking cancelled successfully!"})

    except Exception as e:
        if conn:
            conn.rollback()
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ADMIN: VIEW ALL FLIGHTS
@app.route("/admin/flights", methods=["GET"])
def admin_flights():
    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        query = """
            SELECT
                f.flight_id, f.airline, f.flight_number,
                a1.city AS departure_city,
                a2.city AS arrival_city,
                f.departure_time, f.arrival_time,
                f.ticket_price, f.total_seats
            FROM Flight f
            JOIN Airport a1 ON f.departure_airport = a1.airport_id
            JOIN Airport a2 ON f.arrival_airport = a2.airport_id
            ORDER BY f.departure_time
        """

        cursor.execute(query)
        flights = cursor.fetchall()

        return jsonify({"flights": flights})

    except Exception as e:
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ADMIN: VIEW ALL BOOKINGS
@app.route("/admin/bookings", methods=["GET"])
def admin_bookings():
    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        query = """
            SELECT
                b.booking_id, p.full_name, p.email,
                f.airline, f.flight_number,
                a1.city AS departure_city,
                a2.city AS arrival_city,
                b.seats_booked, b.total_amount,
                b.booking_status, b.booking_date
            FROM Booking b
            JOIN Passenger p ON b.passenger_id = p.passenger_id
            JOIN Flight f ON b.flight_id = f.flight_id
            JOIN Airport a1 ON f.departure_airport = a1.airport_id
            JOIN Airport a2 ON f.arrival_airport = a2.airport_id
            ORDER BY b.booking_date DESC
        """

        cursor.execute(query)
        bookings = cursor.fetchall()

        return jsonify({"bookings": bookings})

    except Exception as e:
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ADMIN: ADD NEW FLIGHT
@app.route("/admin/add-flight", methods=["POST"])
def add_flight():
    data = request.get_json()

    airline = data.get("airline", "").strip()
    flight_number = data.get("flight_number", "").strip()
    departure_city = data.get("departure_city", "").strip()
    arrival_city = data.get("arrival_city", "").strip()
    departure_time = data.get("departure_time", "").strip()
    arrival_time = data.get("arrival_time", "").strip()

    try:
        ticket_price = float(data.get("ticket_price"))
        total_seats = int(data.get("total_seats"))
        departure_dt = datetime.strptime(departure_time, "%Y-%m-%dT%H:%M")
        arrival_dt = datetime.strptime(arrival_time, "%Y-%m-%dT%H:%M")
    except (TypeError, ValueError):
        return jsonify({"error": "Please enter valid dates, times, price and seats."}), 400

    if not all([
        airline, flight_number, departure_city, arrival_city,
        departure_time, arrival_time
    ]):
        return jsonify({"error": "Please fill in every field."}), 400

    if departure_city == arrival_city:
        return jsonify({"error": "Departure and arrival cities must be different."}), 400

    if arrival_dt <= departure_dt:
        return jsonify({"error": "Arrival must be after departure."}), 400

    if ticket_price <= 0 or total_seats < 1:
        return jsonify({"error": "Price and seat count must be positive."}), 400

    conn = None
    cursor = None

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            "SELECT airport_id FROM Airport WHERE city = %s",
            (departure_city,)
        )
        departure_airport = cursor.fetchone()

        cursor.execute(
            "SELECT airport_id FROM Airport WHERE city = %s",
            (arrival_city,)
        )
        arrival_airport = cursor.fetchone()

        if not departure_airport or not arrival_airport:
            return jsonify({"error": "One or both cities are not in the Airport table."}), 400

        cursor.execute("""
            INSERT INTO Flight (
                airline, flight_number,
                departure_airport, arrival_airport,
                departure_time, arrival_time,
                ticket_price, total_seats
            )
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
        """, (
            airline, flight_number,
            departure_airport["airport_id"],
            arrival_airport["airport_id"],
            departure_dt, arrival_dt,
            ticket_price, total_seats
        ))

        new_flight_id = cursor.lastrowid
        conn.commit()

        return jsonify({
            "message": "Flight added successfully!",
            "flight_id": new_flight_id
        })

    except Exception as e:
        if conn:
            conn.rollback()
        return jsonify({"error": str(e)}), 500

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


if __name__ == "__main__":
    app.run(debug=True)
