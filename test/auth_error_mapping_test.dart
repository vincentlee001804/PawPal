import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps known auth codes to friendly messages', () {
    expect(
      friendlyAuthError(const AuthException('x',
          statusCode: '400', code: 'invalid_credentials')),
      'Wrong email or password.',
    );
    expect(
      friendlyAuthError(
          const AuthException('x', code: 'over_email_send_rate_limit')),
      contains('wait a minute'),
    );
    expect(
      friendlyAuthError(
          const AuthException('x', code: 'user_already_exists')),
      contains('already exists'),
    );
    expect(
      friendlyAuthError(const AuthException('x', code: 'email_not_confirmed')),
      contains('confirm your email'),
    );
  });

  test('network failures map to a connection message', () {
    expect(friendlyAuthError(const SocketException('Failed host lookup')),
        contains('connection'));
  });

  test('unknown errors get the generic message, never raw exceptions', () {
    expect(friendlyAuthError(StateError('boom')),
        'Something went wrong — please try again.');
    expect(friendlyAuthError(const AuthException('raw', statusCode: '500')),
        'Something went wrong — please try again.');
  });
}
