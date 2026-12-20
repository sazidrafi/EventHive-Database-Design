# EventHive Event Booking Database

## Project Overview
EventHive is a PostgreSQL database project for an event and ticket booking platform.
It stores users, events and bookings, and answers practical questions such as which events have never received a booking, which tech events still have seats, and how much each popular event has earned.

One booking can cover several tickets, and a cancelled booking releases its seats. The reports are written so that both rules are respected: cancelled bookings stay in the booking history, but they are left out of ticket sales and revenue.

The project shows relational design (primary keys, foreign keys, constraints) together with the four core SQL query types: joins, existence checks, filtering and grouping.

---

## Design Considerations
- The database has three tables: users, events and bookings.
- One user can book the same event more than once, and one event can be booked by many users. The bookings table sits in the middle of this many-to-many relationship.
- The organizer relationship is kept separate from attendance. A user organizes events through `events.organizer_id` and attends events through `bookings.attendee_id`.
- Roles and booking statuses use CHECK constraints instead of ENUM types, so the allowed values are easy to change later.
- Every column is required (NOT NULL), including foreign keys, so a booking can never exist without an event or an attendee.
- Event titles are not unique, because different events can share a title. For this reason the reports group by event ID, never by title.
- The number of available seats always stays between zero and the total seats, and capacity must be greater than zero.
- Prices and totals use `DECIMAL(10,2)`, so monetary amounts keep two decimal places and no cents are lost.
- A booking keeps its total as it was at the time of booking. A later change to the event price does not change old bookings.
- No ON DELETE CASCADE is used on the foreign keys. Deleting a user or an event that still has related rows is blocked, so booking history, including cancelled bookings, is never removed by accident.
- Passwords are stored as hashes, never as plain text.
- Every table has `created_at` and `updated_at` timestamps that fill in automatically through `DEFAULT CURRENT_TIMESTAMP`.
- Some business rules involve more than one row or more than one table, so a plain column constraint cannot enforce them. These are documented in the ERD and are handled by application logic: an organizer cannot book their own event, the organizer must have the `organizer` role, `available_seats` starts equal to `total_seats`, `updated_at` is refreshed on every change, a cancelled booking never returns to confirmed, the total price is calculated from the price at booking time, and seats are restored on cancellation.

---

## Database Tables

### Users Table
Stores the people who use the platform, both attendees and organizers.

Attributes:
- id (Primary Key)
- name (required)
- email (Unique, required)
- password (required, hashed)
- role (attendee or organizer, default attendee, required)
- created_at, updated_at (required, default to the current time)

Important constraints:
- `email` is unique.
- `role` is limited to `attendee` or `organizer` with a CHECK constraint.

---

### Events Table
Stores the events created by organizers.

Attributes:
- id (Primary Key)
- title (required, not unique because different events can share a title)
- description (required)
- category (required)
- date (required, date and time of the event)
- location (required)
- total_seats (greater than 0)
- available_seats (between 0 and total_seats)
- price (0 or more, two decimal places)
- organizer_id (Foreign Key referencing Users, required)
- created_at, updated_at (required, default to the current time)

Important constraints:
- `total_seats > 0`, so capacity is always positive.
- `available_seats >= 0 AND available_seats <= total_seats`, so seats can never go below zero or above capacity.
- `price >= 0`, so a free event is allowed but a negative price is not.

---

### Bookings Table
Stores every time a user books tickets for an event. It links users and events.

Attributes:
- id (Primary Key)
- event_id (Foreign Key referencing Events, required)
- attendee_id (Foreign Key referencing Users, required)
- tickets_booked (at least 1)
- total_price (two decimal places, fixed at booking time)
- status (confirmed or cancelled, default confirmed, required)
- created_at, updated_at (required, default to the current time)

Important constraints:
- `tickets_booked >= 1`, so a booking always reserves at least one ticket.
- `status` is limited to `confirmed` or `cancelled` with a CHECK constraint.
- There is no unique constraint on event and attendee together, so a user can book the same event more than once.

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User → Events | 1:N | N:1 | An organizer can run zero or more events. Each event has exactly one organizer. |
| User → Bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| Event → Bookings | 1:N | N:1 | An event can receive zero or more bookings. Each booking is for one event. |
| Users ↔ Events | M:N | M:N | A user can attend many events and an event can have many attendees. The bookings table sits in the middle and holds the extra data such as tickets, total price and status. |

---

## ERD
[EventHive ERD](https://drawsql.app/teams/sazidul-islam/diagrams/eventhive-erd)

---

## queries.sql Explanation

All four queries are written in the queries.sql file, in order, and each one is labelled with a comment.

---

### Query 1: INNER JOIN
Requirement:
Show every booking with the attendee's name and the event's title, lowest booking ID first.

Explanation:
The bookings table is joined to events through event_id and to users through attendee_id, both with INNER JOIN.
Every booking has a valid event and a valid user because of the foreign keys, so no booking is lost.
Confirmed and cancelled bookings both appear, and ORDER BY booking ID gives the required order.

---

### Query 2: NOT EXISTS
Requirement:
Find events that have never received a booking.

Explanation:
For each event, the inner SELECT looks for any row in bookings that points to it.
NOT EXISTS keeps the event only when that search finds nothing.
No status filter is used, so an event whose only bookings were cancelled still has history and is not listed.

---

### Query 3: WHERE
Requirement:
List tech events that have at least one available seat and start on or after 1 February 2027 at 09:00 in Dhaka.

Explanation:
Three conditions are joined with AND: the category is tech, available_seats is at least 1, and the event date is on or after the fixed cutoff `2027-02-01 09:00:00+06`.
The cutoff includes the Dhaka time zone offset, so the comparison does not depend on the day or the server the query runs on.
The result is sorted by start time, then by event ID.

---

### Query 4: GROUP BY and HAVING
Requirement:
Report events with more than two confirmed bookings, showing the number of confirmed bookings, tickets sold and revenue.

Explanation:
WHERE keeps only confirmed bookings before the grouping happens, because WHERE filters rows. Cancelled bookings are therefore excluded from sales and revenue.
GROUP BY event ID makes one group per event, which keeps two events with the same title separate.
HAVING then removes groups with two or fewer confirmed bookings, because HAVING filters groups after COUNT and SUM are calculated.
The result is sorted by revenue (highest first), then by event ID.

---

## Key Features
- Clean three-table design with proper keys and constraints
- Booking total stored at booking time, so later price changes do not affect old bookings
- Booking history kept for cancelled bookings, with no cascading deletes
- CHECK constraints for roles, statuses, seat ranges, price and ticket quantity
- Use of INNER JOIN, NOT EXISTS, WHERE, AND, ORDER BY, GROUP BY, HAVING, COUNT and SUM
- Queries use the exact column names required by the assignment and contain no hardcoded IDs, so they keep working when the data changes

---

## Viva Video
[Viva video and submission files (Google Drive)](https://drive.google.com/drive/folders/10CEKL7NcXWloASavXGe9O7SYjpV4jJbV?usp=sharing)

---

## Conclusion
EventHive shows how an event booking platform can be modelled with three related tables and queried with joins, existence checks, filters and grouped reports. The design keeps booking history intact, protects seat and price data with constraints, and keeps cancelled bookings out of sales and revenue figures.
