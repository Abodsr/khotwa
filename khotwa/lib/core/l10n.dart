
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../mock_data.dart';

// Shorthand for the app-wide EN/AR switch.
extension KhotwaL10n on BuildContext {
  // Listens to language changes.
  // Use this inside build methods.
  bool get isArabic => watch<AppState>().isAr;

  // Reads the language without listening.
  // Use this inside button handlers and async functions.
  bool get isArabicNow => read<AppState>().isAr;

  // Picks the Arabic string when the app language is Arabic.
  // Automatically rebuilds when the language changes.
  String tr(String en, String ar) => isArabic ? ar : en;

  // Picks the Arabic string without listening for changes.
  // Safe to use after await.
  String trNow(String en, String ar) =>
      isArabicNow ? ar : en;
}
