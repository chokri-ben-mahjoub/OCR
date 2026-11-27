import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';

class UnsupportedFormatException implements Exception {
  final String message;
  UnsupportedFormatException(this.message);
  @override
  String toString() => message;
}

/// Extraction de texte : images (ML Kit), PDF (rendu + ML Kit), DOCX, TXT.
class OcrService {
  static const imageExts = {'jpg', 'jpeg', 'png', 'bmp', 'webp', 'heic'};
  static const documentExts = {'pdf', 'docx', 'txt', ...imageExts};
  static const _maxPdfPages = 30;

  Future<String> extract(String path) async {
    final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
    if (imageExts.contains(ext)) return recognizeImage(path);
    switch (ext) {
      case 'pdf':
        return _pdf(path);
      case 'docx':
        return _docx(path);
      case 'txt':
        return File(path).readAsString();
      case 'doc':
        throw UnsupportedFormatException(
            'Le format .doc n\'est pas supporté. Enregistrez le fichier en .docx.');
      default:
        throw UnsupportedFormatException('Format non supporté : .$ext');
    }
  }

  Future<String> recognizeImage(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result =
          await recognizer.processImage(InputImage.fromFilePath(path));
      return result.text;
    } finally {
      await recognizer.close();
    }
  }

  Future<String> _pdf(String path) async {
    final doc = await PdfDocument.openFile(path);
    final tmp = await getTemporaryDirectory();
    final buffer = StringBuffer();
    try {
      final count =
          doc.pagesCount > _maxPdfPages ? _maxPdfPages : doc.pagesCount;
      for (var i = 1; i <= count; i++) {
        final page = await doc.getPage(i);
        try {
          final img = await page.render(
            width: page.width * 2.5,
            height: page.height * 2.5,
            format: PdfPageImageFormat.png,
            backgroundColor: '#FFFFFF',
          );
          if (img == null) continue;
          final f = File(p.join(tmp.path, 'pdf_page_$i.png'));
          await f.writeAsBytes(img.bytes);
          final text = await recognizeImage(f.path);
          await f.delete();
          if (text.trim().isNotEmpty) {
            if (buffer.isNotEmpty) buffer.writeln('\n');
            buffer.write(text);
          }
        } finally {
          await page.close();
        }
      }
    } finally {
      await doc.close();
    }
    return buffer.toString();
  }

  Future<String> _docx(String path) async {
    final archive = ZipDecoder().decodeBytes(await File(path).readAsBytes());
    final entry = archive.findFile('word/document.xml');
    if (entry == null) {
      throw UnsupportedFormatException('Fichier DOCX invalide.');
    }
    var xml = String.fromCharCodes(entry.content as List<int>);
    try {
      xml = const Utf8Decoder().convert(entry.content as List<int>);
    } catch (_) {}
    return xml
        .replaceAll(RegExp(r'</w:p>'), '\n')
        .replaceAll(RegExp(r'<w:(tab|br)[^>]*/>'), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .trim();
  }
}
