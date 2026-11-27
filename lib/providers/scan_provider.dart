import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/scan_record.dart';
import '../services/ocr_service.dart';
import 'history_provider.dart';

class ScanProvider extends ChangeNotifier {
  ScanProvider(this._history);

  final HistoryProvider _history;
  final _ocr = OcrService();
  final _picker = ImagePicker();

  final TextEditingController controller = TextEditingController();
  bool busy = false;
  String? error;
  String? imagePath; // image source (si c'en est une)
  String source = '';
  int? _recordId;

  bool get hasText => controller.text.trim().isNotEmpty;

  Future<void> pickImage(ImageSource src) async {
    try {
      final x = await _picker.pickImage(source: src, imageQuality: 90);
      if (x == null) return;
      await _process(x.path, src == ImageSource.camera ? 'Caméra' : 'Galerie',
          isImage: true);
    } catch (e) {
      error = _friendly(e);
      notifyListeners();
    }
  }

  Future<void> pickDocument() async {
    try {
      final res = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: OcrService.documentExts.toList(),
      );
      final path = res.isEmpty ? null : res.first.path;
      if (path == null) return;
      final isImage = OcrService.imageExts
          .contains(p.extension(path).replaceFirst('.', '').toLowerCase());
      await _process(path, p.basename(path), isImage: isImage);
    } catch (e) {
      error = _friendly(e);
      notifyListeners();
    }
  }

  Future<void> _process(String path, String src,
      {required bool isImage}) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final text = await _ocr.extract(path);
      controller.text = text;
      source = src;
      imagePath = isImage ? path : null;
      _recordId = null;
      if (text.trim().isEmpty) error = 'Aucun texte détecté.';
    } catch (e) {
      error = _friendly(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('camera_access_denied') ||
        s.contains('photo_access_denied')) {
      return "Permission refusée. Autorisez l'accès dans les réglages du téléphone.";
    }
    return e is UnsupportedFormatException ? e.message : 'Erreur : $s';
  }

  /// Enregistre (ou met à jour) le scan courant dans l'historique.
  Future<bool> save() async {
    if (!hasText) return false;
    var stored = imagePath;
    // Copie l'image dans le dossier de l'app (les fichiers temporaires sont purgés).
    if (stored != null && _recordId == null) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final dest = p.join(dir.path,
            'scan_${DateTime.now().millisecondsSinceEpoch}${p.extension(stored)}');
        stored = (await File(stored).copy(dest)).path;
        imagePath = stored;
      } catch (_) {}
    }
    _recordId = await _history.save(ScanRecord(
      id: _recordId,
      text: controller.text,
      imagePath: stored,
      source: source,
      createdAt: DateTime.now(),
    ));
    return true;
  }

  void load(ScanRecord r) {
    controller.text = r.text;
    imagePath = r.imagePath;
    source = r.source;
    _recordId = r.id;
    error = null;
    notifyListeners();
  }

  void clear() {
    controller.clear();
    imagePath = null;
    source = '';
    _recordId = null;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
