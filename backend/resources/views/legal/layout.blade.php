<!doctype html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>@yield('title') — Nihongo Flow</title>
  <meta name="description" content="@yield('description')" />
  <meta name="robots" content="index, follow" />
  <link rel="icon" href="/app_icon.png" />
  <style>
    :root {
      --indigo: #14213d;
      --indigo-soft: #223661;
      --vermilion: #d94e41;
      --matcha: #237a57;
      --amber: #b87a1e;
      --washi: #f6f3ec;
      --surface: #ffffff;
      --border: #eae3d5;
      --muted: #5c687c;
    }

    * { box-sizing: border-box; }

    body {
      margin: 0;
      font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
      background: var(--washi);
      color: var(--indigo);
      line-height: 1.68;
      -webkit-font-smoothing: antialiased;
    }

    .topbar {
      background: linear-gradient(135deg, #121e38 0%, #1f3864 100%);
      color: #fff;
      padding: 28px 20px;
      border-bottom: 4px solid var(--vermilion);
    }

    .topbar-inner {
      max-width: 860px;
      margin: 0 auto;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 14px;
    }

    .brand {
      display: inline-flex;
      align-items: center;
      gap: 12px;
      color: #fff;
      text-decoration: none;
      font-weight: 800;
      font-size: 18px;
      letter-spacing: -0.02em;
    }

    .brand-mark {
      width: 40px;
      height: 40px;
      border-radius: 12px;
      background: rgba(255, 255, 255, 0.12);
      border: 1px solid rgba(255, 255, 255, 0.22);
      display: inline-flex;
      align-items: center;
      justify-content: center;
      font-size: 20px;
      font-weight: 900;
    }

    .brand img {
      width: 40px;
      height: 40px;
      border-radius: 12px;
      object-fit: cover;
      background: #14213d;
    }

    .top-nav {
      display: flex;
      flex-wrap: wrap;
      gap: 8px;
    }

    .top-nav a {
      color: rgba(255, 255, 255, 0.9);
      text-decoration: none;
      font-size: 13px;
      font-weight: 700;
      padding: 7px 13px;
      border-radius: 999px;
      border: 1px solid rgba(255, 255, 255, 0.22);
      background: rgba(255, 255, 255, 0.06);
    }

    .top-nav a.active,
    .top-nav a:hover {
      background: var(--vermilion);
      border-color: var(--vermilion);
      color: #fff;
    }

    .container {
      max-width: 860px;
      margin: 28px auto 48px;
      padding: 0 18px;
    }

    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 24px;
      padding: 32px 28px;
      box-shadow: 0 12px 32px rgba(20, 33, 61, 0.06);
    }

    .badge {
      display: inline-block;
      background: rgba(217, 78, 65, 0.12);
      color: var(--vermilion);
      font-size: 12px;
      font-weight: 800;
      padding: 4px 12px;
      border-radius: 999px;
      margin-bottom: 10px;
    }

    h1 {
      margin: 0 0 6px;
      font-size: 28px;
      line-height: 1.25;
      letter-spacing: -0.02em;
    }

    .subtitle {
      margin: 0 0 22px;
      color: var(--muted);
      font-size: 14px;
      font-weight: 600;
    }

    h2 {
      margin: 28px 0 10px;
      padding-top: 18px;
      border-top: 1px solid var(--border);
      font-size: 18px;
      color: var(--indigo);
    }

    p { margin: 0 0 12px; font-size: 15px; }
    ul, ol { margin: 0 0 14px; padding-left: 22px; font-size: 15px; }
    li { margin-bottom: 6px; }

    .callout {
      background: #faf8f3;
      border: 1px solid var(--border);
      border-left: 4px solid var(--matcha);
      border-radius: 14px;
      padding: 14px 16px;
      margin: 16px 0;
      font-size: 14px;
    }

    .callout.warn {
      border-left-color: var(--vermilion);
      background: #fff7f6;
    }

    table {
      width: 100%;
      border-collapse: collapse;
      margin: 14px 0 18px;
      font-size: 14px;
    }

    th, td {
      border: 1px solid var(--border);
      padding: 10px 12px;
      text-align: left;
      vertical-align: top;
    }

    th {
      background: #faf8f3;
      font-weight: 800;
      color: var(--indigo);
    }

    .cta {
      display: inline-block;
      background: var(--vermilion);
      color: #fff;
      text-decoration: none;
      font-weight: 800;
      font-size: 14px;
      padding: 11px 18px;
      border-radius: 12px;
      margin-top: 6px;
    }

    .cta.secondary {
      background: var(--indigo);
      margin-left: 8px;
    }

    .footer {
      max-width: 860px;
      margin: 0 auto 36px;
      padding: 0 18px;
      text-align: center;
      color: var(--muted);
      font-size: 13px;
    }

    .footer a {
      color: var(--indigo);
      font-weight: 700;
      text-decoration: none;
      margin: 0 8px;
    }

    .footer a:hover { text-decoration: underline; }

    @media (max-width: 600px) {
      .card { padding: 22px 18px; border-radius: 18px; }
      h1 { font-size: 23px; }
      .cta.secondary { margin-left: 0; margin-top: 8px; }
    }
  </style>
</head>
<body>
  <header class="topbar">
    <div class="topbar-inner">
      <a class="brand" href="/">
        <span class="brand-mark">あ</span>
        <span>Nihongo Flow</span>
      </a>
      <nav class="top-nav" aria-label="Điều hướng pháp lý">
        <a href="/privacy" class="@if(request()->is('privacy')) active @endif">Chính sách bảo mật</a>
        <a href="/delete-account" class="@if(request()->is('delete-account')) active @endif">Xóa tài khoản</a>
        <a href="/">Mở ứng dụng</a>
      </nav>
    </div>
  </header>

  <main class="container">
    <article class="card">
      @yield('content')
    </article>
  </main>

  <footer class="footer">
    <div>
      <a href="/privacy">Chính sách quyền riêng tư</a> ·
      <a href="/delete-account">Xóa tài khoản &amp; dữ liệu</a> ·
      <a href="mailto:{{ $contactEmail }}">{{ $contactEmail }}</a>
    </div>
    <p style="margin-top:8px;">&copy; {{ date('Y') }} Nihongo Flow. Tất cả quyền được bảo lưu.</p>
  </footer>
</body>
</html>
