@extends('legal.layout')

@section('title', 'Xóa tài khoản & dữ liệu (Account Deletion)')
@section('description', 'Hướng dẫn xóa vĩnh viễn tài khoản Nihongo Flow và toàn bộ dữ liệu học tập đã đồng bộ.')

@section('content')
  <span class="badge">Account &amp; Data Deletion &bull; Cập nhật: 20/12/2026</span>
  <h1>Xóa tài khoản &amp; dữ liệu</h1>
  <p class="subtitle">
    Hướng dẫn yêu cầu xóa vĩnh viễn tài khoản <strong>Nihongo Flow</strong>
    (<code>com.nihongoflow.nihongo_flow</code>) và dữ liệu đã đồng bộ trên máy chủ.
  </p>

  <div class="callout warn">
    <strong>Lưu ý quan trọng:</strong> Hành động xóa tài khoản là <strong>vĩnh viễn và không thể hoàn tác</strong>.
    Nếu chỉ muốn tạm ngưng đồng bộ, bạn có thể chọn <em>Đăng xuất</em> thay vì xóa tài khoản.
  </div>

  <h2>Cách 1 — Xóa ngay lập tức trong ứng dụng (Khuyến nghị)</h2>
  <p>Tài khoản và dữ liệu trên máy chủ sẽ bị xóa ngay sau khi xác nhận:</p>
  <ol>
    <li><strong>Trên ứng dụng Android Nihongo Flow:</strong> Mở app → chuyển sang tab <strong>Đồng bộ</strong> → đảm bảo bạn đang đăng nhập → cuộn xuống và chọn <strong>Xóa tài khoản</strong> → bấm xác nhận trong hộp thoại <em>“Xóa tài khoản?”</em>.</li>
    <li><strong>Trên phiên bản Web (https://nihongo.minhnv.work):</strong> Mở trang → vào mục <strong>Đồng bộ</strong> → đăng nhập tài khoản cần xóa → nhấn <strong>Xóa tài khoản</strong> và xác nhận.</li>
  </ol>

  <a class="cta" href="/">Mở Web để đăng nhập &amp; xóa ngay</a>

  <h2>Cách 2 — Gửi yêu cầu xóa qua Email</h2>
  <p>
    Nếu bạn không thể đăng nhập (ví dụ đã gỡ ứng dụng hoặc quên thông tin truy cập), hãy gửi email từ <strong>chính địa chỉ email đã đăng ký</strong> đến:
  </p>
  <div class="callout">
    <strong>Người nhận:</strong> <a href="mailto:{{ $contactEmail }}?subject=Yeu%20cau%20xoa%20tai%20khoan%20Nihongo%20Flow">{{ $contactEmail }}</a><br />
    <strong>Tiêu đề gợi ý:</strong> <code>Yêu cầu xóa tài khoản Nihongo Flow</code><br />
    <strong>Nội dung:</strong> Ghi rõ địa chỉ email tài khoản cần xóa (và xác nhận bạn muốn xóa vĩnh viễn toàn bộ dữ liệu đồng bộ).<br />
    <strong>Thời gian xử lý:</strong> Tối đa <strong>7 ngày làm việc</strong> sau khi xác minh đúng chủ tài khoản.
  </div>

  <h2>Chi tiết dữ liệu được xóa &amp; thời gian lưu trữ</h2>
  <table>
    <thead>
      <tr>
        <th>Loại dữ liệu</th>
        <th>Trạng thái sau khi xóa</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>Hồ sơ tài khoản (tên, email, ảnh đại diện, liên kết Google, cài đặt cấp độ/mục tiêu)</td>
        <td><strong>Xóa vĩnh viễn ngay lập tức</strong> trên cơ sở dữ liệu máy chủ.</td>
      </tr>
      <tr>
        <td>Token truy cập &amp; phiên đăng nhập (Sanctum tokens / Sessions)</td>
        <td><strong>Thu hồi và xóa ngay lập tức</strong> trên mọi thiết bị.</td>
      </tr>
      <tr>
        <td>Dữ liệu học tập đã đồng bộ (thẻ SRS FSRS, lịch sử ôn tập, thống kê ngày, điểm XP)</td>
        <td><strong>Xóa vĩnh viễn theo tài khoản</strong> (cascade delete).</td>
      </tr>
      <tr>
        <td>Dữ liệu lưu cục bộ trên điện thoại/trình duyệt</td>
        <td>Có thể xóa bất cứ lúc nào bằng cách đăng xuất, bấm <em>Đặt lại tiến độ</em> trong mục Đồng bộ, xóa dữ liệu ứng dụng hoặc gỡ cài đặt app.</td>
      </tr>
      <tr>
        <td>Bản sao lưu cơ sở dữ liệu mã hóa (encrypted backups)</td>
        <td>Không được sử dụng lại và tự động xoay vòng/xóa vĩnh viễn trong tối đa <strong>30 ngày</strong>.</td>
      </tr>
    </tbody>
  </table>

  <h2>Cần hỗ trợ thêm?</h2>
  <p>
    Xem thêm <a href="/privacy">Chính sách quyền riêng tư</a> hoặc liên hệ
    <a href="mailto:{{ $contactEmail }}">{{ $contactEmail }}</a>.
  </p>
@endsection
