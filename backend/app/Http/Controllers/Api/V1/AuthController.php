<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Password;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\TransientToken;

class AuthController extends Controller
{
    public function providers(): JsonResponse
    {
        $clientId = config('services.google.client_id');
        $allowedIds = config('services.google.allowed_client_ids', []);

        return response()->json([
            'google_enabled' => ! empty($clientId) && ! empty($allowedIds),
            'google_client_id' => $clientId ?: null,
        ]);
    }

    private function normalizeEmail(mixed $email): mixed
    {
        return is_string($email) ? mb_strtolower(trim($email)) : $email;
    }

    private function normalizeName(mixed $name): mixed
    {
        return is_string($name) ? trim($name) : $name;
    }

    private function validationMessages(): array
    {
        return [
            'name.required' => 'Vui lòng nhập họ và tên.',
            'name.string' => 'Họ và tên không hợp lệ.',
            'name.min' => 'Họ và tên cần tối thiểu 2 ký tự.',
            'name.max' => 'Họ và tên không được vượt quá 100 ký tự.',
            'email.required' => 'Vui lòng nhập địa chỉ email.',
            'email.string' => 'Địa chỉ email không hợp lệ.',
            'email.email' => 'Địa chỉ email không đúng định dạng.',
            'email.max' => 'Địa chỉ email không được vượt quá 255 ký tự.',
            'email.unique' => 'Email này đã được đăng ký. Vui lòng đăng nhập hoặc dùng email khác.',
            'password.required' => 'Vui lòng nhập mật khẩu.',
            'password.string' => 'Mật khẩu không hợp lệ.',
            'password.min' => 'Mật khẩu cần tối thiểu 8 ký tự.',
            'password.max' => 'Mật khẩu không được vượt quá 128 ký tự.',
            'password.confirmed' => 'Mật khẩu xác nhận không khớp.',
            'token.required' => 'Liên kết đặt lại mật khẩu bị thiếu hoặc không hợp lệ.',
            'token.string' => 'Liên kết đặt lại mật khẩu không hợp lệ.',
            'id_token.required' => 'Thiếu mã xác thực từ Google.',
            'id_token.string' => 'Mã xác thực Google không hợp lệ.',
            'id_token.max' => 'Mã xác thực Google vượt quá giới hạn cho phép.',
            'daily_goal.integer' => 'Mục tiêu mỗi ngày phải là số nguyên.',
            'daily_goal.min' => 'Mục tiêu mỗi ngày tối thiểu là 5 thẻ.',
            'daily_goal.max' => 'Mục tiêu mỗi ngày tối đa là 200 thẻ.',
            'preferred_level.in' => 'Cấp độ JLPT không hợp lệ (chỉ hỗ trợ N5 đến N1).',
            'device_name.max' => 'Tên thiết bị không được vượt quá 100 ký tự.',
        ];
    }

