import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/api/field_api.dart';
import 'package:staff_app/core/providers.dart';

import '../flows/helpers.dart';

/// Owner report 2026-12-03: on mobile data the Admin tab said "needs internet" while the phone was online. Only a
/// missing connection is offline; a timeout or a 5xx is still retried by the outbox but is not "offline".
void main() {
  final o = RequestOptions(path: '/x');

  test('the kind of each failure', () {
    expect(ApiException.from(DioException.connectionError(requestOptions: o, reason: 'no route')).kind, ApiFailureKind.offline);
    expect(ApiException.from(DioException.connectionTimeout(timeout: const Duration(seconds: 15), requestOptions: o)).kind, ApiFailureKind.timeout);
    expect(ApiException.from(DioException.receiveTimeout(timeout: const Duration(seconds: 30), requestOptions: o)).kind, ApiFailureKind.timeout);
    final r503 = ApiException.from(DioException.badResponse(statusCode: 503, requestOptions: o, response: Response(requestOptions: o, statusCode: 503, data: {'code': 'ERP_UNAVAILABLE'})));
    expect((r503.kind, r503.isNetwork, r503.isOffline), (ApiFailureKind.server, true, false));
    final r422 = ApiException.from(DioException.badResponse(statusCode: 422, requestOptions: o, response: Response(requestOptions: o, statusCode: 422)));
    expect((r422.kind, r422.isNetwork), (ApiFailureKind.client, false));
  });

  test('every failure without a response stays retryable for the outbox', () {
    for (final e in [DioException.connectionError(requestOptions: o, reason: 'x'), DioException.receiveTimeout(timeout: Duration.zero, requestOptions: o)]) {
      final a = ApiException.from(e);
      expect((a.isNetwork, a.isRetryable), (true, true));
    }
  });

  test('an exception made by hand keeps its meaning (older callers and tests)', () {
    expect(ApiException(isNetwork: true).kind, ApiFailureKind.offline);
    expect(ApiException(statusCode: 500, isNetwork: true).kind, ApiFailureKind.server);
    expect(ApiException(statusCode: 404).kind, ApiFailureKind.client);
  });

  group('sync engine', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() => h.dispose());

    test('a failing server keeps the phone "online"; only no connection makes it offline', () async {
      await h.signIn();
      final engine = h.read(syncEngineProvider);
      h.api.serverDown = true;
      await engine.syncNow();
      expect(engine.current.online, isTrue);
      expect(engine.current.lastErrorCode, 'ERP_UNAVAILABLE');

      h.api.serverDown = false;
      h.api.slow = true;
      await engine.syncNow();
      expect(engine.current.online, isTrue, reason: 'slow mobile data is not offline');

      h.api.slow = false;
      h.api.offline = true;
      await engine.syncNow();
      expect(engine.current.online, isFalse);
    });
  });
}
