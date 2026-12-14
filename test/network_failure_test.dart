import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gotrue/gotrue.dart';
import 'package:http/http.dart';
import 'package:pawpal/core/network/network_failure.dart';

void main() {
  test('recognises network-class failures', () {
    expect(isNetworkFailure(const SocketException('Failed host lookup')),
        isTrue);
    expect(isNetworkFailure(ClientException('failed')), isTrue);
    expect(isNetworkFailure(TimeoutException('timed out')), isTrue);
    expect(isNetworkFailure(AuthRetryableFetchException()),
        isTrue); // expired-token refresh on a paused project
  });

  test('rejects genuine errors', () {
    expect(isNetworkFailure(StateError('boom')), isFalse);
    expect(isNetworkFailure(ArgumentError('bad input')), isFalse);
  });
}
