import 'dart:io';

import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:feature_leads/src/data/leads_cache.dart';
import 'package:feature_leads/src/data/sync_queue.dart';
import 'package:feature_leads/src/data/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late Directory tempDir;
  late LocalDatabase database;
  late LeadsCache cache;
  late SyncQueue queue;
  late FakeLeadsApi api;
  late SyncService syncService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sync_test');
    database = LocalDatabase();
    await database.init(path: tempDir.path);
    cache = LeadsCache(await database.openBox<Map>(LeadsCache.boxName));
    queue = SyncQueue(await database.openBox<Map>(SyncQueue.boxName));
    api = FakeLeadsApi();
    syncService = SyncService(api: api, cache: cache, queue: queue);
  });

  tearDown(() async {
    await syncService.dispose();
    await database.close();
    await tempDir.delete(recursive: true);
  });

  test('sends queued changes in order and empties the queue', () async {
    await queue.addCreate(testLead('1'));
    await queue.addUpdate(testLead('2'));

    await syncService.sync();

    expect(queue.isEmpty, isTrue);
    expect(api.created.map((lead) => lead.id), ['1']);
    expect(api.updated.map((lead) => lead.id), ['2']);
    expect(cache.get('2')?.version, 2);
  });

  test('keeps the queue when the network is down', () async {
    api.error = const ApiError(ApiErrorType.connection);
    await queue.addCreate(testLead('1'));

    await syncService.sync();

    expect(queue.pendingIds, {'1'});
  });

  test('an edit before the first sync is sent as one create', () async {
    await queue.addCreate(testLead('1'));
    await queue.addUpdate(testLead('1', name: 'Updated name'));

    await syncService.sync();

    expect(api.created.single.name, 'Updated name');
    expect(api.updated, isEmpty);
  });

  test('on a conflict the server version wins', () async {
    final serverLead = testLead('1', name: 'Server name', version: 3);
    api.error = ApiError(
      ApiErrorType.conflict,
      statusCode: 409,
      body: {'lead': serverLead.toJson()},
    );
    await queue.addUpdate(testLead('1', name: 'My name'));

    await syncService.sync();

    expect(queue.isEmpty, isTrue);
    expect(cache.get('1')?.name, 'Server name');
    expect(cache.get('1')?.version, 3);
  });

  test('the queue survives an app restart', () async {
    await queue.addCreate(testLead('1'));

    await database.close();
    database = LocalDatabase();
    await database.init(path: tempDir.path);
    final reopened = SyncQueue(await database.openBox<Map>(SyncQueue.boxName));

    expect(reopened.pendingIds, {'1'});
  });
}
