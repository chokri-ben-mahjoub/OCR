import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/scan_record.dart';
import '../services/db_service.dart';

class HistoryProvider extends ChangeNotifier {
  final _db = DbService.instance;
  List<ScanRecord> items = [];
  bool loading = true;

  Future<void> load() async {
    items = await _db.all();
    loading = false;
    notifyListeners();
  }

  /// Insère ou met à jour ; retourne l'id.
  Future<int> save(ScanRecord r) async {
    int id;
    if (r.id == null) {
      id = await _db.insert(r);
    } else {
      await _db.update(r);
      id = r.id!;
    }
    await load();
    return id;
  }

  Future<void> remove(ScanRecord r) async {
    if (r.id != null) await _db.delete(r.id!);
    await _deleteImage(r.imagePath);
    await load();
  }

  Future<void> clear() async {
    for (final r in items) {
      await _deleteImage(r.imagePath);
    }
    await _db.clear();
    await load();
  }

  Future<void> _deleteImage(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
