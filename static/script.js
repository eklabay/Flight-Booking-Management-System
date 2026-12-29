
const dateInput = document.getElementById("date");
const flightForm = document.getElementById("flightForm");
const message = document.getElementById("message");
const flightResults = document.getElementById("flightResults");

const bookingSection = document.getElementById("bookingSection");
const bookingForm = document.getElementById("bookingForm");
const bookingMessage = document.getElementById("bookingMessage");

const ticketSection = document.getElementById("ticketSection");

const myBookingsForm = document.getElementById("myBookingsForm");
const myBookingsMessage = document.getElementById("myBookingsMessage");
const myBookingsResults = document.getElementById("myBookingsResults");

const loadFlightsBtn = document.getElementById("loadFlightsBtn");
const loadBookingsBtn = document.getElementById("loadBookingsBtn");
const adminMessage = document.getElementById("adminMessage");
const adminResults = document.getElementById("adminResults");

const addFlightForm = document.getElementById("addFlightForm");
const addFlightMessage = document.getElementById("addFlightMessage");

let selectedFlight = null;


// HELPER: FORMAT DATE AND TIME

function formatDateTime(dateValue) {
    const date = new Date(dateValue);

    if (isNaN(date.getTime())) {
        return dateValue;
    }

    return date.toLocaleString("en-IN", {
        dateStyle: "medium",
        timeStyle: "short"
    });
}


// SET MINIMUM DATE

const today = new Date();

const localDate = new Date(
    today.getTime() - today.getTimezoneOffset() * 60000
).toISOString().split("T")[0];

dateInput.min = localDate;
dateInput.value = localDate;


// SEARCH FLIGHTS

flightForm.addEventListener("submit", async function(event) {
    event.preventDefault();

    const source = document.getElementById("source").value;
    const destination = document.getElementById("destination").value;
    const date = dateInput.value;
    const passengers = document.getElementById("passengers").value;

    flightResults.innerHTML = "";
    bookingSection.style.display = "none";
    ticketSection.style.display = "none";
    selectedFlight = null;

    if (source === destination) {
        message.textContent = "Departure and destination cannot be the same!";
        return;
    }

    message.textContent = "Searching flights...";

    try {
        const response = await fetch("/search", {
            method: "POST",
            headers: {"Content-Type": "application/json"},
            body: JSON.stringify({source, destination, date, passengers})
        });

        const data = await response.json();

        if (!response.ok) {
            message.textContent = data.error || "Search failed.";
            return;
        }

        if (data.flights.length === 0) {
            message.textContent = "No flights found.";
            return;
        }

        message.textContent = `${data.flights.length} flights found!`;

        data.flights.forEach(flight => {
            const card = document.createElement("div");
            card.className = "flight-card";

            const details = document.createElement("div");

            const heading = document.createElement("h3");
            heading.textContent = `${flight.airline} - ${flight.flight_number}`;

            const route = document.createElement("p");
            route.textContent = `${flight.departure_city} → ${flight.arrival_city}`;

            const departure = document.createElement("p");
            departure.textContent = `Departure: ${formatDateTime(flight.departure_time)}`;

            const arrival = document.createElement("p");
            arrival.textContent = `Arrival: ${formatDateTime(flight.arrival_time)}`;

            details.append(heading, route, departure, arrival);

            const price = document.createElement("div");
            price.className = "flight-price";
            price.textContent = `₹${flight.ticket_price}`;

            const bookButton = document.createElement("button");
            bookButton.type = "button";
            bookButton.className = "book-btn";
            bookButton.textContent = "Book Now";

            bookButton.addEventListener("click", function() {
                selectedFlight = flight;
                document.getElementById("bookingSeats").value = passengers;
                bookingMessage.textContent = "";
                ticketSection.style.display = "none";
                bookingSection.style.display = "block";
                bookingSection.scrollIntoView({behavior: "smooth"});
            });

            card.append(details, price, bookButton);
            flightResults.appendChild(card);
        });

    } catch (error) {
        message.textContent = "Could not connect to the server.";
        console.error(error);
    }
});


// CONFIRM BOOKING AND GENERATE TICKET

