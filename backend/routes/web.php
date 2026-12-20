<?php

use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\Support\Facades\Route;
use Illuminate\View\Middleware\ShareErrorsFromSession;

Route::get('/', function () {
    return response()->json(['status' => 'ok']);
});

$statelessLegal = [
    StartSession::class,
    ShareErrorsFromSession::class,
    PreventRequestForgery::class,
];

$resolveContactEmail = static function (): string {
    $configured = (string) config('mail.from.address', '');
    if ($configured === '' || str_ends_with($configured, '@example.com') || str_ends_with($configured, '.local')) {
        return 'support@nihongo.minhnv.work';
    }

    return $configured;
};

Route::get('/privacy', function () use ($resolveContactEmail) {
    return view('legal.privacy', [
        'contactEmail' => $resolveContactEmail(),
    ]);
})->withoutMiddleware($statelessLegal)->name('legal.privacy');

Route::get('/delete-account', function () use ($resolveContactEmail) {
    return view('legal.delete-account', [
        'contactEmail' => $resolveContactEmail(),
    ]);
})->withoutMiddleware($statelessLegal)->name('legal.delete-account');

if (app()->isLocal()) {
    $statelessWeb = [
        StartSession::class,
        ShareErrorsFromSession::class,
        PreventRequestForgery::class,
    ];

    Route::get('/apk', function () {
        $apkPath = public_path('downloads/nihongo-flow.apk');
        $exists = file_exists($apkPath);
        $sizeMb = $exists ? round(filesize($apkPath) / 1024 / 1024, 1) : 0;

        return response(<<<HTML
<!doctype html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Tải Nihongo Flow APK</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f8f6f2; color: #1e3a5f; margin: 0; padding: 24px; }
    .card { max-width: 440px; margin: 40px auto; background: #fff; border-radius: 18px; padding: 24px; box-shadow: 0 6px 24px rgba(0,0,0,0.06); }
    .btn { display: block; text-align: center; background: #d9534f; color: #fff; text-decoration: none; padding: 14px 18px; border-radius: 12px; font-weight: 700; margin-top: 16px; }
  </style>
</head>
<body>
  <div class="card">
    <h2>Nihongo Flow (Android)</h2>
    <p>File cài đặt APK ({$sizeMb} MB)</p>
    <a class="btn" href="/download-apk">Tải file APK về điện thoại</a>
  </div>
</body>
</html>
HTML
        );
    })->withoutMiddleware($statelessWeb);

    Route::get('/download-apk', function () {
        $path = public_path('downloads/nihongo-flow.apk');
        abort_unless(file_exists($path), 404, 'APK file not found.');

        return response()->download($path, 'nihongo-flow.apk', [
            'Content-Type' => 'application/vnd.android.package-archive',
        ]);
    })->withoutMiddleware($statelessWeb);
}
