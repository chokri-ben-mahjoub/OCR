import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/history_provider.dart';
import '../providers/scan_provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HistoryProvider>();
    final fmt = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          if (h.items.isNotEmpty)
            IconButton(
              tooltip: 'Tout supprimer',
              icon: const Icon(Icons.delete_sweep),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Tout supprimer ?'),
                    content: const Text('Cette action est irréversible.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Annuler')),
                      FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Supprimer')),
                    ],
                  ),
                );
                if (ok == true) await h.clear();
              },
            ),
        ],
      ),
      body: h.loading
          ? const Center(child: CircularProgressIndicator())
          : h.items.isEmpty
              ? const Center(child: Text('Aucun scan enregistré'))
              : ListView.separated(
                  itemCount: h.items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = h.items[i];
                    final hasImg =
                        r.imagePath != null && File(r.imagePath!).existsSync();
                    return Dismissible(
                      key: ValueKey(r.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Theme.of(context).colorScheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        child: const Icon(Icons.delete),
                      ),
                      onDismissed: (_) => h.remove(r),
                      child: ListTile(
                        leading: hasImg
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(File(r.imagePath!),
                                    width: 48, height: 48, fit: BoxFit.cover),
                              )
                            : const CircleAvatar(child: Icon(Icons.description)),
                        title: Text(r.text.replaceAll('\n', ' '),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle:
                            Text('${r.source} • ${fmt.format(r.createdAt)}'),
                        onTap: () {
                          context.read<ScanProvider>().load(r);
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
