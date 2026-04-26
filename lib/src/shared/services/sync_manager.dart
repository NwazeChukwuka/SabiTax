import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
// import 'package:sabi_tax/src/shared/domain/sync_action.dart';

class SyncManager {
  bool _isSyncing = false;

  void initialize() {
    Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        _processQueue();
      }
    });
  }

  Future<void> _processQueue() async {
    if (_isSyncing) return;
    _isSyncing = true;
    
    // final box = Hive.box<SyncAction>('sync_queue');
    final box = Hive.box('sync_queue');
    final keys = box.keys.toList();

    for (final _ in keys) {
      // Logic to process action based on table and actionType
      // try {
      //   if (action.actionType == 'create') {
      //     await _supabase.from(action.table).insert(action.payload);
      //   }
      //   await box.delete(key);
      // } catch (e) {}
    }
    _isSyncing = false;
  }
}
