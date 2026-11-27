class ScanRecord {
  final int? id;
  final String text;
  final String? imagePath;
  final String source; // nom du fichier / "Caméra" / "Galerie"
  final DateTime createdAt;

  const ScanRecord({
    this.id,
    required this.text,
    this.imagePath,
    required this.source,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'text': text,
        'image_path': imagePath,
        'source': source,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory ScanRecord.fromMap(Map<String, Object?> m) => ScanRecord(
        id: m['id'] as int?,
        text: m['text'] as String,
        imagePath: m['image_path'] as String?,
        source: (m['source'] as String?) ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );
}
