import 'package:coolcare_mobile/core/network/api_exception.dart';
import 'package:coolcare_mobile/features/auth/controllers/auth_controller.dart';
import 'package:coolcare_mobile/features/auth/models/auth_user.dart';
import 'package:coolcare_mobile/features/auth/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('login transitions to authenticated and exposes user', () async {
    final controller = AuthController(_FakeAuthRepository());
    await controller.initialize();

    final success = await controller.login(
      email: 'customer@coolcare.test',
      password: 'CoolCare@123',
    );

    expect(success, isTrue);
    expect(controller.status, AuthStatus.authenticated);
    expect(controller.user?.role, 'CUSTOMER');
  });

  test('logout clears authenticated user', () async {
    final controller = AuthController(_FakeAuthRepository());
    await controller.login(
      email: 'customer@coolcare.test',
      password: 'CoolCare@123',
    );

    await controller.logout();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.user, isNull);
  });

  test(
    'replaced session clears the old device without a manual logout',
    () async {
      final repository = _FakeAuthRepository();
      final controller = AuthController(repository);
      await controller.login(
        email: 'customer@coolcare.test',
        password: 'CoolCare@123',
      );
      repository.refreshError = const ApiException(
        statusCode: 401,
        code: 'SESSION_REPLACED',
        message: 'Tài khoản đã đăng nhập trên thiết bị khác.',
      );

      await controller.refreshSession();

      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.user, isNull);
      expect(controller.sessionNotice, 'sessionReplaced');
      expect(repository.localSessionCleared, isTrue);
    },
  );

  test('register requires email verification before authenticating', () async {
    final controller = AuthController(_FakeAuthRepository());

    final success = await controller.register(
      fullName: 'Customer Demo',
      email: 'customer@coolcare.test',
      password: 'CoolCare@123',
    );

    expect(success, isTrue);
    expect(controller.status, isNot(AuthStatus.authenticated));
    expect(
      await controller.verifyRegistrationEmail(
        email: 'customer@coolcare.test',
        otp: '123456',
      ),
      isTrue,
    );
    expect(controller.status, AuthStatus.authenticated);
  });

  test('Google login authenticates the verified customer', () async {
    final controller = AuthController(_FakeAuthRepository());

    final success = await controller.loginWithGoogle();

    expect(success, isTrue);
    expect(controller.status, AuthStatus.authenticated);
    expect(controller.user?.email, 'customer@coolcare.test');
  });

  test('duplicate profile phone leaves the avatar unchanged and shows support', () async {
    final repository = _FakeAuthRepository()
      ..profileError = const ApiException(
        code: 'PHONE_ALREADY_IN_USE', statusCode: 409,
        message: 'Số đã được sử dụng. Liên hệ coolcare274@gmail.com.',
      );
    final controller = AuthController(repository);
    final saved = await controller.updateProfile(
      fullName: 'Customer Demo', phone: '0901234567', avatarChanged: true,
    );
    expect(saved, isFalse);
    expect(repository.avatarUpdated, isFalse);
    expect(controller.errorMessage, contains('coolcare274@gmail.com'));
  });

  test('Customer Login UTCID02 leaves failed login unauthenticated', () async {
    final repository = _FakeAuthRepository()
      ..loginError = const ApiException(message: 'Invalid credentials');
    final controller = AuthController(repository);

    expect(
      await controller.login(email: 'wrong@example.test', password: 'bad'),
      isFalse,
    );
    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.user, isNull);
    expect(controller.errorMessage, 'Invalid credentials');
    expect(controller.isBusy, isFalse);
  });

  test(
    'Google Login UTCID02 leaves failed Google login unauthenticated',
    () async {
      final repository = _FakeAuthRepository()
        ..googleError = const ApiException(message: 'Google sign-in cancelled');
      final controller = AuthController(repository);

      expect(await controller.loginWithGoogle(), isFalse);
      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.user, isNull);
      expect(controller.errorMessage, 'Google sign-in cancelled');
      expect(controller.isBusy, isFalse);
    },
  );

  test('forgot password completes OTP and reset sequence', () async {
    final repository = _FakeAuthRepository();
    final controller = AuthController(repository);

    expect(
      await controller.requestPasswordReset('customer@coolcare.test'),
      isTrue,
    );
    final resetToken = await controller.verifyResetOtp(
      email: 'customer@coolcare.test',
      otp: '123456',
    );
    expect(resetToken, 'reset-token');
    expect(
      await controller.resetPassword(
        resetToken: resetToken!,
        newPassword: 'NewPassword@123',
      ),
      isTrue,
    );
    expect(repository.passwordReset, isTrue);
  });
}

class _FakeAuthRepository implements AuthRepository {
  bool passwordReset = false;
  bool localSessionCleared = false;
  ApiException? refreshError;
  ApiException? loginError;
  ApiException? googleError;
  ApiException? profileError;
  bool avatarUpdated = false;

  static const _user = AuthUser(
    id: 'user-id',
    email: 'customer@coolcare.test',
    fullName: 'Customer Demo',
    role: 'CUSTOMER',
  );

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    if (loginError case final error?) throw error;
    return const AuthSession(token: 'token', user: _user);
  }

  @override
  Future<AuthSession> loginWithGoogle() async {
    if (googleError case final error?) throw error;
    return const AuthSession(token: 'google-token', user: _user);
  }

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearLocalSession() async {
    localSessionCleared = true;
  }

  @override
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {}

  @override
  Future<AuthSession> verifyRegistrationEmail({
    required String email,
    required String otp,
  }) async {
    return const AuthSession(token: 'token', user: _user);
  }

  @override
  Future<void> resendRegistrationEmailVerification({
    required String email,
  }) async {}

  @override
  Future<void> requestPasswordReset({required String email}) async {}

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    passwordReset = true;
  }

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthSession> refreshSession() async {
    if (refreshError != null) throw refreshError!;
    return const AuthSession(token: 'token', user: _user);
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    return 'reset-token';
  }

  @override
  Future<AuthUser> updateProfile({
    required String fullName,
    String? phone,
    String? dateOfBirth,
    String? gender,
  }) async {
    if (profileError case final error?) throw error;
    return AuthUser(
      id: _user.id,
      email: _user.email,
      fullName: fullName,
      role: _user.role,
      phone: phone,
      dateOfBirth: dateOfBirth,
      gender: gender,
    );
  }

  @override
  Future<AuthUser> updateAvatar({required String? avatarUrl}) async {
    avatarUpdated = true;
    return _user;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}
