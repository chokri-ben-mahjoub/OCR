import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/scan_provider.dart';
import '../providers/settings_provider.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _snack(BuildContext c, String msg) => ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final scan = context.watch<ScanProvider>();
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan OCR'),
        actions: [
          IconButton(
            tooltip: 'Historique',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
          IconButton(
            tooltip: 'Thème',
            icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => context.read<SettingsProvider>().toggle(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: scan.busy
                        ? null
                        : () => scan.pickImage(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Caméra'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: scan.busy
                        ? null
                        : () => scan.pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galerie'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: scan.busy ? null : scan.pickDocument,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Fichier'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              if (scan.busy) const LinearProgressIndicator(),
              if (scan.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(scan.error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ),
              if (scan.imagePath != null &&
                  File(scan.imagePath!).existsSync())
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(scan.imagePath!),
                        height: 140, fit: BoxFit.cover),
                  ),
                ),
              Expanded(
                child: TextField(
                  controller: scan.controller,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Le texte reconnu apparaîtra ici (modifiable)…',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: scan.controller,
                builder: (context, _) {
                  final has = scan.hasText;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _Action(
                        icon: Icons.copy,
                        label: 'Copier',
                        onTap: has
                            ? () async {
                                await Clipboard.setData(
                                    ClipboardData(text: scan.controller.text));
                                if (context.mounted) {
                                  _snack(context, 'Texte copié');
                                }
                              }
                            : null,
                      ),
                      _Action(
                        icon: Icons.share,
                        label: 'Partager',
                        onTap: has
                            ? () => SharePlus.instance
                                .share(ShareParams(text: scan.controller.text))
                            : null,
                      ),
                      _Action(
                        icon: Icons.save,
                        label: 'Enregistrer',
                        onTap: has
                            ? () async {
                                await scan.save();
                                if (context.mounted) {
                                  _snack(context, "Enregistré dans l'historique");
                                }
                              }
                            : null,
                      ),
                      _Action(
                        icon: Icons.delete_outline,
                        label: 'Effacer',
                        onTap: has || scan.imagePath != null ? scan.clear : null,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(onPressed: onTap, icon: Icon(icon)),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      );
}
