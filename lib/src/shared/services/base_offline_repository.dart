import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

abstract class BaseOfflineRepository {
  final SupabaseClient supabase = Supabase.instance.client;

  Future<bool> get isOnline async {
    final connectivityResult = await (Connectivity().checkConnectivity());
    return connectivityResult != ConnectivityResult.none;
  }

  Future<void> create(String table, Map<String, dynamic> data) async {
    final tempId = const Uuid().v4();
    final localData = {...data, 'id': tempId, 'is_synced': false};
    final cacheBox = await Hive.openBox(table);
    await cacheBox.put(tempId, localData);

    if (await isOnline) {
      try {
        await supabase.from(table).insert(data);
        localData['is_synced'] = true;
        await cacheBox.put(tempId, localData);
      } catch (e) {
        await _addToQueue(table, 'create', data);
      }
    } else {
      await _addToQueue(table, 'create', data);
    }
  }

  Future<void> _addToQueue(String table, String action, Map<String, dynamic> payload) async {
    // final syncItem = SyncAction(...);
    // await Hive.box<SyncAction>('sync_queue').add(syncItem);
  }
}
