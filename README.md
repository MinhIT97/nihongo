# Nihongo Flow — Dự án Học Tiếng Nhật (Laravel + MySQL + Flutter + React)

## Cấu trúc dự án

```text
japan/
├── datasets/       # Dữ liệu tiếng Nhật chuẩn JSON dùng chung (Kana, Từ vựng N5, Kanji N5, Ngữ pháp N5)
├── backend/        # Laravel API + Sanctum + MySQL 8.4 (japan_learning)
└── apps/
    ├── mobile/     # Flutter Android App (Offline SQLite + FSRS + Kana Canvas + TTS + Laravel Sync)
    └── web/        # React + TypeScript + Tailwind CSS Web App (đồng bộ 2 chiều với Laravel API)
```

---

## 1. Chạy Laravel Backend API + MySQL

1. Đảm bảo MySQL trên Laragon đang chạy (database `japan_learning` đã được tạo và migrate/seed sẵn).
2. Khởi chạy API server:
   ```powershell
   cd c:\laragon\www\japan\backend
   php artisan serve --host=0.0.0.0 --port=8000
   ```
3. Tài khoản demo có sẵn từ Seeder:
   - Email: `demo@nihongoflow.local`
   - Mật khẩu: `password123`
4. Chạy test Backend:
   ```powershell
   cd c:\laragon\www\japan\backend
   php artisan test
   ```

---

## 2. Chạy React Web App

1. Chạy dev server:
   ```powershell
   cd c:\laragon\www\japan\apps\web
   npm.cmd run dev -- --host 0.0.0.0 --port 5173
   ```
2. Mở trình duyệt tại `http://localhost:5173` (hoặc `http://<IP-LAN>:5173` qua Wi-Fi).
3. Chạy unit tests & production build:
   ```powershell
   cd c:\laragon\www\japan\apps\web
   npm.cmd test
   npm.cmd run build
   ```

---

## 3. Chạy & Build Flutter Android App

> Lưu ý: Nếu `flutter` chưa có trong `PATH`, gọi trực tiếp `C:\flutter\bin\flutter.bat`.

1. Chạy unit tests:
   ```powershell
   cd c:\laragon\www\japan\apps\mobile
   C:\flutter\bin\flutter.bat test
   ```
2. Build file APK cài lên điện thoại Android:
   ```powershell
   cd c:\laragon\www\japan\apps\mobile
   C:\flutter\bin\flutter.bat build apk --debug
   ```
3. Kết nối từ Android App về Laravel API:
   - **Android Emulator**: `http://10.0.2.2:8000`
   - **Điện thoại thật (Wi-Fi LAN)**: `http://<IP-LAN>:8000` (trang tải APK: `/apk`)
