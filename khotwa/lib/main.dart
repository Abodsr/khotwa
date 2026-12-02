import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'auth_screens.dart';
import 'core/khotwa_store.dart';
import 'core/models/connection_request.dart';
import 'core/models/role.dart';
import 'doctor/doctor_shell.dart';
import 'home_screen.dart';
import 'mock_data.dart';
import 'theme.dart';

/// Cameras found on the device, shared with the AI exercise screen.
List<CameraDescription> cameras = [];

/// Optional web deep link so a demo can open straight into the doctor console:
/// `?role=doctor` or `?role=doctor&tab=1` (1 = connection requests).
final String? _initialRole = Uri.base.queryParameters['role'];
final int _initialDoctorTab =
    int.tryParse(Uri.base.queryParameters['tab'] ?? '') ?? 0;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      cameras = await availableCameras();
    } catch (e) {
      debugPrint('Error fetching cameras: $e');
    }
  }

  // One store for both roles. The doctor console and the patient app read and
  // write the same instance, which is what makes the two sides sync live.
  final store = KhotwaStore.demo();
  if (_initialRole == 'doctor') store.setRole(Role.doctor);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<KhotwaStore>.value(value: store),
        ChangeNotifierProvider<AppState>(create: (_) => AppState(store: store)),
      ],
      child: const KhotwaApp(),
    ),
  );
}

class KhotwaApp extends StatelessWidget {
  const KhotwaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      title: 'Khotwa خطوة',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(s.isAr),
      locale: Locale(s.isAr ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RootRouter(),
    );
  }
}

/// Switches between the doctor console and the patient onboarding stages.
///
/// The patient's unlocked state is derived, not stored: a pending stage with an
/// accepted request renders the home dashboard, so the doctor accepting a
/// request moves the patient app forward on the same frame.
class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<KhotwaStore, Role>((s) => s.role);

    if (role == Role.doctor) {
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOut,
        child: DoctorShell(
          key: const ValueKey('doctor-shell'),
          initialIndex: _initialDoctorTab,
        ),
      );
    }

    final stage = context.select<AppState, AppStage>((s) => s.stage);
    final connection = context
        .select<KhotwaStore, ConnectionStatus?>((s) => s.currentConnectionStatus);

    var effective = stage;
    if (stage == AppStage.pending && connection == ConnectionStatus.accepted) {
      effective = AppStage.home;
    }

    final Widget page = switch (effective) {
      AppStage.splash => const SplashScreen(),
      AppStage.onboarding => const OnboardingScreen(),
      AppStage.auth => const AuthScreen(),
      AppStage.doctor => const DoctorCodeScreen(),
      AppStage.pending => const PendingApprovalScreen(),
      AppStage.home => const MainShell(),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      child: KeyedSubtree(key: ValueKey(effective), child: page),
    );
  }
}

/// Small EN / عربي toggle used across screens.
class LangToggle extends StatelessWidget {
  final bool dark;
  const LangToggle({super.key, this.dark = false});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = dark ? Colors.white : K.navy;
    return OutlinedButton.icon(
      onPressed: s.toggleLang,
      icon: Icon(Icons.translate, size: 16, color: c),
      label: Text(s.isAr ? 'EN' : 'عربي',
          style: TextStyle(color: c, fontWeight: FontWeight.w700)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: BorderSide(color: c.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
