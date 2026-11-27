import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/history_provider.dart';
import 'providers/scan_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider(create: (_) => HistoryProvider()..load()),
      ChangeNotifierProvider(
          create: (ctx) => ScanProvider(ctx.read<HistoryProvider>())),
    ],
    child: const OcrApp(),
  ));
}

class OcrApp extends StatelessWidget {
  const OcrApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<SettingsProvider>().mode;
    ThemeData theme(Brightness b) => ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.indigo,
          brightness: b,
        );
    return MaterialApp(
      title: 'Scan OCR',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: mode,
      home: const HomeScreen(),
    );
  }
}
