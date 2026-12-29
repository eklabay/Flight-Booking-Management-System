
import mysql.connector

def get_connection():
    return mysql.connector.connect(
        host="localhost",
        user="root",
        password="Eklavya@625",
        database="FlightBookingDB"
    )
