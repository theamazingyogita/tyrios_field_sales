import 'dart:convert';

class MockTokens {
  static const _signature = 'mock-signature';

  static String create({
    required String userId,
    required String email,
    required String role,
    required String type,
    required Duration lifetime,
  }) {
    final expiresAt = DateTime.now().add(lifetime).millisecondsSinceEpoch;
    final header = _encode({'alg': 'none', 'typ': 'JWT'});
    final payload = _encode({
      'sub': userId,
      'email': email,
      'role': role,
      'type': type,
      'exp': expiresAt ~/ 1000,
    });
    return '$header.$payload.$_signature';
  }

  static Map<String, dynamic>? verify(String? token, {required String type}) {
    if (token == null) return null;
    final parts = token.split('.');
    if (parts.length != 3 || parts[2] != _signature) return null;

    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final claims = jsonDecode(payload) as Map<String, dynamic>;
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        (claims['exp'] as int) * 1000,
      );
      if (claims['type'] != type || DateTime.now().isAfter(expiresAt)) {
        return null;
      }
      return claims;
    } catch (_) {
      return null;
    }
  }

  static String _encode(Map<String, dynamic> json) {
    return base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  }
}
