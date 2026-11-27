import 'package:flutter/material.dart';

class SettingsProvider extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  void toggle(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    _mode = dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }
}
