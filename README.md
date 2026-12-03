# Tính tiền cafe bạn – dùng chung

## 1. Supabase
- Tạo project mới tại https://supabase.com/dashboard .
- SQL Editor > New query: dán toàn bộ database.sql và Run (chỉ một lần).
- Authentication > Users > Add user > Create new user: tạo hai email và mật khẩu riêng mạnh, bật Auto Confirm User nếu có. Tắt đăng ký công khai trong Authentication > Sign In / Providers (Allow new users to sign up). Không cần chia sẻ mật khẩu.
- Sao chép User UID của hai tài khoản. SQL Editor chạy câu lệnh dưới đây sau khi thay UUID thực tế (không dùng email hay mật khẩu):

```sql
insert into public.cafe_members(user_id,display_name) values
('UUID_CUA_BAN','Bạn 1'),
('UUID_CUA_NGUOI_BAN','Bạn 2');
```

- Project Connect hoặc Settings > API Keys: lấy Project URL và Publishable key (sb_publishable_...). Không dùng secret key hoặc service_role.

## 2. Vercel
- Giải nén ZIP, đưa các file lên repository GitHub riêng (private), không đưa .env.local lên Git.
- https://vercel.com/new > Import repository, Framework Vite, Build npm run build, Output dist, Root thư mục chứa package.json.
- Environment Variables: VITE_SUPABASE_URL và VITE_SUPABASE_PUBLISHABLE_KEY, điền giá trị ở bước 1. Deploy. Nếu thay biến sau khi deploy cần Redeploy.
- Mở URL Vercel trên cả hai thiết bị, mỗi người đăng nhập tài khoản riêng. Dữ liệu cập nhật khoảng 3 giây khi trang hoạt động và kết nối tốt.

## 3. Kiểm thử
- Check lần lượt từ hai thiết bị, xác nhận cùng tổng số và lịch sử. Tại 9 ly, check đồng thời từ hai tài khoản: tổng 11, đợt cũ 10, đợt mới 1. Xác nhận thanh toán một đợt ở cả hai thiết bị, chỉ một bản ghi thanh toán được tạo. Tài khoản không có trong cafe_members không được đọc hay ghi. Kiểm tra đóng/mở trang.
- Mỗi tài khoản tối đa một lần check mỗi giây. Nếu mạng lỗi, bấm lại khi ứng dụng còn mở sẽ dùng cùng mã thao tác để tránh cộng trùng. Nếu tải lại trang trong lúc chưa biết kết quả, hãy kiểm tra lịch sử trước khi check lại.
- Dữ liệu cũ LocalStorage không được nhập tự động. Hệ thống chỉ ghi người bấm xác nhận thanh toán, không thực hiện giao dịch tiền. Không có đơn giá. Sao lưu dữ liệu định kỳ nếu cần.
- SQL sử dụng quyền thực thi giới hạn và khóa bản ghi bộ đếm; không cho trình duyệt ghi trực tiếp vào bảng. Hai người đều có quyền check và xác nhận thanh toán. Muốn thu hồi quyền, quản trị viên xóa quyền truy cập bằng cách vô hiệu hóa tài khoản trong Auth; không xóa thành viên có lịch sử.
- Chạy local nếu cần: Node.js 22+, npm install, sao chép .env.example thành .env.local và điền giá trị, npm run dev.
