import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'mock_tokens.dart';
import 'sample_leads.dart';

class MockApiAdapter implements HttpClientAdapter {
  MockApiAdapter({
    required this.isOnline,
    this.failureRate = 0.1,
    this.latency = const Duration(milliseconds: 400),
    this.accessTokenLifetime = const Duration(seconds: 60),
    Random? random,
  }) : _random = random ?? Random(),
       _leads = {
         for (final lead in sampleLeads)
           lead['id'] as String: Map<String, dynamic>.of(lead),
       };

  final Future<bool> Function() isOnline;
  final double failureRate;
  final Duration latency;
  final Duration accessTokenLifetime;
  final Random _random;
  final Map<String, Map<String, dynamic>> _leads;

  static const _password = 'Pass@123';
  static const _pageSize = 20;
  static const _refreshTokenLifetime = Duration(days: 7);
  static const _users = {
    'rep1@tyrios.test': {'id': 'rep1', 'role': 'rep'},
    'rep2@tyrios.test': {'id': 'rep2', 'role': 'rep'},
    'manager@tyrios.test': {'id': 'manager', 'role': 'manager'},
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future<void>.delayed(latency);

    if (!await isOnline()) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'No internet connection',
      );
    }

    if (_random.nextDouble() < failureRate) {
      return _json(500, {'message': 'Random server error'});
    }

    final method = options.method.toUpperCase();
    final path = options.uri.path;
    final body = options.data is Map
        ? Map<String, dynamic>.from(options.data as Map)
        : <String, dynamic>{};

    if (method == 'POST' && path == '/auth/token') return _login(body);
    if (method == 'POST' && path == '/auth/refresh') return _refresh(body);

    final user = _currentUser(options);
    if (user == null) return _json(401, {'message': 'Token expired'});

    if (method == 'GET' && path == '/leads') {
      return _getLeads(user, options.uri.queryParameters);
    }
    if (method == 'POST' && path == '/leads') return _createLead(user, body);
    if (method == 'PATCH' && path.startsWith('/leads/')) {
      return _updateLead(user, path.substring('/leads/'.length), body);
    }
    return _json(404, {'message': 'Not found'});
  }

  @override
  void close({bool force = false}) {}

  ResponseBody _login(Map<String, dynamic> body) {
    final email = (body['email'] as String? ?? '').toLowerCase();
    final user = _users[email];
    if (user == null || body['password'] != _password) {
      return _json(401, {'message': 'Invalid email or password'});
    }
    return _json(200, _tokensFor(user['id']!, email, user['role']!));
  }

  ResponseBody _refresh(Map<String, dynamic> body) {
    final claims = MockTokens.verify(
      body['refreshToken'] as String?,
      type: 'refresh',
    );
    if (claims == null) {
      return _json(401, {'message': 'Refresh token expired'});
    }
    return _json(
      200,
      _tokensFor(
        claims['sub'] as String,
        claims['email'] as String,
        claims['role'] as String,
      ),
    );
  }

  Map<String, String> _tokensFor(String userId, String email, String role) {
    return {
      'accessToken': MockTokens.create(
        userId: userId,
        email: email,
        role: role,
        type: 'access',
        lifetime: accessTokenLifetime,
      ),
      'refreshToken': MockTokens.create(
        userId: userId,
        email: email,
        role: role,
        type: 'refresh',
        lifetime: _refreshTokenLifetime,
      ),
    };
  }

  Map<String, dynamic>? _currentUser(RequestOptions options) {
    final header = options.headers['Authorization'] as String?;
    if (header == null || !header.startsWith('Bearer ')) return null;
    return MockTokens.verify(header.substring('Bearer '.length), type: 'access');
  }

  bool _isManager(Map<String, dynamic> user) => user['role'] == 'manager';

  bool _isClosed(Object? status) => status == 'won' || status == 'lost';

  ResponseBody _getLeads(
    Map<String, dynamic> user,
    Map<String, String> query,
  ) {
    final page = int.tryParse(query['page'] ?? '') ?? 1;
    final search = (query['q'] ?? '').trim().toLowerCase();

    final visible = _leads.values
        .where((lead) => _isManager(user) || lead['assignedTo'] == user['sub'])
        .where(
          (lead) => (lead['name'] as String).toLowerCase().contains(search),
        )
        .toList()
      ..sort(
        (a, b) => DateTime.parse(
          b['updatedAt'] as String,
        ).compareTo(DateTime.parse(a['updatedAt'] as String)),
      );

    final start = (page - 1) * _pageSize;
    return _json(200, {
      'items': visible.skip(start).take(_pageSize).toList(),
      'page': page,
      'hasMore': start + _pageSize < visible.length,
    });
  }

  ResponseBody _createLead(
    Map<String, dynamic> user,
    Map<String, dynamic> body,
  ) {
    final id = body['id'] as String?;
    if (id == null) return _json(400, {'message': 'Lead id is required'});

    final existing = _leads[id];
    if (existing != null) return _json(200, existing);

    if (!_isManager(user) && _isClosed(body['status'])) {
      return _json(403, {'message': 'Only managers can mark a lead Won or Lost'});
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final lead = {
      'id': id,
      'name': body['name'],
      'company': body['company'],
      'phone': body['phone'],
      'status': body['status'] ?? 'new',
      'assignedTo': user['sub'],
      'version': 1,
      'createdAt': now,
      'updatedAt': now,
    };
    _leads[id] = lead;
    return _json(201, lead);
  }

  ResponseBody _updateLead(
    Map<String, dynamic> user,
    String id,
    Map<String, dynamic> body,
  ) {
    final lead = _leads[id];
    if (lead == null) return _json(404, {'message': 'Lead not found'});

    if (!_isManager(user) && lead['assignedTo'] != user['sub']) {
      return _json(403, {'message': 'This lead belongs to another rep'});
    }

    if (body['version'] != lead['version']) {
      return _json(409, {'message': 'Lead was changed', 'lead': lead});
    }

    final status = body['status'] ?? lead['status'];
    if (!_isManager(user) && status != lead['status'] && _isClosed(status)) {
      return _json(403, {'message': 'Only managers can mark a lead Won or Lost'});
    }

    final updated = {
      ...lead,
      'name': body['name'] ?? lead['name'],
      'company': body['company'] ?? lead['company'],
      'phone': body['phone'] ?? lead['phone'],
      'status': status,
      'version': (lead['version'] as int) + 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
    _leads[id] = updated;
    return _json(200, updated);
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
}
