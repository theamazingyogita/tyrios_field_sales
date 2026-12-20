import 'dart:io';

import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SecureTokenStorage', () {
    late SecureTokenStorage storage;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      storage = SecureTokenStorage();
    });

    test('returns null when nothing is saved', () async {
      expect(await storage.read(), isNull);
    });

    test('reads back what was written', () async {
      await storage.write(
        const AuthToken(accessToken: 'access', refreshToken: 'refresh'),
      );

      final token = await storage.read();

      expect(token?.accessToken, 'access');
      expect(token?.refreshToken, 'refresh');
    });

    test('delete removes the tokens', () async {
      await storage.write(
        const AuthToken(accessToken: 'access', refreshToken: 'refresh'),
      );

      await storage.delete();

      expect(await storage.read(), isNull);
    });
  });

  group('LocalDatabase', () {
    late Directory tempDir;
    late LocalDatabase database;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('hive_test');
      database = LocalDatabase();
      await database.init(path: tempDir.path);
    });

    tearDown(() async {
      await database.close();
      await tempDir.delete(recursive: true);
    });

    test('clearAll empties every opened box', () async {
      final leads = await database.openBox<Map>('leads');
      final queue = await database.openBox<Map>('sync_queue');
      await leads.put('1', {'name': 'Asha Stores'});
      await queue.put('1', {'type': 'create'});

      await database.clearAll();

      expect(leads.isEmpty, isTrue);
      expect(queue.isEmpty, isTrue);
    });
  });
}
