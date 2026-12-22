import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/entry/auth/presentation/failure_messages.dart';
import 'package:mobile/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();

  String message(int seconds) =>
      rateLimitedMessage(l10n, Duration(seconds: seconds));

  test('under a minute, the wait is in seconds', () {
    expect(message(30), 'Too many tries. Wait 30 s and try again.');
    expect(message(59), 'Too many tries. Wait 59 s and try again.');
  });

  test('from a minute, whole minutes, rounded up', () {
    expect(message(60), 'Too many tries. Wait a minute and try again.');
    expect(message(61), 'Too many tries. Wait 2 minutes and try again.');
    expect(message(300), 'Too many tries. Wait 5 minutes and try again.');
    expect(message(3599), 'Too many tries. Wait 60 minutes and try again.');
  });

  test('from an hour (sign-up\'s limit), whole hours, rounded up', () {
    expect(message(3600), 'Too many tries. Wait an hour and try again.');
    expect(message(3601), 'Too many tries. Wait 2 hours and try again.');
    expect(message(7200), 'Too many tries. Wait 2 hours and try again.');
  });
}
