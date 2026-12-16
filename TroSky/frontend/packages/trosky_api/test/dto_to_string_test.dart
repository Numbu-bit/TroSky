// No DTO prints its fields: a stray log line, exception message or crash
// report must never carry a password, token, OTP or personal data
// (build.yaml turns off freezed's generated toString).

import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

void main() {
  const secrets = [
    'S3cret-pass',
    'eyJaccess',
    'eyJrefresh',
    '482913',
    '+233241234567',
    'kofi@example.com',
    'GHA-DL-0482913',
  ];

  void expectClean(Object dto) {
    final text = '$dto';
    for (final s in secrets) {
      expect(text, isNot(contains(s)), reason: '${dto.runtimeType}');
    }
  }

  test('auth requests and tokens print no secrets', () {
    expectClean(
      const LoginRequest(identifier: '+233241234567', password: 'S3cret-pass'),
    );
    expectClean(const OtpLoginRequest(target: '+233241234567', code: '482913'));
    expectClean(const RefreshRequest(refreshToken: 'eyJrefresh'));
    expectClean(
      const TokenPairResponse(
        accessToken: 'eyJaccess',
        refreshToken: 'eyJrefresh',
        expiresIn: 900,
        sessionId: 's',
      ),
    );
  });

  test('user and driver profiles print no personal data', () {
    expectClean(
      UserResponse(
        id: 'u',
        phoneNumber: '+233241234567',
        email: 'kofi@example.com',
        isActive: true,
        phoneVerified: true,
        emailVerified: true,
        roles: const ['driver'],
        createdAt: DateTime.utc(2026),
      ),
    );
    expectClean(
      DriverResponse(
        id: 'd',
        userId: 'u',
        licenseNumber: 'GHA-DL-0482913',
        licenseExpiry: DateTime.utc(2029),
        licenseClass: 'C',
        yearsOfExperience: 9,
        status: ApprovalStatus.approved,
        createdAt: DateTime.utc(2026),
        phoneNumber: '+233241234567',
      ),
    );
  });

  test('a mistyped phone number stays out of the exception text', () {
    expect(
      () => normalizePhoneNumber('024123'),
      throwsA(
        isA<InvalidPhoneNumberException>()
            .having((e) => e.input, 'input', '024123')
            .having((e) => '$e', 'text', isNot(contains('024123'))),
      ),
    );
  });
}
