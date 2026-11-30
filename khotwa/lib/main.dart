import 'package:camera/camera.dart'; 
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'auth_screens.dart';
import 'home_screen.dart';
import 'mock_data.dart';
import 'theme.dart';

// <-- 2. ضيف المتغير العام ده عشان نستخدمه في شاشة التمرين
List<CameraDescription> cameras = [];

// <-- 3. خلي main ترجع Future<void> وتكون async
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // جلب الكاميرات المتاحة في الجهاز بأمان
  try {
    cameras = await availableCameras();
  } catch (e) {
    debugPrint('Error fetching cameras: $e');
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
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

/// Switches between the onboarding stages and the main app shell.
class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final stage = context.select<AppState, AppStage>((s) => s.stage);
    Widget page;
    switch (stage) {
      case AppStage.splash:
        page = const SplashScreen();
        break;
      case AppStage.onboarding:
        page = const OnboardingScreen();
        break;
      case AppStage.auth:
        page = const AuthScreen();
        break;
      case AppStage.doctor:
        page = const DoctorCodeScreen();
        break;
      case AppStage.pending:
        page = const PendingApprovalScreen();
        break;
      case AppStage.home:
        page = const MainShell();
        break;
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      child: KeyedSubtree(key: ValueKey(stage), child: page),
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
