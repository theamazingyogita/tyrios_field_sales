import 'dart:convert';
import 'dart:typed_data';

import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTokenStorage implements TokenStorage {
  AuthToken? token = const AuthToken(
    accessToken: 'old-token',
    refreshToken: 'refresh-token',
  );

  @override
  Future<AuthToken?> read() async => token;

  @override
  Future<void> write(AuthToken newToken) async {
    token = newToken;
  }

  @override
  Future<void> delete() async {
    token = null;
  }
}

class FakeServer implements HttpClientAdapter {
  int refreshCalls = 0;
  int leadsCalls = 0;
  int refreshStatus = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/auth/refresh') {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (refreshStatus != 200) {
        return _json(refreshStatus, {'message': 'refresh failed'});
      }
      return _json(200, {
        'accessToken': 'new-token',
        'refreshToken': 'new-refresh-token',
      });
    }

    leadsCalls++;
    if (options.headers['Authorization'] == 'Bearer new-token') {
      return _json(200, []);
    }
    return _json(401, {'message': 'token expired'});
  }

  ResponseBody _json(int status, Object body) {
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FakeTokenStorage storage;
  late FakeServer server;
  late ApiClient client;
  late int logoutCalls;

  setUp(() {
    storage = FakeTokenStorage();
    server = FakeServer();
    logoutCalls = 0;
    client = ApiClient(
      baseUrl: 'https://test.api',
      refreshPath: '/auth/refresh',
      tokenStorage: storage,
      httpClientAdapter: server,
      onSessionExpired: () => logoutCalls++,
    );
  });

  Future<ApiResult<dynamic>> getLeads() {
    return client.get('/leads', parse: (json) => json);
  }

  test('refreshes the token on 401 and retries the request', () async {
    final result = await getLeads();

    expect(result, isA<ApiSuccess>());
    expect(server.refreshCalls, 1);
    expect(server.leadsCalls, 2);
    expect(storage.token?.accessToken, 'new-token');
  });

  test('calls refresh only once when many requests fail together', () async {
    final results = await Future.wait([getLeads(), getLeads(), getLeads()]);

    expect(results, everyElement(isA<ApiSuccess>()));
    expect(server.refreshCalls, 1);
  });

  test('logs out when the refresh token is rejected', () async {
    server.refreshStatus = 401;

    final result = await getLeads();

    expect(result, isA<ApiFailure>());
    expect(storage.token, isNull);
    expect(logoutCalls, 1);
  });

  test('keeps the session when refresh fails with a server error', () async {
    server.refreshStatus = 500;

    final result = await getLeads();

    expect(result, isA<ApiFailure>());
    expect(storage.token, isNotNull);
    expect(logoutCalls, 0);
  });
}
