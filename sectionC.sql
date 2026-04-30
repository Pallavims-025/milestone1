SELECT 
    b.booking_id,
    m.movie_name,
    t.theatre_name,
    s.show_time,
    GROUP_CONCAT(st.seat_number) AS booked_seats,
    b.payment_status
FROM Bookings b
JOIN Booking_Users bu ON b.booking_id = bu.booking_id
JOIN Booking_Seats bs ON b.booking_id = bs.booking_id
JOIN Shows s ON bs.show_id = s.show_id
JOIN Movies m ON s.movie_id = m.movie_id
JOIN Screens sc ON s.screen_id = sc.screen_id
JOIN Theatres t ON sc.theatre_id = t.theatre_id
JOIN Seats st ON bs.seat_id = st.seat_id
WHERE bu.user_id = [TARGET_USER_ID] 
  AND b.booking_date BETWEEN '[START_DATE]' AND '[END_DATE]'
GROUP BY b.booking_id, m.movie_name, t.theatre_name, s.show_time, b.payment_status;

SELECT 
    m.movie_name, 
    COUNT(bs.booking_id) AS total_seats_booked
FROM Movies m
JOIN Shows s ON m.movie_id = s.movie_id
JOIN Booking_Seats bs ON s.show_id = bs.show_id
GROUP BY m.movie_id, m.movie_name
ORDER BY total_seats_booked DESC
LIMIT 1;
SELECT 
    s.show_id,
    m.movie_name,
    s.show_time,
    COUNT(CASE WHEN ssa.status = 'Booked' THEN 1 END) AS total_booked,
    COUNT(CASE WHEN ssa.status = 'Available' THEN 1 END) AS total_available
FROM Shows s
JOIN Movies m ON s.movie_id = m.movie_id
JOIN Screens sc ON s.screen_id = sc.screen_id
JOIN Show_Seat_Availability ssa ON s.show_id = ssa.show_id
WHERE sc.theatre_id = [TARGET_THEATRE_ID] 
  AND DATE(s.show_time) = '[TARGET_DATE]'
GROUP BY s.show_id, m.movie_name, s.show_time;

START TRANSACTION;

SET @seat_status = (
    SELECT status 
    FROM Show_Seat_Availability 
    WHERE show_id = [SHOW_ID] AND seat_id = [SEAT_ID] 
    FOR UPDATE
);



INSERT INTO Bookings (booking_id, booking_date, payment_status)
VALUES ([NEW_BOOKING_ID], NOW(), 'Pending');

INSERT INTO Booking_Users (booking_id, user_id)
VALUES ([NEW_BOOKING_ID], [USER_ID]);

INSERT INTO Booking_Seats (booking_id, show_id, seat_id, user_id)
VALUES ([NEW_BOOKING_ID], [SHOW_ID], [SEAT_ID], [USER_ID]);


UPDATE Show_Seat_Availability 
SET status = 'Booked' 
WHERE show_id = [SHOW_ID] AND seat_id = [SEAT_ID];


COMMIT;

