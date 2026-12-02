import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../mock_data.dart';

/// Shorthand for the app-wide EN/AR switch that lives in [AppState].
///
/// Doctor screens use the same language state as the patient app so the
/// toggle in either role changes the whole app, RTL included.
extension KhotwaL10n on BuildContext {
  bool get isArabic => watch<AppState>().isAr;

  /// Picks the Arabic string when the app language is Arabic.
  String tr(String en, String ar) => isArabic ? ar : en;
}
