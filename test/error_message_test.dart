import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/network/error_message.dart';

void main() {
  test('Postgres 23505 conflict maps to friendly time message without SQL details', () {
    const raw =
        'PostgrestException(message: duplicate key value violates unique constraint "care_occurrences_activity_id_due_at_key", code: 23505, details: Conflict, hint: null)';
    final msg = cleanErrorMessage(raw);
    expect(msg, contains('already has an entry'));
    expect(msg, isNot(contains('PostgrestException')));
    expect(msg, isNot(contains('care_occurrences')));
    expect(msg, isNot(contains('23505')));
  });

  test('Postgres 23502 not-null maps to friendly missing-details message', () {
    const raw =
        'PostgrestException(message: null value in column "pet_id" of relation "care_occurrences" violates not-null constraint, code: 23502, details: Bad Request, hint: null)';
    final msg = cleanErrorMessage(raw);
    expect(msg, contains('required details'));
    expect(msg, isNot(contains('pet_id')));
    expect(msg, isNot(contains('care_occurrences')));
  });

  test('StateError and Bad state prefixes plus FR codes are stripped', () {
    expect(
      cleanErrorMessage('Bad state: Offline — editing needs internet (FR-OFF-02). Your saved data is still visible.'),
      'Offline — editing needs internet. Your saved data is still visible.',
    );
    expect(
      cleanErrorMessage(StateError('Offline — editing needs internet')),
      'Offline — editing needs internet',
    );
    expect(cleanErrorMessage(Exception('boom')), 'boom');
  });

  test('network failures map to connection message', () {
    expect(
      cleanErrorMessage(const SocketException('Failed host lookup')),
      'Connection problem. Check your internet and try again.',
    );
    expect(
      cleanErrorMessage(TimeoutException('timed out')),
      'Connection problem. Check your internet and try again.',
    );
  });
}
