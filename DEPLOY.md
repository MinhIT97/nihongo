# Hướng dẫn Deploy Production (Docker + Android APK)

## 1. Danh sách Port mặc định cần kiểm tra trên Server

Đã tránh trùng với `englishClass` (`8080`, `3307`), `gymmap` (`8081`, `3308`, `6380`) và `workLens` (`8085`, `3309`, `6381`, `6061`, `172.16.40.0/24`):

| Thành phần | Port mặc định | Bind | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Web + API (Nginx)** | **`8096`** | `0.0.0.0:8096` | Phục vụ cả React Web (`/`) và Laravel API (`/api/*`) trên cùng 1 port |
| **MySQL 8.0** | **`3315`** | `127.0.0.1:3315` | Chỉ bind localhost trên server, không lộ ra ngoài |
| **Docker Subnet** | **`172.16.50.0/24`** | Bridge network | Tách riêng với `workLens` (`172.16.40.0/24`) |

Kiểm tra port đang sử dụng trên Linux server trước khi chạy:
```bash
ss -tulnp | grep -E ':(8096|3315)\b'
```
Nếu muốn đổi port khác, chỉ cần sửa `APP_HTTP_PORT` / `DB_FORWARD_PORT` trong file `.env`.

---

## 2. Deploy Docker trên Server

1. Tạo file `.env` từ mẫu và sinh `APP_KEY`:
   ```bash
   cp .env.example .env
   # Điền APP_URL, DB_PASSWORD, DB_ROOT_PASSWORD và APP_KEY (base64:...)
   ```
   Có thể tạo nhanh `APP_KEY` bằng:
   ```bash
   docker run --rm php:8.4-cli-alpine php -r "echo 'base64:'.base64_encode(random_bytes(32)).PHP_EOL;"
   ```
2. Build & khởi chạy toàn bộ stack (tự động migrate MySQL + seed dữ liệu kana/kanji/vocab/grammar, không seed tài khoản demo):
   ```bash
   docker compose up -d --build
   ```
   *(Nếu có dùng Cloudflare Tunnel riêng, chạy thêm `--profile tunnel` sau khi điền `CLOUDFLARE_TUNNEL_TOKEN`.)*
3. Kiểm tra trạng thái container:
   ```bash
   docker compose ps
   curl -fsS http://127.0.0.1:8096/api/v1/health
   ```

---

## 3. Build Android App (Production Release APK)

Release APKs must use a production keystore, never the debug key. Keep the keystore outside the repository and set `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD` before building. Do not commit the keystore or its passwords.

Khi build APK cho người dùng thật, truyền domain production qua `--dart-define` (ứng dụng sẽ ẩn hoàn toàn phần cấu hình máy chủ và tài khoản demo):

```powershell
cd c:\laragon\www\japan\apps\mobile
C:\flutter\bin\flutter.bat build apk --release --dart-define=API_BASE_URL=https://nihongo.minhnv.work
```
File xuất ra tại: `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`.

---

## 4. Backup MySQL mã hóa

`scripts/deploy/release.sh` cài `backup.sh` vào thư mục deploy. Trên máy chủ, cài Docker Compose, GPG và `gzip`, import public key nhận backup vào keyring (giữ private key giải mã ngoài máy chủ), rồi cấu hình lịch cron với:

```bash
DEPLOY_ROOT=/opt/nihongoflow
BACKUP_DIR=/mnt/backup/nihongoflow
BACKUP_GPG_RECIPIENT=backup@example.com
BACKUP_RETENTION_DAYS=30
```

`BACKUP_DIR` phải nằm ngoài `DEPLOY_ROOT` và trên ổ lưu trữ riêng. Ví dụ cron chạy hằng ngày lúc 02:00:

```cron
0 2 * * * DEPLOY_ROOT=/opt/nihongoflow BACKUP_DIR=/mnt/backup/nihongoflow BACKUP_GPG_RECIPIENT=backup@example.com BACKUP_RETENTION_DAYS=30 /opt/nihongoflow/backup.sh >> /var/log/nihongoflow-backup.log 2>&1
```

Script tạo bản dump nén, mã hóa và checksum, sau đó tự xóa các bản cục bộ quá hạn. Cấu hình đồng bộ thư mục backup sang vùng lưu trữ offsite bằng công cụ của hạ tầng. Giữ private key giải mã ở nơi độc lập với máy chủ production.

Khôi phục sau khi kiểm tra checksum và xác nhận đúng private key:

```bash
gpg --decrypt /mnt/backup/nihongoflow/nihongoflow-mysql-<timestamp>.sql.gz.gpg \
  | gunzip \
  | docker compose --env-file /opt/nihongoflow/.env -f /opt/nihongoflow/docker-compose.release.yml exec -T db sh -ec 'export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"; exec mysql --user=root "$MYSQL_DATABASE"'
```

---

## 5. Email xác minh và khôi phục mật khẩu

Điền `MAIL_SCHEME`, `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD`, `MAIL_FROM_ADDRESS` trong `.env` production bằng thông tin SMTP của nhà cung cấp; không commit thông tin xác thực. Email đăng ký và khôi phục mật khẩu sẽ không gửi được cho tới khi cấu hình SMTP hợp lệ.

---

## 6. Tự động Test, Build & Deploy qua GitHub Actions

Workflow tại [deploy.yml](.github/workflows/deploy.yml) được thiết kế theo mô hình **immutable GHCR images** giống `gymmap`:
1. **`test-backend-web` & `test-mobile`**: Chạy MySQL 8.0 CI, `php artisan migrate`, `JapaneseDatasetSeeder`, `php artisan test`, `pint --test`, React `vitest` / `oxlint` / `vite build`, và `flutter test`.
2. **`build`**: Đẩy 2 Docker image (`app` và `web`) lên `ghcr.io` gắn digest `@sha256`.
3. **`deploy`** *(tùy chọn, chạy trên `self-hosted` runner)*: Chỉ chạy khi bật Repository Variables trong GitHub:
   - `NIHONGOFLOW_DEPLOY_ENABLED`: `true`
   - `NIHONGOFLOW_DEPLOY_ROOT`: thư mục chứa `.env` trên server (ví dụ `/opt/nihongoflow`)
   - `NIHONGOFLOW_HTTP_PORT`: `8096` (mặc định)

---

## 7. Cấu hình Đăng nhập Google (Web + Android)

1. Vào **Google Cloud Console → APIs & Services → Credentials**:
   - Tạo **OAuth 2.0 Client ID (Web application)**:
     - Authorized JavaScript origins: `https://nihongo.minhnv.work` (và `http://localhost:5173` nếu test local).
     - Copy **Client ID** (`xxxx.apps.googleusercontent.com`).
   - Tạo thêm **OAuth 2.0 Client ID (Android)**:
     - Package name: `com.nihongoflow.nihongo_flow`
     - SHA-1 certificate fingerprint: lấy từ keystore ký APK của bạn.
2. Điền vào file `.env` trên server:
   ```env
   GOOGLE_CLIENT_ID=xxxx.apps.googleusercontent.com
   GOOGLE_ALLOWED_CLIENT_IDS=xxxx.apps.googleusercontent.com
   ```
   *(Cả Web và Android đều lấy `id_token` theo Web Client ID này nên chỉ cần 1 giá trị ở `GOOGLE_CLIENT_ID`; nếu cần chấp nhận thêm Client ID khác, cách nhau bởi dấu phẩy trong `GOOGLE_ALLOWED_CLIENT_IDS`.)*
