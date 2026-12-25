-- Chạy trong cơ sở dữ liệu PostgreSQL của CineBooking sau khi backend khởi động.
-- Các truy vấn chỉ đọc trạng thái migration và số lượng bản ghi.
SELECT COUNT(*) FILTER (WHERE success) AS migrations_ok,
       COUNT(*) FILTER (WHERE NOT success) AS migrations_failed
FROM flyway_schema_history
WHERE type = 'SQL';

SELECT 'movie' AS table_name, COUNT(*) AS row_count FROM movie
UNION ALL SELECT 'cinema', COUNT(*) FROM cinema
UNION ALL SELECT 'auditorium', COUNT(*) FROM auditorium
UNION ALL SELECT 'seat', COUNT(*) FROM seat
UNION ALL SELECT 'showtime', COUNT(*) FROM showtime
UNION ALL SELECT 'seat_hold', COUNT(*) FROM seat_hold
UNION ALL SELECT 'booking', COUNT(*) FROM booking
UNION ALL SELECT 'booking_seat', COUNT(*) FROM booking_seat
UNION ALL SELECT 'payment', COUNT(*) FROM payment;

SELECT COUNT(*) AS future_open_showtimes
FROM showtime WHERE status = 'OPEN' AND start_time > CURRENT_TIMESTAMP;
