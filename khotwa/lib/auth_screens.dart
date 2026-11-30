import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'main.dart';
import 'mock_data.dart';
import 'theme.dart';

// ---------------------------------------------------------------- Splash
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..forward();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) context.read<AppState>().setStage(AppStage.onboarding);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [K.navy, Color(0xFF1B4A80)],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: Curves.easeIn),
            child: ScaleTransition(
              scale: Tween(begin: 0.7, end: 1.0)
                  .animate(CurvedAnimation(parent: _c, curve: Curves.elasticOut)),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KhotwaLogo(size: 104, light: true),
                  SizedBox(height: 24),
                  Text('Khotwa',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800)),
                  Text('خطوة',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 26,
                          fontWeight: FontWeight.w600)),
                  SizedBox(height: 32),
                  SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                          strokeWidth: 3, color: Colors.white54)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ Onboarding
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final slides = [
      [
        Icons.link_rounded,
        s.tr('Connect with your doctor', 'اتصل بدكتورك'),
        s.tr('Enter your doctor\'s code and get a personal treatment plan built for your recovery.',
            'اكتب كود دكتورك واحصل على خطة علاج مخصصة لتعافيك.'),
      ],
      [
        Icons.videocam_rounded,
        s.tr('AI watches your form', 'الذكاء الاصطناعي يتابع أداءك'),
        s.tr('Exercise at home while the AI counts reps and corrects your posture in real time.',
            'تمرّن في البيت والذكاء الاصطناعي يعد التكرارات ويصحح وضعيتك لحظة بلحظة.'),
      ],
      [
        Icons.emoji_events_rounded,
        s.tr('Track progress, earn points', 'تابع تقدمك واكسب نقاط'),
        s.tr('Level up step by step. Your doctor reviews your results and unlocks the next level.',
            'اترقى خطوة بخطوة. دكتورك بيراجع نتايجك وبيفتح لك المستوى الجاي.'),
      ],
    ];
    final last = _i == slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(children: [
              const LangToggle(),
              const Spacer(),
              TextButton(
                onPressed: () => s.setStage(AppStage.auth),
                child: Text(s.tr('Skip', 'تخطي')),
              ),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: slides.length,
              onPageChanged: (v) => setState(() => _i = v),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 180,
                      height: 180,
                      decoration: const BoxDecoration(
                          color: K.tint, shape: BoxShape.circle),
                      child: Icon(slides[i][0] as IconData,
                          size: 84, color: K.blue),
                    ),
                    const SizedBox(height: 40),
                    Text(slides[i][1] as String,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: K.navy)),
                    const SizedBox(height: 14),
                    Text(slides[i][2] as String,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 16, height: 1.5, color: K.muted)),
                  ],
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              slides.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.all(4),
                width: i == _i ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _i ? K.navy : K.navy.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: FilledButton(
              onPressed: () {
                if (last) {
                  s.setStage(AppStage.auth);
                } else {
                  _pc.nextPage(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOut);
                }
              },
              child: Text(last
                  ? s.tr('Get Started', 'ابدأ الآن')
                  : s.tr('Next', 'التالي')),
            ),
          ),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ Auth
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _signup = false;
  bool _hide = true;
  final _name = TextEditingController(text: 'Ahmed Hassan');
  final _email = TextEditingController(text: 'ahmed.hassan@demo.khotwa');
  final _pass = TextEditingController(text: 'demo1234');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                onPressed: () => s.setStage(AppStage.onboarding),
                icon: Icon(s.isAr ? Icons.arrow_forward : Icons.arrow_back),
              ),
              const Spacer(),
              const LangToggle(),
            ]),
            const SizedBox(height: 8),
            const KhotwaLogo(size: 64),
            const SizedBox(height: 20),
            Text(
              _signup
                  ? s.tr('Create your account', 'أنشئ حسابك')
                  : s.tr('Welcome back', 'أهلاً بعودتك'),
              style: const TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w800, color: K.navy),
            ),
            const SizedBox(height: 6),
            Text(
              s.tr('Demo credentials are pre-filled. Tap continue.',
                  'بيانات الدخول التجريبية معبّأة. اضغط متابعة.'),
              style: const TextStyle(color: K.muted),
            ),
            const SizedBox(height: 24),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(s.tr('Log in', 'دخول'))),
                ButtonSegment(value: true, label: Text(s.tr('Sign up', 'تسجيل'))),
              ],
              selected: {_signup},
              onSelectionChanged: (v) => setState(() => _signup = v.first),
            ),
            const SizedBox(height: 20),
            if (_signup) ...[
              TextField(
                controller: _name,
                decoration: InputDecoration(
                    labelText: s.tr('Full name', 'الاسم الكامل'),
                    prefixIcon: const Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                  labelText: s.tr('Email', 'البريد الإلكتروني'),
                  prefixIcon: const Icon(Icons.mail_outline)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _pass,
              obscureText: _hide,
              decoration: InputDecoration(
                labelText: s.tr('Password', 'كلمة المرور'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => s.setStage(AppStage.doctor),
              child: Text(_signup
                  ? s.tr('Create account', 'إنشاء الحساب')
                  : s.tr('Log in', 'تسجيل الدخول')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => s.setStage(AppStage.doctor),
              icon: const Icon(Icons.bolt),
              label: Text(s.tr('One-tap demo entry', 'دخول تجريبي بضغطة')),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(s.tr('Demo: password reset link sent.',
                          'تجريبي: تم إرسال رابط إعادة تعيين كلمة المرور.'))),
                ),
                child: Text(s.tr('Forgot password?', 'نسيت كلمة المرور؟')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- Doctor code
class DoctorCodeScreen extends StatefulWidget {
  const DoctorCodeScreen({super.key});
  @override
  State<DoctorCodeScreen> createState() => _DoctorCodeScreenState();
}

class _DoctorCodeScreenState extends State<DoctorCodeScreen> {
  final _code = TextEditingController();
  bool _checking = false;
  bool? _valid; // null = nothing checked yet

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _checking = true;
      _valid = null;
    });
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      _checking = false;
      _valid = _code.text.trim().toUpperCase() == MockData.doctorCode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                onPressed: () => s.setStage(AppStage.auth),
                icon: Icon(s.isAr ? Icons.arrow_forward : Icons.arrow_back),
              ),
              const Spacer(),
              const LangToggle(),
            ]),
            const SizedBox(height: 8),
            Text(s.tr('Connect to your doctor', 'اتصل بدكتورك'),
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, color: K.navy)),
            const SizedBox(height: 6),
            Text(
                s.tr('Enter the code your doctor gave you.',
                    'اكتب الكود اللي أعطاه لك دكتورك.'),
                style: const TextStyle(color: K.muted)),
            const SizedBox(height: 24),
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() => _valid = null),
              onSubmitted: (_) => _verify(),
              decoration: InputDecoration(
                labelText: s.tr('Doctor code', 'كود الدكتور'),
                hintText: 'KH-0000',
                prefixIcon: const Icon(Icons.vpn_key_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActionChip(
                avatar: const Icon(Icons.auto_fix_high, size: 16),
                label: Text(s.tr('Use demo code KH-4092', 'استخدم الكود التجريبي KH-4092')),
                onPressed: () => setState(() {
                  _code.text = MockData.doctorCode;
                  _valid = null;
                }),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _checking ? null : _verify,
              child: _checking
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : Text(s.tr('Verify Code', 'تحقق من الكود')),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _valid == null
                  ? const SizedBox.shrink()
                  : _valid!
                      ? _validCard(s)
                      : _invalidCard(s),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _validCard(AppState s) {
    return kCard(
      borderColor: K.green.withValues(alpha: 0.4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const CircleAvatar(
              radius: 28,
              backgroundColor: K.tint,
              child: Icon(Icons.medical_services, color: K.blue, size: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              statusChip(s.tr('Valid code', 'كود صحيح'), K.green,
                  icon: Icons.verified),
              const SizedBox(height: 6),
              Text(
                  '${s.tr(MockData.doctorName, MockData.doctorNameAr)} – ${s.tr(MockData.doctorSpecEn, MockData.doctorSpecAr)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: K.navy, height: 1.35)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: s.requestConnection,
          child: Text(s.tr('Send Connection Request', 'إرسال طلب الاتصال')),
        ),
      ]),
    );
  }

  Widget _invalidCard(AppState s) {
    return kCard(
      color: K.red.withValues(alpha: 0.06),
      borderColor: K.red.withValues(alpha: 0.4),
      child: Row(children: [
        const Icon(Icons.error_outline, color: K.red, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            s.tr('Invalid doctor code. Please check it and try again.',
                'كود الدكتور غير صحيح. راجعه وحاول مرة تانية.'),
            style: const TextStyle(color: K.red, fontWeight: FontWeight.w600),
          ),
        ),
      ]),
    );
  }
}

// -------------------------------------------------------------- Pending
class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});
  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Align(
                alignment: AlignmentDirectional.centerEnd,
                child: LangToggle()),
            const Spacer(),
            AnimatedBuilder(
              animation: _p,
              builder: (_, __) => Container(
                width: 140 + 16 * _p.value,
                height: 140 + 16 * _p.value,
                decoration: BoxDecoration(
                    color: K.amber.withValues(alpha: 0.10 + 0.08 * _p.value),
                    shape: BoxShape.circle),
                child: const Icon(Icons.hourglass_top_rounded,
                    size: 64, color: K.amber),
              ),
            ),
            const SizedBox(height: 28),
            statusChip(s.tr('Pending', 'قيد الانتظار'), K.amber,
                icon: Icons.schedule),
            const SizedBox(height: 14),
            Text(
              s.tr('Waiting for Dr. Tarek\'s Approval',
                  'في انتظار موافقة د. طارق'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w800, color: K.navy),
            ),
            const SizedBox(height: 10),
            Text(
              s.tr('Your request was sent to ${MockData.doctorCode}. You will be notified as soon as it is approved.',
                  'تم إرسال طلبك إلى ${MockData.doctorCode}. هيوصلك إشعار أول ما تتم الموافقة.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: K.muted, height: 1.5),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () {
                s.setTab(0);
                s.setStage(AppStage.home);
              },
              icon: const Icon(Icons.verified_user),
              label: Text(s.tr('Simulate Doctor Approval (Demo Action)',
                  'محاكاة موافقة الدكتور (إجراء تجريبي)')),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => s.setStage(AppStage.doctor),
              child: Text(s.tr('Use a different code', 'استخدم كود آخر')),
            ),
          ]),
        ),
      ),
    );
  }
}