    public function register(Request $request): JsonResponse
    {
        $request->merge([
            'name' => $this->normalizeName($request->input('name')),
            'email' => $this->normalizeEmail($request->input('email')),
        ]);

        $validated = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100'],
            'email' => ['required', 'string', 'email:rfc', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'max:128'],
            'daily_goal' => ['sometimes', 'integer', 'min:5', 'max:200'],
            'preferred_level' => ['sometimes', 'string', 'in:N5,N4,N3,N2,N1'],
            'device_name' => ['sometimes', 'string', 'max:100'],
        ], $this->validationMessages());

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => $validated['password'],
            'daily_goal' => $validated['daily_goal'] ?? 20,
            'preferred_level' => $validated['preferred_level'] ?? 'N5',
        ]);

        try {
            $user->sendEmailVerificationNotification();
        } catch (\Throwable $exception) {
            report($exception);
        }

        if ($request->boolean('session')) {
            return $this->startSession($request, $user, 201);
        }

        $token = $user->createToken($validated['device_name'] ?? 'mobile-app')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => $this->formatUser($user),
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $request->merge([
            'email' => $this->normalizeEmail($request->input('email')),
        ]);

        $validated = $request->validate([
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
            'password' => ['required', 'string', 'max:128'],
            'device_name' => ['sometimes', 'string', 'max:100'],
        ], $this->validationMessages());

        $user = User::where('email', $validated['email'])->first();

        if ($user && ! $user->password) {
            throw ValidationException::withMessages([
                'email' => ['Tài khoản này sử dụng đăng nhập Google. Vui lòng chọn Tiếp tục với Google.'],
            ]);
        }

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['Email hoặc mật khẩu không chính xác.'],
            ]);
        }

        if ($request->boolean('session')) {
            return $this->startSession($request, $user);
        }

        $token = $user->createToken($validated['device_name'] ?? 'mobile-app')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => $this->formatUser($user),
        ]);
    }

    public function googleLogin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'id_token' => ['required', 'string', 'max:8192'],
            'device_name' => ['sometimes', 'string', 'max:100'],
        ], $this->validationMessages());

        $allowedClientIds = config('services.google.allowed_client_ids', []);
        if (empty($allowedClientIds)) {
            return response()->json([
                'message' => 'Đăng nhập Google chưa được kích hoạt trên hệ thống.',
            ], 503);
        }

        try {
            $response = Http::connectTimeout(3)->timeout(8)->get('https://oauth2.googleapis.com/tokeninfo', [
                'id_token' => $validated['id_token'],
            ]);
        } catch (ConnectionException $exception) {
            report($exception);

            return response()->json([
                'message' => 'Dịch vụ xác thực Google tạm thời không khả dụng. Vui lòng thử lại.',
            ], 503);
        }

        if (! $response->ok()) {
            return response()->json([
                'message' => 'Token Google không hợp lệ hoặc đã hết hạn.',
            ], 401);
        }

        $payload = $response->json();
        $aud = (string) ($payload['aud'] ?? '');
        $iss = (string) ($payload['iss'] ?? '');
        $sub = (string) ($payload['sub'] ?? '');
        $email = (string) ($payload['email'] ?? '');
        $emailVerified = filter_var($payload['email_verified'] ?? false, FILTER_VALIDATE_BOOLEAN);

        if (
            ! in_array($aud, $allowedClientIds, true)
            || ! in_array($iss, ['accounts.google.com', 'https://accounts.google.com'], true)
            || $sub === ''
            || $email === ''
            || ! $emailVerified
        ) {
            return response()->json([
                'message' => 'Xác thực tài khoản Google thất bại.',
            ], 401);
        }

        $user = User::query()
            ->where('google_id', $sub)
            ->orWhere('email', $email)
            ->first();

        if ($user) {
            $updates = [];
            if (! $user->google_id) {
                $updates['google_id'] = $sub;
            }
            if (! empty($payload['picture']) && $user->avatar_url !== $payload['picture']) {
                $updates['avatar_url'] = $payload['picture'];
            }
            if (! $user->email_verified_at) {
                $updates['email_verified_at'] = now();
            }
            if ($updates !== []) {
                $user->update($updates);
            }
        } else {
            $user = User::create([
                'name' => (string) ($payload['name'] ?? explode('@', $email)[0]),
                'email' => $email,
                'google_id' => $sub,
                'avatar_url' => $payload['picture'] ?? null,
                'email_verified_at' => now(),
                'daily_goal' => 20,
                'preferred_level' => 'N5',
            ]);
        }

        if ($request->boolean('session')) {
            return $this->startSession($request, $user->fresh());
        }

        $token = $user->createToken($validated['device_name'] ?? 'mobile-app')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => $this->formatUser($user->fresh()),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $accessToken = $request->user()->currentAccessToken();
        if ($accessToken instanceof TransientToken) {
            Auth::guard('web')->logout();
            $request->session()->invalidate();
            $request->session()->regenerateToken();
        } else {
            $accessToken?->delete();
        }

        return response()->json(['message' => 'Đã đăng xuất thành công.']);
    }

    public function exchangeSession(Request $request): JsonResponse
    {
        return $this->startSession($request, $request->user());
    }

    public function sendVerificationLink(Request $request): JsonResponse
    {
        $user = $request->user();
        if ($user->hasVerifiedEmail()) {
            return response()->json(['message' => 'Email đã được xác minh.']);
        }

        try {
            $user->sendEmailVerificationNotification();
        } catch (\Throwable $exception) {
            report($exception);

            return response()->json(['message' => 'Không thể gửi email lúc này. Vui lòng thử lại sau.'], 503);
        }

        return response()->json(['message' => 'Đã gửi liên kết xác minh email.'], 202);
    }

    public function verifyEmail(int $id, string $hash)
    {
        $user = User::findOrFail($id);
        abort_unless(hash_equals(sha1($user->getEmailForVerification()), $hash), 403);

        if (! $user->hasVerifiedEmail()) {
            $user->markEmailAsVerified();
        }

        return redirect()->to(rtrim(config('app.url'), '/').'/?email_verified=1');
    }

    public function sendPasswordResetLink(Request $request): JsonResponse
    {
        $request->merge([
            'email' => $this->normalizeEmail($request->input('email')),
        ]);

        $request->validate(
            ['email' => ['required', 'string', 'email:rfc', 'max:255']],
            $this->validationMessages()
        );

        $status = Password::sendResetLink($request->only('email'));
        if ($status === Password::RESET_LINK_SENT || $status === Password::INVALID_USER) {
            return response()->json([
                'message' => 'Nếu email thuộc tài khoản có mật khẩu, liên kết đặt lại sẽ được gửi.',
            ]);
        }

        return response()->json(['message' => 'Không thể gửi liên kết lúc này. Vui lòng thử lại sau.'], 503);
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $request->merge([
            'email' => $this->normalizeEmail($request->input('email')),
        ]);

        $validated = $request->validate([
            'token' => ['required', 'string'],
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
            'password' => ['required', 'string', 'min:8', 'max:128', 'confirmed'],
        ], $this->validationMessages());

        $status = Password::reset(
            $validated,
            function (User $user, string $password): void {
                $user->forceFill(['password' => $password])->save();
                $user->tokens()->delete();
                DB::table('sessions')->where('user_id', $user->id)->delete();
            }
        );

        if ($status !== Password::PASSWORD_RESET) {
            return response()->json(['message' => 'Liên kết không hợp lệ hoặc đã hết hạn.'], 422);
        }

        return response()->json(['message' => 'Mật khẩu đã được cập nhật. Vui lòng đăng nhập lại.']);
    }

    public function exportData(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'exported_at' => now()->toIso8601String(),
            'user' => $this->formatUser($user),
            'srs_cards' => $user->srsCards()->orderBy('item_type')->orderBy('item_id')->get(),
            'review_logs' => $user->reviewLogs()->orderBy('reviewed_at')->get(),
            'daily_stats' => $user->dailyStats()->orderBy('study_date')->get(),
        ])->header('Cache-Control', 'private, no-store');
    }

    public function deleteAccount(Request $request): JsonResponse
    {
        $user = $request->user();
        $user->tokens()->delete();
        DB::table('sessions')->where('user_id', $user->id)->delete();
        $user->delete();

        return response()->json(['message' => 'Tài khoản và dữ liệu liên quan đã được xóa.']);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'user' => $this->formatUser($request->user()),
        ]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        if ($request->has('name')) {
            $request->merge([
                'name' => $this->normalizeName($request->input('name')),
            ]);
        }

        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'min:2', 'max:100'],
            'daily_goal' => ['sometimes', 'integer', 'min:5', 'max:200'],
            'preferred_level' => ['sometimes', 'string', 'in:N5,N4,N3,N2,N1'],
        ], $this->validationMessages());

        $user = $request->user();
        $user->update($validated);

        return response()->json([
            'user' => $this->formatUser($user->fresh()),
        ]);
    }

    private function formatUser(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'email_verified' => $user->hasVerifiedEmail(),
            'avatar_url' => $user->avatar_url,
            'daily_goal' => $user->daily_goal,
            'preferred_level' => $user->preferred_level,
            'bonus_xp' => (int) ($user->bonus_xp ?? 0),
            'streak_freeze_count' => (int) ($user->streak_freeze_count ?? 1),
        ];
    }

    private function startSession(Request $request, User $user, int $status = 200): JsonResponse
    {
        Auth::guard('web')->login($user);
        $request->session()->regenerate();

        return response()->json([
            'user' => $this->formatUser($user),
        ], $status);
    }
}
