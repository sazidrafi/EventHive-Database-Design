-- EventHive — Database Design & SQL Queries · queries.sql
-- Database: PostgreSQL
-- Tables used: users, events, bookings

-- Query 1
-- Booking history: every booking with the attendee's name and the event's title.
-- INNER JOIN across all three tables, cancelled bookings included,
-- lowest booking ID first.
SELECT
  b.id as "booking_id",
  u.name as "attendee_name",
  b.event_id,
  e.title as "event_title",
  b.tickets_booked,
  b.total_price,
  b.status
FROM
  bookings b
  INNER JOIN events e on b.event_id = e.id
  INNER JOIN users u ON b.attendee_id = u.id
ORDER BY
  b.id;
  
  -- Query 2
  -- Events that have never received a booking (no row at all in bookings).
  -- NOT EXISTS keeps an event out of the result if even one booking points to it,
  -- whether that booking is confirmed or cancelled.
SELECT
  e.id AS event_id,
  title,
  category
FROM
  events e
WHERE
  NOT EXISTS (
    SELECT
      e.id AS event_id,
      title,
      category
    FROM
      bookings b
    WHERE
      e.id = b.event_id
  )
ORDER BY
  e.id ASC;
  
  -- Query 3
  -- Tech events that still have at least one available seat and start on or
  -- after 1 February 2027, 09:00 in Dhaka (fixed cutoff, +06).
  -- Earliest start time first; ties are broken by event ID.
SELECT
  e.id as event_id,
  title,
  available_seats,
  price
FROM
  events e
WHERE
  e.category = 'tech'
  AND e.available_seats >= 1
  AND e.date >= '2027-02-01 09:00:00+06'
ORDER BY
  e.date,
  e.id ASC;
  
  -- Query 4
  -- Events with more than two confirmed bookings, with tickets sold and revenue.
  -- WHERE removes cancelled bookings BEFORE grouping,
  -- HAVING then keeps only the groups with more than two confirmed bookings.
  -- Grouping by event ID keeps two events with the same title separate.
  -- Highest revenue first; ties are broken by the smaller event ID.
select
  e.id as event_id,
  e.title,
  count(b.event_id) as confirmed_bookings,
  SUM(b.tickets_booked) as tickets_sold,
  SUM(b.total_price) AS revenue
from
  bookings b
  join events e on b.event_id = e.id
WHERE
  b.status = 'confirmed'
group by
  e.id
having
  count(b.event_id) > 2
order by
  revenue desc,
  e.id asc;