bookingForm.addEventListener("submit", async function(event) {
    event.preventDefault();

    if (!selectedFlight) {
        bookingMessage.textContent = "Please select a flight first.";
        return;
    }

    bookingMessage.textContent = "Processing booking...";

    const bookingData = {
        flight_id: selectedFlight.flight_id,
        name: document.getElementById("passengerName").value.trim(),
        email: document.getElementById("passengerEmail").value.trim(),
        phone: document.getElementById("passengerPhone").value.trim(),
        seats: document.getElementById("bookingSeats").value
    };

    try {
        const response = await fetch("/book", {
            method: "POST",
            headers: {"Content-Type": "application/json"},
            body: JSON.stringify(bookingData)
        });

        const data = await response.json();

        if (!response.ok) {
            bookingMessage.textContent = data.error || "Booking failed.";
            return;
        }

        bookingMessage.textContent = "Booking successful! Your ticket is ready.";

        // FILL TICKET DETAILS

        document.getElementById("ticketBookingId").textContent =
            data.booking_id;

        document.getElementById("ticketPassenger").textContent =
            bookingData.name;

        document.getElementById("ticketEmail").textContent =
            bookingData.email;

        document.getElementById("ticketAirline").textContent =
            selectedFlight.airline;

        document.getElementById("ticketFlightNumber").textContent =
            selectedFlight.flight_number;

        document.getElementById("ticketDepartureCity").textContent =
            selectedFlight.departure_city;

        document.getElementById("ticketArrivalCity").textContent =
            selectedFlight.arrival_city;

        document.getElementById("ticketDepartureTime").textContent =
            formatDateTime(selectedFlight.departure_time);

        document.getElementById("ticketArrivalTime").textContent =
            formatDateTime(selectedFlight.arrival_time);

        document.getElementById("ticketSeats").textContent =
            bookingData.seats;

        document.getElementById("ticketAmount").textContent =
            `₹${data.total_amount}`;

        // SHOW TICKET

        ticketSection.style.display = "block";
        ticketSection.scrollIntoView({behavior: "smooth"});

        bookingForm.reset();
        selectedFlight = null;

    } catch (error) {
        bookingMessage.textContent = "Could not connect to the server.";
        console.error(error);
    }
});


// VIEW MY BOOKINGS

myBookingsForm.addEventListener("submit", async function(event) {
    event.preventDefault();

    const email = document.getElementById("lookupEmail").value.trim();

    myBookingsMessage.textContent = "Searching your bookings...";
    myBookingsResults.innerHTML = "";

    try {
        const response = await fetch("/my-bookings", {
            method: "POST",
            headers: {"Content-Type": "application/json"},
            body: JSON.stringify({email})
        });

        const data = await response.json();

        if (!response.ok) {
            myBookingsMessage.textContent = data.error || "Search failed.";
            return;
        }

        if (data.bookings.length === 0) {
            myBookingsMessage.textContent = "No bookings found for this email.";
            return;
        }

        myBookingsMessage.textContent = `${data.bookings.length} booking(s) found!`;

        data.bookings.forEach(booking => {
            const card = document.createElement("div");
            card.className = "flight-card";

            const details = document.createElement("div");

            const heading = document.createElement("h3");
            heading.textContent = `Booking #${booking.booking_id}`;

            const flight = document.createElement("p");
            flight.textContent = `${booking.airline} - ${booking.flight_number}`;

            const route = document.createElement("p");
            route.textContent = `${booking.departure_city} → ${booking.arrival_city}`;

            const departure = document.createElement("p");
            departure.textContent = `Departure: ${formatDateTime(booking.departure_time)}`;

            const seats = document.createElement("p");
            seats.textContent = `Seats booked: ${booking.seats_booked}`;

            const status = document.createElement("p");
            status.textContent = `Status: ${booking.booking_status}`;

            const amount = document.createElement("p");
            amount.textContent = `Total: ₹${booking.total_amount}`;

            details.append(heading, flight, route, departure, seats, status, amount);

            card.appendChild(details);

            if (booking.booking_status === "CONFIRMED") {
                const cancelButton = document.createElement("button");
                cancelButton.type = "button";
                cancelButton.className = "book-btn";
                cancelButton.textContent = "Cancel Booking";
                cancelButton.style.backgroundColor = "#dc3545";
                cancelButton.style.marginTop = "12px";

                cancelButton.addEventListener("click", async function() {
                    const confirmCancel = confirm(
                        `Are you sure you want to cancel Booking #${booking.booking_id}?`
                    );

                    if (!confirmCancel) return;

                    cancelButton.disabled = true;
                    cancelButton.textContent = "Cancelling...";

                    try {
                        const cancelResponse = await fetch("/cancel-booking", {
                            method: "POST",
                            headers: {"Content-Type": "application/json"},
                            body: JSON.stringify({
                                booking_id: booking.booking_id,
                                email: email
                            })
                        });

                        const cancelData = await cancelResponse.json();

                        if (!cancelResponse.ok) {
                            alert(cancelData.error || "Cancellation failed.");
                            cancelButton.disabled = false;
                            cancelButton.textContent = "Cancel Booking";
                            return;
                        }

                        alert("Booking cancelled successfully!");
                        myBookingsForm.requestSubmit();

                    } catch (error) {
                        alert("Could not connect to the server.");
                        cancelButton.disabled = false;
                        cancelButton.textContent = "Cancel Booking";
                    }
                });

                card.appendChild(cancelButton);
            }

            myBookingsResults.appendChild(card);
        });

    } catch (error) {
        myBookingsMessage.textContent = "Could not connect to the server.";
        console.error(error);
    }
});


