-- Dữ liệu minh họa riêng cho bản trình diễn. Chỉ chạy từ CHAY_DEMO.cmd trong dự án cinebooking-dacs-v78.
-- Giữ nguyên 51 migration. Không khôi phục thông tin người dùng, vé hoặc giao dịch từ bản sao lưu.
BEGIN;
SET LOCAL TIME ZONE 'Asia/Ho_Chi_Minh';
SET LOCAL lock_timeout = '10s';
LOCK TABLE showtime IN SHARE ROW EXCLUSIVE MODE;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM flyway_schema_history WHERE version='72' AND success)
     OR NOT EXISTS (SELECT 1 FROM cinema WHERE id='33333333-3333-3333-3333-333333333333') THEN
    RAISE EXCEPTION 'Can CSDL mau V78 va Flyway V72 truoc khi them lich.';
  END IF;
END $$;

-- Phim thứ chín trong hình 3.1 và 3.8. Poster do nhóm lưu tại uploads/movies.
INSERT INTO movie (id, title, description, duration_minutes, poster_url, rating, release_date, active, genre, movie_language)
SELECT 'f0000000-0000-4000-8000-000000000009'::uuid, 'Tây Du Ký',
       'Thầy trò Đường Tăng vượt qua nhiều thử thách trên đường đi thỉnh kinh.',
       120, '/uploads/movies/9c4c527f-b50b-4d6a-acfe-cab831630c7a.webp', 'T13',
       DATE '2026-08-20', TRUE, 'Kỳ ảo,Phiêu lưu', 'Tiếng Việt'
WHERE NOT EXISTS (SELECT 1 FROM movie WHERE title='Tây Du Ký')
ON CONFLICT (id) DO NOTHING;

-- Lấy các giờ và giá từ lịch V29. Chỉ thêm suất ở những phòng mẫu, còn trống và không bảo trì.
WITH slots(movie_id, auditorium_id, local_time, price) AS (
  SELECT DISTINCT st.movie_id, st.auditorium_id, st.start_time::time, st.base_price
  FROM showtime st
  WHERE st.start_time::date = DATE '2026-09-30'
    AND st.auditorium_id IN ('44444444-4444-4444-4444-444444444445',
                             '44444444-4444-4444-4444-444444444446',
                             '44444444-4444-4444-4444-444444444447',
                             '44444444-4444-4444-4444-444444444448')
    AND st.start_time::time IN (TIME '10:00', TIME '13:00', TIME '16:00', TIME '19:30')
  UNION ALL
  SELECT 'f0000000-0000-4000-8000-000000000009'::uuid,
         '44444444-4444-4444-4444-444444444444'::uuid, TIME '18:30', 90000::numeric
), planned AS (
  SELECT s.movie_id, s.auditorium_id, s.price,
         ((CURRENT_DATE + d.n + s.local_time) AT TIME ZONE 'Asia/Ho_Chi_Minh') AS starts,
         (m.duration_minutes + 20) * INTERVAL '1 minute' AS span
  FROM slots s
  JOIN movie m ON m.id=s.movie_id AND m.active AND m.duration_minutes <= 160
  JOIN auditorium a ON a.id=s.auditorium_id AND a.cinema_id='33333333-3333-3333-3333-333333333333'
  CROSS JOIN generate_series(0,4) d(n)
  WHERE EXISTS (SELECT 1 FROM seat WHERE auditorium_id=s.auditorium_id)
), eligible AS (
  SELECT p.*, count(*) OVER (PARTITION BY p.auditorium_id,p.starts) AS copies
  FROM planned p
  WHERE p.starts > CURRENT_TIMESTAMP + INTERVAL '30 minutes'
    AND NOT EXISTS (
      SELECT 1 FROM showtime x JOIN movie xm ON xm.id=x.movie_id
      WHERE x.auditorium_id=p.auditorium_id
        AND x.start_time < p.starts+p.span
        AND x.start_time + (xm.duration_minutes+20)*INTERVAL '1 minute' > p.starts
    )
    AND NOT EXISTS (
      SELECT 1 FROM auditorium_blackout b WHERE b.auditorium_id=p.auditorium_id
        AND b.start_time < p.starts+p.span AND b.end_time > p.starts
    )
)
INSERT INTO showtime(id,movie_id,auditorium_id,start_time,base_price,status)
SELECT gen_random_uuid(),movie_id,auditorium_id,starts,price,'OPEN' FROM eligible WHERE copies=1
ON CONFLICT DO NOTHING;
COMMIT;
