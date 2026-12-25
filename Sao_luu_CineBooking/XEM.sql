-- CineBooking Pro | Local review export. No database writes or credentials.
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'Asia/Ho_Chi_Minh';
SET LOCAL search_path = pg_catalog, public;
SET LOCAL statement_timeout = '90s';
SET LOCAL lock_timeout = '10s';
with
nv as (
    select sp.user_id, 'NV' || to_char(row_number() over (order by sp.user_id), 'FM000000') as ma_nv,
           sp.cinema_id, sp.employment_status, sp.deleted_at is not null as da_xoa
    from staff_profile sp
),
ca as (
    select s.id, row_number() over (order by s.shift_date, s.start_time, s.id) as ma_ca,
           s.staff_user_id, s.cinema_id, s.shift_date, s.start_time, s.end_time, s.status
    from staff_shift s
),
phong as (
    select a.id, c.name as rap, a.name as phong
    from auditorium a join cinema c on c.id = a.cinema_id
),
lich as (
    select st.id, row_number() over (order by st.start_time, st.id) as ma_suat,
           st.movie_id, st.auditorium_id, st.start_time, st.base_price, st.status, st.planning_source
    from showtime st
)
SELECT jsonb_pretty(jsonb_build_object(
  'dinh_dang', 'CineBooking-review-1',
  'thoi_diem', CURRENT_TIMESTAMP,
  'mui_gio', 'Asia/Ho_Chi_Minh',
  'ghi_chu', 'Ma NV va ma ca chi dung trong ban nay. Du lieu de xem, khong dung khoi phuc.',
  'tong_so', jsonb_build_object(
    'rap', (select count(*) from cinema), 'phong', (select count(*) from auditorium),
    'phim', (select count(*) from movie), 'suat_chieu', (select count(*) from showtime),
    'nhan_vien', (select count(*) from staff_profile), 'xep_ca', (select count(*) from staff_shift),
    'cham_cong', (select count(*) from staff_attendance),
    'ton_kho', (select count(*) from cinema_concession_inventory),
    'dat_ve', (select count(*) from booking), 'soat_ve', (select count(*) from ticket_checkin_log)
  ),
  'rap', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select c.name as ten_rap, count(a.id) as so_phong
    from cinema c left join auditorium a on a.cinema_id=c.id
    group by c.id,c.name order by c.name
  ) as q), '[]'::jsonb),
  'phong', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select a.rap, a.phong, count(s.id) as so_ghe,
           sum(case when s.seat_type='VIP' then 1 else 0 end) as ghe_vip,
           sum(case when s.seat_type='COUPLE' then 1 else 0 end) as ghe_doi
    from phong a left join seat s on s.auditorium_id=a.id
    group by a.id,a.rap,a.phong order by a.rap,a.phong
  ) as q), '[]'::jsonb),
  'phim', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select m.title as ten_phim, m.duration_minutes as so_phut, m.rating as phan_loai,
           m.release_date as ngay_phat_hanh, m.active as hoat_dong,
           case when m.poster_url like '/uploads/movies/%' then 'uploads'
                when nullif(trim(m.poster_url),'') is null then 'chua_co' else 'khac' end as nguon_anh
    from movie m order by m.title
  ) as q), '[]'::jsonb),
  'suat_chieu', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select l.ma_suat,a.rap,a.phong,m.title as phim,l.start_time as bat_dau,
           m.duration_minutes as so_phut,l.base_price as gia_co_ban,
           l.status as trang_thai,l.planning_source as cach_lap_lich
    from lich l join movie m on m.id=l.movie_id join phong a on a.id=l.auditorium_id
    order by l.ma_suat
  ) as q), '[]'::jsonb),
  'nhan_vien', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select n.ma_nv,c.name as rap,u.role as vai_tro,n.employment_status as trang_thai,
           u.account_enabled as dang_bat,n.da_xoa
    from nv n join app_user u on u.id=n.user_id left join cinema c on c.id=n.cinema_id
    order by n.ma_nv
  ) as q), '[]'::jsonb),
  'xep_ca', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select s.ma_ca,n.ma_nv,c.name as rap,s.shift_date as ngay,s.start_time as bat_dau,
           s.end_time as ket_thuc,s.status as trang_thai
    from ca s join nv n on n.user_id=s.staff_user_id join cinema c on c.id=s.cinema_id
    order by s.ma_ca
  ) as q), '[]'::jsonb),
  'cham_cong', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select s.ma_ca,n.ma_nv,c.name as rap,t.check_in_at as vao_ca,t.check_out_at as ra_ca,
           t.status as trang_thai,t.punctuality_status as dung_gio,t.late_minutes as phut_tre,
           t.early_leave_minutes as phut_ve_som,t.worked_minutes as phut_lam
    from staff_attendance t join ca s on s.id=t.shift_id join nv n on n.user_id=t.staff_user_id
    join cinema c on c.id=t.cinema_id order by s.ma_ca
  ) as q), '[]'::jsonb),
  'ton_kho', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select c.name as rap,p.name as san_pham,coalesce(bp.price,p.price) as gia,
           p.active as dang_ban,i.active as bat_tai_rap,p.inventory_enabled as theo_doi_kho,
           i.stock_on_hand as ton,i.stock_reserved as dang_giu,
           i.stock_on_hand-i.stock_reserved as kha_dung,i.low_stock_threshold as canh_bao
    from cinema_concession_inventory i join cinema c on c.id=i.cinema_id
    join concession_product p on p.id=i.product_id left join cinema_concession_price bp
    on bp.product_id=i.product_id and bp.cinema_id=i.cinema_id and bp.active
    order by c.name,p.name
  ) as q), '[]'::jsonb),
  'dat_ve_tong_hop', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select l.ma_suat,b.status as trang_thai,count(*) as so_don,
           sum(b.total_amount) as tong_gia_tri_don
    from booking b join lich l on l.id=b.showtime_id
    group by l.ma_suat,b.status order by l.ma_suat,b.status
  ) as q), '[]'::jsonb),
  'soat_ve_tong_hop', coalesce((select jsonb_agg(to_jsonb(q)) from (
    select s.ma_ca,c.name as rap,count(*) as so_luot
    from ticket_checkin_log t left join ca s on s.id=t.shift_id join cinema c on c.id=t.cinema_id
    group by s.ma_ca,c.name order by s.ma_ca,c.name
  ) as q), '[]'::jsonb)
));
COMMIT;