// ADMIN: VIEW ALL FLIGHTS

loadFlightsBtn.addEventListener("click", async function() {
    adminMessage.textContent = "Loading flights...";
    adminResults.innerHTML = "";

    try {
        const response = await fetch("/admin/flights");
        const data = await response.json();

        if (!response.ok) {
            adminMessage.textContent = data.error || "Could not load flights.";
            return;
        }

        adminMessage.textContent = `${data.flights.length} flights found.`;

        data.flights.forEach(flight => {
            const card = document.createElement("div");
            card.className = "flight-card";

            const heading = document.createElement("h3");
            heading.textContent = `${flight.airline} - ${flight.flight_number}`;

            const route = document.createElement("p");
            route.textContent = `${flight.departure_city} → ${flight.arrival_city}`;

            const departure = document.createElement("p");
            departure.textContent = `Departure: ${formatDateTime(flight.departure_time)}`;

            const arrival = document.createElement("p");
            arrival.textContent = `Arrival: ${formatDateTime(flight.arrival_time)}`;

            const price = document.createElement("p");
            price.textContent = `Ticket price: ₹${flight.ticket_price}`;

            const seats = document.createElement("p");
            seats.textContent = `Total seats: ${flight.total_seats}`;

            card.append(heading, route, departure, arrival, price, seats);
            adminResults.appendChild(card);
        });

    } catch (error) {
        adminMessage.textContent = "Could not connect to the server.";
        console.error(error);
    }
});


// ADMIN: VIEW ALL BOOKINGS

loadBookingsBtn.addEventListener("click", async function() {
    adminMessage.textContent = "Loading bookings...";
    adminResults.innerHTML = "";

    try {
        const response = await fetch("/admin/bookings");
        const data = await response.json();

        if (!response.ok) {
            adminMessage.textContent = data.error || "Could not load bookings.";
            return;
        }

        adminMessage.textContent = `${data.bookings.length} bookings found.`;

        data.bookings.forEach(booking => {
            const card = document.createElement("div");
            card.className = "flight-card";

            const heading = document.createElement("h3");
            heading.textContent = `Booking #${booking.booking_id}`;

            const passenger = document.createElement("p");
            passenger.textContent = `Passenger: ${booking.full_name}`;

            const email = document.createElement("p");
            email.textContent = `Email: ${booking.email}`;

            const flight = document.createElement("p");
            flight.textContent = `Flight: ${booking.airline} - ${booking.flight_number}`;

            const route = document.createElement("p");
            route.textContent = `${booking.departure_city} → ${booking.arrival_city}`;

            const seats = document.createElement("p");
            seats.textContent = `Seats: ${booking.seats_booked}`;

            const amount = document.createElement("p");
            amount.textContent = `Total: ₹${booking.total_amount}`;

            const status = document.createElement("p");
            status.textContent = `Status: ${booking.booking_status}`;

            card.append(
                heading, passenger, email, flight,
                route, seats, amount, status
            );

            adminResults.appendChild(card);
        });

    } catch (error) {
        adminMessage.textContent = "Could not connect to the server.";
        console.error(error);
    }
});


// ADMIN: ADD NEW FLIGHT

addFlightForm.addEventListener("submit", async function(event) {
    event.preventDefault();

    addFlightMessage.textContent = "Adding flight...";

    const flightData = {
        airline: document.getElementById("airline").value.trim(),
        flight_number: document.getElementById("flightNumber").value.trim(),
        departure_city: document.getElementById("departureCity").value,
        arrival_city: document.getElementById("arrivalCity").value,
        departure_time: document.getElementById("departureTime").value,
        arrival_time: document.getElementById("arrivalTime").value,
        ticket_price: document.getElementById("ticketPrice").value,
        total_seats: document.getElementById("totalSeats").value
    };

    try {
        const response = await fetch("/admin/add-flight", {
            method: "POST",
            headers: {"Content-Type": "application/json"},
            body: JSON.stringify(flightData)
        });

        const data = await response.json();

        if (!response.ok) {
            addFlightMessage.textContent =
                data.error || "Could not add flight.";
            return;
        }

        addFlightMessage.textContent =
            `Flight added successfully! Flight ID: ${data.flight_id}`;

        addFlightForm.reset();

    } catch (error) {
        addFlightMessage.textContent =
            "Could not connect to the server.";
        console.error(error);
    }
});
