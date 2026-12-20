@extends('legal.layout')

@section('title', 'Chính sách quyền riêng tư (Privacy Policy)')
@section('description', 'Chính sách quyền riêng tư của ứng dụng học tiếng Nhật Nihongo Flow trên Android và Web.')

@section('content')
  <span class="badge">Privacy Policy &bull; Cập nhật: 20/12/2026</span>
  <h1>Chính sách quyền riêng tư</h1>
  <p class="subtitle">
    Áp dụng cho ứng dụng Android <strong>Nihongo Flow</strong> (<code>com.nihongoflow.nihongo_flow</code>)
    và phiên bản Web tại <strong>https://nihongo.minhnv.work</strong>.
  </p>

  <div class="callout">
    <strong>Tóm tắt nhanh:</strong> Nihongo Flow hoạt động <strong>offline-first</strong> và không yêu cầu đăng nhập để học.
    Chúng tôi <strong>không bán dữ liệu cá nhân</strong>, <strong>không hiển thị quảng cáo</strong> và <strong>không tích hợp SDK theo dõi quảng cáo của bên thứ ba</strong>.
  </div>

  <h2>1. Dữ liệu chúng tôi thu thập (Data We Collect)</h2>
  <p>
    Khi bạn chỉ học ở chế độ khách/offline, toàn bộ tiến độ học tập chỉ được lưu cục bộ trên thiết bị của bạn
    (SQLite trên Android, localStorage trên trình duyệt Web) và không gửi lên máy chủ.
  </p>
  <p>Khi bạn <strong>tự nguyện tạo tài khoản hoặc đăng nhập</strong> (Email/mật khẩu hoặc Google Sign-In) để sao lưu và đồng bộ đa thiết bị, chúng tôi thu thập:</p>
  <table>
    <thead>
      <tr>
        <th>Nhóm dữ liệu</th>
        <th>Chi tiết</th>
        <th>Mục đích sử dụng</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td><strong>Thông tin tài khoản</strong><br />(Personal info)</td>
        <td>Tên hiển thị, địa chỉ email, mã định danh người dùng nội bộ / Google <code>sub</code>, ảnh đại diện (tùy chọn từ Google).</td>
        <td>Xác thực đăng nhập, quản lý tài khoản, gửi email xác minh hoặc đặt lại mật khẩu.</td>
      </tr>
      <tr>
        <td><strong>Tùy chọn &amp; tiến độ học</strong><br />(App activity)</td>
        <td>Cấp độ JLPT đang học, mục tiêu thẻ/ngày, lịch sử ôn tập SRS (FSRS), thống kê ngày học, điểm XP và chuỗi học.</td>
        <td>Đồng bộ và khôi phục tiến độ học giữa Android và Web.</td>
      </tr>
    </tbody>
  </table>

  <h2>2. Dữ liệu chúng tôi KHÔNG thu thập</h2>
  <ul>
    <li>Không thu thập vị trí địa lý (GPS), danh bạ, SMS, cuộc gọi, ảnh/tệp riêng tư hay thông tin thanh toán.</li>
    <li>Không ghi âm micro hay truy cập camera (tính năng phát âm chỉ dùng bộ tổng hợp giọng nói TTS trên thiết bị).</li>
    <li>Không thu thập Advertising ID và không chia sẻ dữ liệu cho mạng quảng cáo hoặc đơn vị phân tích hành vi bên thứ ba.</li>
  </ul>

  <h2>3. Cách bảo vệ và lưu trữ dữ liệu (Security)</h2>
  <ul>
    <li>Toàn bộ dữ liệu trao đổi giữa ứng dụng và máy chủ được mã hóa qua giao thức <strong>HTTPS (TLS)</strong>; ứng dụng Android tắt hoàn toàn kết nối HTTP không mã hóa (<code>usesCleartextTraffic="false"</code>).</li>
    <li>Mật khẩu được băm (hash) một chiều trước khi lưu trữ. Token xác thực được lưu an toàn bằng <strong>Android Keystore / Encrypted storage</strong> (<code>flutter_secure_storage</code>) trên Android và cookie phiên trên trình duyệt Web.</li>
    <li>Khi sử dụng Google Sign-In, ứng dụng chỉ dùng Google ID Token để xác thực tài khoản và không truy cập dữ liệu Google Drive, Gmail hay Danh bạ của bạn.</li>
  </ul>

  <h2>4. Chia sẻ dữ liệu với bên thứ ba</h2>
  <p>
    Chúng tôi <strong>không bán hoặc cho thuê</strong> dữ liệu cá nhân. Dữ liệu chỉ được xử lý bởi hạ tầng cần thiết để vận hành dịch vụ (máy chủ lưu trữ API/CSDL, dịch vụ xác thực Google OAuth khi bạn chọn đăng nhập Google, và dịch vụ gửi email giao dịch khi bạn yêu cầu đặt lại mật khẩu/xác minh email).
  </p>

  <h2>5. Thời gian lưu trữ &amp; Quyền của bạn (Retention &amp; User Rights)</h2>
  <ul>
    <li>Bạn có quyền <strong>xuất dữ liệu học tập</strong> (từ mục Tài khoản trên ứng dụng/Web) và <strong>chỉnh sửa</strong> các cài đặt học tập bất kỳ lúc nào.</li>
    <li>Bạn có quyền <strong>xóa vĩnh viễn tài khoản và toàn bộ dữ liệu đã đồng bộ</strong> ngay trong ứng dụng hoặc xem hướng dẫn tại trang <a href="/delete-account">Xóa tài khoản &amp; dữ liệu</a>.</li>
    <li>Dữ liệu trên máy chủ được xóa ngay khi xác nhận xóa tài khoản; các bản sao lưu hệ thống mã hóa (nếu có) sẽ tự động ghi đè theo chu kỳ tối đa 30 ngày.</li>
  </ul>

  <h2>6. Đối tượng người dùng &amp; Trẻ em</h2>
  <p>
    Nihongo Flow phục vụ người học tiếng Nhật từ 13 tuổi trở lên. Nếu phụ huynh phát hiện trẻ dưới 13 tuổi cung cấp thông tin tài khoản mà chưa có sự đồng ý, vui lòng liên hệ với chúng tôi để xóa bỏ dữ liệu ngay lập tức.
  </p>

  <h2>7. Thay đổi chính sách &amp; Liên hệ (Contact)</h2>
  <p>
    Chính sách này có thể được cập nhật khi bổ sung tính năng mới. Ngày cập nhật luôn được hiển thị ở đầu trang này.
  </p>
  <p>
    Mọi câu hỏi về quyền riêng tư hoặc yêu cầu dữ liệu xin liên hệ:<br />
    <strong>Email:</strong> <a href="mailto:{{ $contactEmail }}">{{ $contactEmail }}</a><br />
    <strong>Website:</strong> <a href="https://nihongo.minhnv.work">https://nihongo.minhnv.work</a>
  </p>

  <a class="cta" href="/delete-account">Xem hướng dẫn xóa tài khoản</a>
  <a class="cta secondary" href="/">Quay lại Nihongo Flow</a>
@endsection
