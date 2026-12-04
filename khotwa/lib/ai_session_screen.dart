import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'ai/squat_analyzer.dart';
import 'core/khotwa_store.dart';
import 'core/models/treatment_plan.dart';
import 'main.dart';
import 'mock_data.dart';
import 'theme.dart';

enum Coach { green, amber, red, gray }

// ------------------------------------------------------ Demo Skeleton Painter (لشاشة التفاصيل)
class SkeletonPainter extends CustomPainter {
  final double t;
  final Color color;
  final bool dark;
  SkeletonPainter({required this.t, required this.color, this.dark = true});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    if (dark) {
      final grid = Paint()
        ..color = Colors.white.withValues(alpha: 0.05)
        ..strokeWidth = 1;
      for (double x = 0; x < w; x += 32) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), grid);
      }
      for (double y = 0; y < h; y += 32) {
        canvas.drawLine(Offset(0, y), Offset(w, y), grid);
      }
    }

    final hip = Offset(w * 0.36, h * 0.58);
    final shoulder = hip + Offset(0, -h * 0.30);
    final head = shoulder + Offset(0, -h * 0.10);
    final knee = hip + Offset(w * 0.28, 0);
    final th = t * math.pi / 2 * 0.92;
    final shankLen = h * 0.30;
    final ankle = knee + Offset(math.sin(th) * shankLen, math.cos(th) * shankLen);
    final toe = ankle + Offset(w * 0.06, 0);
    final elbow = shoulder + Offset(w * 0.07, h * 0.13);
    final wrist = elbow + Offset(w * 0.08, h * 0.03);

    // chair
    final chair = Paint()
      ..color = (dark ? Colors.white : K.navy).withValues(alpha: 0.18)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(hip + Offset(-w * 0.05, h * 0.03),
        knee + Offset(-w * 0.04, h * 0.03), chair);
    canvas.drawLine(hip + Offset(-w * 0.05, h * 0.03),
        hip + Offset(-w * 0.05, h * 0.30), chair);
    canvas.drawLine(hip + Offset(-w * 0.05, h * 0.03),
        hip + Offset(-w * 0.05, -h * 0.22), chair);

    final bones = <List<Offset>>[
      [head, shoulder],
      [shoulder, hip],
      [hip, knee],
      [knee, ankle],
      [ankle, toe],
      [shoulder, elbow],
      [elbow, wrist],
    ];
    final glow = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final bone = Paint()
      ..color = color
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    for (final b in bones) {
      canvas.drawLine(b[0], b[1], glow);
      canvas.drawLine(b[0], b[1], bone);
    }

    // head
    canvas.drawCircle(
        head, h * 0.045, Paint()..color = color.withValues(alpha: 0.25));
    canvas.drawCircle(
        head,
        h * 0.045,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);

    // joints
    for (final j in [shoulder, elbow, wrist, hip, knee, ankle, toe]) {
      canvas.drawCircle(j, 11, Paint()..color = color.withValues(alpha: 0.30));
      canvas.drawCircle(j, 5.5, Paint()..color = Colors.white);
      canvas.drawCircle(
          j,
          5.5,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }

    // knee angle arc
    final shankAngle = math.atan2(math.cos(th), math.sin(th));
    final sweep = math.pi - shankAngle;
    final r = h * 0.10;
    canvas.drawArc(
        Rect.fromCircle(center: knee, radius: r),
        shankAngle,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    final deg = (sweep * 180 / math.pi).round();
    final tp = TextPainter(
      text: TextSpan(
          text: '$deg°',
          style: TextStyle(
              color: dark ? Colors.white : K.navy,
              fontWeight: FontWeight.w800,
              fontSize: 14)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, knee + Offset(-tp.width / 2 - r * 0.2, -r - tp.height - 4));
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter old) =>
      old.t != t || old.color != color || old.dark != dark;
}

// ------------------------------------------------------ Real ML Kit Skeleton Painter
class RealPosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection cameraLensDirection;
  final Color color;
  final double? kneeAngle;

  RealPosePainter({
    required this.poses,
    required this.imageSize,
    required this.rotation,
    required this.cameraLensDirection,
    required this.color,
    this.kneeAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (poses.isEmpty) return;

    final glow = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final bone = Paint()
      ..color = color
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    for (final pose in poses) {
      void drawLine(PoseLandmarkType type1, PoseLandmarkType type2) {
        final p1 = pose.landmarks[type1];
        final p2 = pose.landmarks[type2];
        if (p1 == null ||
            p2 == null ||
            p1.likelihood < 0.5 ||
            p2.likelihood < 0.5) {
          return;
        }
        final offset1 = _translatePoint(p1.x, p1.y, size);
        final offset2 = _translatePoint(p2.x, p2.y, size);
        canvas.drawLine(offset1, offset2, glow);
        canvas.drawLine(offset1, offset2, bone);
      }

      drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
      drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow);
      drawLine(PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
      drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
      drawLine(PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);
      drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip);
      drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip);
      drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);

      drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee);
      drawLine(PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle);
      drawLine(PoseLandmarkType.leftAnkle, PoseLandmarkType.leftFootIndex);
      drawLine(PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee);
      drawLine(PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle);
      drawLine(PoseLandmarkType.rightAnkle, PoseLandmarkType.rightFootIndex);

      final mainJoints = [
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.leftElbow,
        PoseLandmarkType.rightElbow,
        PoseLandmarkType.leftWrist,
        PoseLandmarkType.rightWrist,
        PoseLandmarkType.leftHip,
        PoseLandmarkType.rightHip,
        PoseLandmarkType.leftKnee,
        PoseLandmarkType.rightKnee,
        PoseLandmarkType.leftAnkle,
        PoseLandmarkType.rightAnkle,
      ];

      for (final type in mainJoints) {
        final landmark = pose.landmarks[type];
        if (landmark != null && landmark.likelihood >= 0.5) {
          final pt = _translatePoint(landmark.x, landmark.y, size);
          canvas.drawCircle(
              pt, 10, Paint()..color = color.withValues(alpha: 0.30));
          canvas.drawCircle(pt, 5, Paint()..color = Colors.white);
          canvas.drawCircle(
              pt,
              5,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2);
        }
      }

      final knee = pose.landmarks[PoseLandmarkType.rightKnee] ??
          pose.landmarks[PoseLandmarkType.leftKnee];
      if (knee != null && knee.likelihood >= 0.5 && kneeAngle != null) {
        final kneePt = _translatePoint(knee.x, knee.y, size);
        final tp = TextPainter(
          text: TextSpan(
            text: '${kneeAngle!.round()}°',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
              shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, kneePt + const Offset(14, -14));
      }
    }
  }

  Offset _translatePoint(double x, double y, Size canvasSize) {
    final double scaleX;
    final double scaleY;

    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        scaleX = canvasSize.width / imageSize.height;
        scaleY = canvasSize.height / imageSize.width;
        break;
      case InputImageRotation.rotation0deg:
      case InputImageRotation.rotation180deg:
        scaleX = canvasSize.width / imageSize.width;
        scaleY = canvasSize.height / imageSize.height;
        break;
    }

    double translatedX = x * scaleX;
    double translatedY = y * scaleY;

    if (cameraLensDirection == CameraLensDirection.front) {
      translatedX = canvasSize.width - translatedX;
    }

    return Offset(translatedX, translatedY);
  }

  @override
  bool shouldRepaint(covariant RealPosePainter old) => true;
}

// ------------------------------------------------------- AI session UI
class AiSessionScreen extends StatefulWidget {
  final Exercise exercise;
  const AiSessionScreen({super.key, required this.exercise});
  @override
  State<AiSessionScreen> createState() => _AiSessionScreenState();
}

class _AiSessionScreenState extends State<AiSessionScreen>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  PoseDetector? _poseDetector;
  bool _isCameraInitialized = false;
  bool _cameraUnavailable = false;
  bool _isProcessingFrame = false;
  bool _finishedSession = false;
  int _cameraIndex = 0;

  late final AnimationController _demoAnim;

  List<Pose> _poses = [];
  Size? _imageSize;
  InputImageRotation _imageRotation = InputImageRotation.rotation0deg;

  int _reps = 0;
  int _flagged = 0;
  int _warnCycle = 0;
  bool _paused = false;
  Coach _coach = Coach.green;
  Timer? _timer;

  double? _currentKneeAngle;
  double? _currentTrunkLean;
  double _aiConfidence = 0.0;
  bool _isKneeBent = false;

  final SquatAnalyzer _squatAnalyzer = SquatAnalyzer();
  String? _liveSuggestionEn;
  String? _liveSuggestionAr;

  Exercise get ex => widget.exercise;
  bool get _isSquat => ex.id == 'squat';

  bool get _supportsLiveCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _demoAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (_supportsLiveCamera) {
      try {
        _poseDetector = PoseDetector(
          options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
        );
      } catch (e) {
        debugPrint('PoseDetector init error: $e');
      }
    }
    _initCamera();
  }

  void _enterDemoCameraFallback() {
    if (!mounted || _finishedSession) return;
    setState(() {
      _cameraUnavailable = true;
      _isCameraInitialized = false;
      _coach = _isSquat ? Coach.green : Coach.gray;
      if (_isSquat) {
        _liveSuggestionEn = 'Ready — squat down slowly.';
        _liveSuggestionAr = 'جاهز — انزل للسكوات ببطء.';
      }
    });
    if (!_paused && !_demoAnim.isAnimating) {
      _demoAnim.repeat(reverse: true);
    }
  }

  Future<void> _initCamera() async {
    if (!_supportsLiveCamera) {
      _enterDemoCameraFallback();
      return;
    }

    try {
      final status = await Permission.camera.request();
      if (!mounted || _finishedSession) return;
      if (status != PermissionStatus.granted) {
        _enterDemoCameraFallback();
        return;
      }

      if (cameras.isEmpty) {
        cameras = await availableCameras();
      }
      if (!mounted || _finishedSession || cameras.isEmpty) {
        _enterDemoCameraFallback();
        return;
      }

      final frontIdx = cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front);
      _cameraIndex = frontIdx != -1 ? frontIdx : 0;

      await _startCameraStream(cameras[_cameraIndex]);
    } catch (e) {
      debugPrint('Camera init error: $e');
      _enterDemoCameraFallback();
    }
  }

  Future<void> _startCameraStream(CameraDescription camera) async {
    final old = _cameraController;
    _cameraController = null;
    if (old != null) {
      try {
        if (old.value.isStreamingImages) {
          await old.stopImageStream();
        }
      } catch (_) {}
      await old.dispose();
    }

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );
    _cameraController = controller;

    try {
      await controller.initialize();
      if (!mounted || _finishedSession) return;

      setState(() {
        _cameraUnavailable = false;
        _isCameraInitialized = true;
      });

      await controller.startImageStream((CameraImage image) {
        if (_paused || _isProcessingFrame || _finishedSession) return;
        _processCameraImage(image, camera);
      });
    } catch (e) {
      debugPrint('Camera error: $e');
      _enterDemoCameraFallback();
    }
  }

  Future<void> _switchCamera() async {
    if (cameras.length < 2) return;
    setState(() => _isCameraInitialized = false);
    _cameraIndex = (_cameraIndex + 1) % cameras.length;
    await _startCameraStream(cameras[_cameraIndex]);
  }

  Future<void> _processCameraImage(
      CameraImage image, CameraDescription camera) async {
    if (_poseDetector == null || _finishedSession) return;
    _isProcessingFrame = true;
    try {
      final inputImage = _inputImageFromCameraImage(image, camera);
      if (inputImage == null) return;

      final poses = await _poseDetector!.processImage(inputImage);
      if (!mounted || _finishedSession) return;

      _imageSize = Size(image.width.toDouble(), image.height.toDouble());
      _analyzePose(poses);
      if (!mounted || _finishedSession) return;

      setState(() {
        _poses = poses;
      });
    } catch (e) {
      debugPrint('Pose detection error: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _analyzePose(List<Pose> poses) {
    if (poses.isEmpty) {
      _aiConfidence = 0.0;
      if (_isSquat) {
        final prev = _squatAnalyzer.counter.counter;
        _squatAnalyzer.onFrame(null);
        _syncFromSquatAnalyzer(prev);
        return;
      }
      if (_coach != Coach.gray) {
        setState(() => _coach = Coach.gray);
      }
      return;
    }

    final pose = poses.first;
    final rShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final rAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    final lShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final lHip = pose.landmarks[PoseLandmarkType.leftHip];
    final lKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final lAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];

    final rConf = ((rHip?.likelihood ?? 0) +
            (rKnee?.likelihood ?? 0) +
            (rAnkle?.likelihood ?? 0)) /
        3;
    final lConf = ((lHip?.likelihood ?? 0) +
            (lKnee?.likelihood ?? 0) +
            (lAnkle?.likelihood ?? 0)) /
        3;

    final useRight = rConf >= lConf;
    final shoulder = useRight ? rShoulder : lShoulder;
    final hip = useRight ? rHip : lHip;
    final knee = useRight ? rKnee : lKnee;
    final ankle = useRight ? rAnkle : lAnkle;
    _aiConfidence = useRight ? rConf : lConf;

    if (_isSquat) {
      final imgSize = _imageSize ?? const Size(480, 640);
      final rotated = _imageRotation == InputImageRotation.rotation90deg ||
          _imageRotation == InputImageRotation.rotation270deg;
      final normW = rotated ? imgSize.height : imgSize.width;
      final normH = rotated ? imgSize.width : imgSize.height;

      Lm? toLm(PoseLandmark? l) => l == null || normW <= 0 || normH <= 0
          ? null
          : Lm(l.x / normW, l.y / normH, l.likelihood);

      final prev = _squatAnalyzer.counter.counter;
      final sLm = toLm(shoulder);
      final hLm = toLm(hip);
      final kLm = toLm(knee);
      final aLm = toLm(ankle);
      if (sLm == null || hLm == null || kLm == null || aLm == null) {
        _squatAnalyzer.onFrame(const {});
      } else {
        _squatAnalyzer.onFrame({
          'shoulder': sLm,
          'hip': hLm,
          'knee': kLm,
          'ankle': aLm,
        });
      }
      _syncFromSquatAnalyzer(prev);
      return;
    }

    if (_aiConfidence < 0.55 || hip == null || knee == null || ankle == null) {
      if (_coach != Coach.gray) {
        setState(() => _coach = Coach.gray);
      }
      return;
    }

    if (_coach == Coach.gray) {
      setState(() => _coach = Coach.green);
    }

    final angle = _calculateAngle(hip, knee, ankle);
    _currentKneeAngle = angle;

    if (angle < 110) {
      _isKneeBent = true;
    } else if (angle > 155 && _isKneeBent) {
      _isKneeBent = false;
      _addRep();
    }
  }

  void _syncFromSquatAnalyzer(int prevReps) {
    if (!mounted || _finishedSession) return;
    final c = _squatAnalyzer.counter;
    _currentKneeAngle = _squatAnalyzer.lastAngle;
    _currentTrunkLean = _squatAnalyzer.lastLean;

    if (_squatAnalyzer.status != 'OK') {
      setState(() {
        _coach = Coach.gray;
        if (_squatAnalyzer.status == 'No person detected') {
          _liveSuggestionEn = 'No person detected — step into view.';
          _liveSuggestionAr = 'لم يتم اكتشاف جسم — قف أمام الكاميرا.';
        } else {
          _liveSuggestionEn = 'Body not clearly visible — step slightly back.';
          _liveSuggestionAr = 'الجسم غير واضح بالكامل — ارجع خطوة للخلف.';
        }
      });
      return;
    }

    if (c.counter > prevReps && c.repLog.isNotEmpty) {
      final last = c.repLog.last;
      if (last.fullyGood) {
        _timer?.cancel();
        setState(() {
          _reps++;
          _coach = Coach.green;
          _liveSuggestionEn = 'Good rep! Keep going.';
          _liveSuggestionAr = 'تكرار ممتاز! كمّل.';
        });
        if (_reps >= ex.reps) _finish();
      } else if (!last.depthOk) {
        setState(() {
          _flagged++;
          _liveSuggestionEn = 'Go lower! Reach 90° knee angle.';
          _liveSuggestionAr = 'انزل أكتر! وصل ركبتك لزاوية 90 درجة.';
        });
        _setCoach(Coach.amber);
      } else {
        setState(() {
          _flagged++;
          _liveSuggestionEn = 'Keep your back straighter!';
          _liveSuggestionAr = 'خلّي ضهرك مستقيم أكتر!';
        });
        _setCoach(Coach.red);
      }
      return;
    }

    if (c.stage == 'DOWN' &&
        _currentTrunkLean != null &&
        _currentTrunkLean! > c.maxLean) {
      setState(() {
        _coach = Coach.red;
        _liveSuggestionEn = 'Keep your back straighter!';
        _liveSuggestionAr = 'خلّي ضهرك مستقيم أكتر!';
      });
      return;
    }

    if (_timer == null || !_timer!.isActive) {
      setState(() {
        if (c.stage == null) {
          _coach = Coach.amber;
          _liveSuggestionEn = 'Stand straight to start.';
          _liveSuggestionAr = 'قف مستقيماً للبدء.';
        } else if (c.stage == 'UP') {
          _coach = Coach.green;
          _liveSuggestionEn = c.counter == 0
              ? 'Ready — squat down slowly.'
              : 'Good rep! Squat down for the next one.';
          _liveSuggestionAr = c.counter == 0
              ? 'جاهز — انزل للسكوات ببطء.'
              : 'تكرار ممتاز! انزل للتكرار الجاي.';
        } else {
          _coach = Coach.green;
          _liveSuggestionEn = 'Lower down to 90°...';
          _liveSuggestionAr = 'انزل لحد 90 درجة...';
        }
      });
    }
  }

  double _calculateAngle(
      PoseLandmark first, PoseLandmark mid, PoseLandmark last) {
    final radians = math.atan2(last.y - mid.y, last.x - mid.x) -
        math.atan2(first.y - mid.y, first.x - mid.x);
    double degrees = (radians * 180.0 / math.pi).abs();
    if (degrees > 180.0) {
      degrees = 360.0 - degrees;
    }
    return degrees;
  }

  InputImage? _inputImageFromCameraImage(
      CameraImage image, CameraDescription camera) {
    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      const orientations = {
        DeviceOrientation.portraitUp: 0,
        DeviceOrientation.landscapeLeft: 90,
        DeviceOrientation.portraitDown: 180,
        DeviceOrientation.landscapeRight: 270,
      };
      final rotationCompensation = orientations[DeviceOrientation.portraitUp]!;
      final adjustedRotation = camera.lensDirection == CameraLensDirection.front
          ? (sensorOrientation + rotationCompensation) % 360
          : (sensorOrientation - rotationCompensation + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(adjustedRotation);
    }
    if (rotation == null) return null;
    _imageRotation = rotation;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || image.planes.isEmpty) return null;

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _stopCameraSafely() async {
    final controller = _cameraController;
    if (controller == null) return;
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _finishedSession = true;
    _timer?.cancel();
    _demoAnim.dispose();
    _cameraController?.dispose();
    _poseDetector?.close();
    super.dispose();
  }

  void _setCoach(Coach c) {
    _timer?.cancel();
    if (!mounted || _finishedSession) return;
    setState(() => _coach = c);
    if (c != Coach.green && c != Coach.gray) {
      _timer = Timer(const Duration(milliseconds: 3200), () {
        if (mounted && !_finishedSession) {
          setState(() {
            _coach = Coach.green;
            if (_isSquat) {
              _liveSuggestionEn = 'Ready — squat down slowly.';
              _liveSuggestionAr = 'جاهز — انزل للسكوات ببطء.';
            }
          });
        }
      });
    }
  }

  void _simSquatSequence(List<double> angles, double lean) {
    if (_paused || _finishedSession) return;
    final c = _squatAnalyzer.counter;
    final prev = c.counter;
    _squatAnalyzer.status = 'OK';
    for (final a in angles) {
      c.update(a, lean);
    }
    _squatAnalyzer.lastAngle = angles.last;
    _squatAnalyzer.lastLean = lean;
    _aiConfidence = 0.94;
    _syncFromSquatAnalyzer(prev);
  }

  void _addRep() {
    if (_paused || _finishedSession) return;
    setState(() {
      _reps++;
      _coach = Coach.green;
    });
    _timer?.cancel();
    if (_reps >= ex.reps) _finish();
  }

  void _warn() {
    if (_paused || _finishedSession) return;
    _warnCycle++;
    _flagged++;
    _setCoach(_warnCycle.isOdd ? Coach.amber : Coach.red);
  }

  void _lowConfidence() {
    if (_paused || _finishedSession) return;
    _setCoach(Coach.gray);
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_cameraUnavailable) {
      if (_paused) {
        _demoAnim.stop();
      } else if (!_demoAnim.isAnimating) {
        _demoAnim.repeat(reverse: true);
      }
    }
  }

  void _finish() {
    if (_finishedSession) return;
    _finishedSession = true;
    _timer?.cancel();
    _demoAnim.stop();
    _stopCameraSafely();
    final store = context.read<KhotwaStore>();
    final levelBefore = store.currentPatientPlan?.levelNumber;
    final s = context.read<AppState>();
    final correct = _reps;
    final wasNew = s.completeExercise(
      ex,
      correctReps: correct,
      incorrectReps: _flagged,
    );
    final planAfter = store.currentPatientPlan;
    final levelCompleted = planAfter != null &&
        (planAfter.status == PlanStatus.completed ||
            planAfter.awaitingLevelApproval ||
            (levelBefore != null && planAfter.levelNumber > levelBefore));
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ExerciseCompletedScreen(
        exercise: ex,
        correct: correct,
        incorrect: _flagged,
        pointsAwarded: wasNew,
        completedLevelNumber: levelCompleted ? levelBefore : null,
      ),
    ));
  }

  Future<void> _pain() async {
    _timer?.cancel();
    setState(() => _paused = true);
    _demoAnim.stop();
    await _stopCameraSafely();
    if (!mounted) return;
    final store = context.read<KhotwaStore>();
    final doctor = store.doctor;
    final s = context.read<AppState>();
    s.reportPain(correctReps: _reps, incorrectReps: _flagged);
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.warning_amber_rounded, color: K.red, size: 48),
        title: Text(s.tr('Stop immediately', 'توقف فوراً'),
            style: const TextStyle(color: K.red, fontWeight: FontWeight.w800)),
        content: Text(
          s.tr(
              'Stop immediately. Do not push through pain. ${doctor.fullNameEn} has been notified.',
              'توقف فوراً. لا تكمل رغم الألم. تم إبلاغ ${doctor.fullNameAr}.'),
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: K.red),
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.tr('Exit Session', 'الخروج من الجلسة')),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _end() async {
    final s = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tr('End session?', 'إنهاء الجلسة؟')),
        content: Text(s.tr('Your progress in this exercise will not be saved.',
            'تقدمك في التمرين ده مش هيتحفظ.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.tr('Keep going', 'كمّل'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.tr('End', 'إنهاء'),
                  style: const TextStyle(color: K.red))),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  Color get _coachColor {
    switch (_coach) {
      case Coach.green:
        return K.green;
      case Coach.amber:
        return K.amber;
      case Coach.red:
        return K.red;
      case Coach.gray:
        return const Color(0xFF6B7280);
    }
  }

  String _coachText(AppState s) {
    if (_isSquat && _liveSuggestionEn != null && _liveSuggestionAr != null) {
      return s.tr(_liveSuggestionEn!, _liveSuggestionAr!);
    }
    switch (_coach) {
      case Coach.green:
        return s.tr('Great form! Keep your back straight.',
            'أداء ممتاز! حافظ على استقامة ظهرك.');
      case Coach.amber:
        return s.tr('Slow down — control the lowering phase.',
            'أبطئ — تحكم في مرحلة النزول.');
      case Coach.red:
        return s.tr('Knee alignment drifting inward.',
            'محاذاة الركبة بتميل للداخل.');
      case Coach.gray:
        return s.tr('Body not fully visible — step slightly back.',
            'الجسم غير واضح بالكامل — ارجع خطوة للخلف.');
    }
  }

  IconData get _coachIcon {
    switch (_coach) {
      case Coach.green:
        return Icons.check_circle;
      case Coach.amber:
        return Icons.speed;
      case Coach.red:
        return Icons.warning_rounded;
      case Coach.gray:
        return Icons.visibility_off;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final skelColor = _coach == Coach.green
        ? const Color(0xFF4ADE80)
        : (_coach == Coach.gray ? Colors.grey : _coachColor);
    final confPct = (_aiConfidence * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      body: SafeArea(
        child: Column(children: [
          // top bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.tr(ex.nameEn, ex.nameAr),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800)),
                  Text(s.tr('Set 1 of ${ex.sets}', 'المجموعة 1 من ${ex.sets}'),
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ),
              if (cameras.length > 1) ...[
                IconButton.filledTonal(
                  onPressed: _switchCamera,
                  tooltip: s.tr('Switch Camera', 'تبديل الكاميرا'),
                  icon: const Icon(Icons.cameraswitch_rounded),
                ),
                const SizedBox(width: 6),
              ],
              IconButton.filledTonal(
                onPressed: _togglePause,
                tooltip: s.tr('Pause', 'إيقاف مؤقت'),
                icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                onPressed: _end,
                tooltip: s.tr('End Session', 'إنهاء الجلسة'),
                icon: const Icon(Icons.stop_rounded),
              ),
            ]),
          ),
          // coaching banner
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _coachColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: _coachColor.withValues(alpha: 0.4),
                    blurRadius: 14,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Row(children: [
              Icon(_coachIcon, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_coachText(s),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          if (_isSquat)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(children: [
                _metricPill(
                    s.tr('Stage', 'المرحلة'),
                    _squatAnalyzer.counter.stage ?? '--'),
                const SizedBox(width: 6),
                _metricPill(
                    s.tr('Knee', 'الركبة'),
                    _currentKneeAngle == null
                        ? '--°'
                        : '${_currentKneeAngle!.round()}°'),
                const SizedBox(width: 6),
                _metricPill(
                    s.tr('Lean', 'الميل'),
                    _currentTrunkLean == null
                        ? '--°'
                        : '${_currentTrunkLean!.round()}°'),
                const SizedBox(width: 6),
                _metricPill(
                    s.tr('Score', 'النتيجة'),
                    '${_squatAnalyzer.counter.summary()['score']}%'),
              ]),
            ),
          // camera viewport
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _coachColor.withValues(alpha: 0.6), width: 2),
                color: const Color(0xFF0E1628),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_isCameraInitialized && _cameraController != null)
                      CameraPreview(_cameraController!)
                    else if (_cameraUnavailable)
                      AnimatedBuilder(
                        animation: _demoAnim,
                        builder: (_, __) => CustomPaint(
                          painter: SkeletonPainter(
                            t: Curves.easeInOut.transform(_demoAnim.value),
                            color: skelColor,
                            dark: true,
                          ),
                        ),
                      )
                    else
                      const Center(child: CircularProgressIndicator()),

                    if (_isCameraInitialized &&
                        _cameraController != null &&
                        _imageSize != null)
                      CustomPaint(
                        painter: RealPosePainter(
                          poses: _poses,
                          imageSize: _imageSize!,
                          rotation: _imageRotation,
                          cameraLensDirection:
                              _cameraController!.description.lensDirection,
                          color: skelColor,
                          kneeAngle: _currentKneeAngle,
                        ),
                      ),

                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(children: [
                          Icon(
                              _cameraUnavailable
                                  ? Icons.smart_display_rounded
                                  : Icons.fiber_manual_record,
                              color: _cameraUnavailable ? K.amber : K.red,
                              size: 12),
                          const SizedBox(width: 4),
                          Text(
                              _paused
                                  ? s.tr('PAUSED', 'متوقف')
                                  : (_cameraUnavailable
                                      ? s.tr('DEMO', 'تجريبي')
                                      : 'LIVE'),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 10,
                      child: statusChip(
                          s.tr('AI confidence $confPct%', 'ثقة الذكاء $confPct%'),
                          confPct < 55 ? Colors.grey : K.green,
                          icon: Icons.memory),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // rep counter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              SizedBox(
                width: 84,
                height: 84,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: ex.reps > 0 ? (_reps / ex.reps).clamp(0.0, 1.0) : 0.0,
                  ),
                  duration: const Duration(milliseconds: 400),
                  builder: (_, v, __) => Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: v,
                        strokeWidth: 8,
                        backgroundColor: Colors.white12,
                        color: const Color(0xFF4ADE80),
                      ),
                    ),
                    Text('${(v * 100).round()}%',
                        style: const TextStyle(
                            color: Colors.white70, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.tr('REPS', 'التكرارات'),
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                          '${_reps.toString().padLeft(2, '0')} / ${ex.reps}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(s.tr('Flagged', 'ملاحظات'),
                    style: const TextStyle(color: Colors.white54, fontSize: 12)),
                Text('$_flagged',
                    style: const TextStyle(
                        color: K.amber,
                        fontSize: 26,
                        fontWeight: FontWeight.w800)),
              ]),
            ]),
          ),
          // demo control bar
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(s.tr('DEMO CONTROLS', 'أدوات العرض التجريبي'),
                  style: const TextStyle(
                      color: Colors.white38, fontSize: 10, letterSpacing: 1.2)),
              const SizedBox(height: 6),
              Row(children: [
                if (_isSquat) ...[
                  _demoBtn(
                      s.tr('+1 Good Squat', '+1 سكوات صحيح'),
                      K.green,
                      () => _simSquatSequence(
                          [175, 150, 110, 80, 110, 150, 175], 20)),
                  const SizedBox(width: 6),
                  _demoBtn(
                      s.tr('Go Lower', 'انزل أكتر'),
                      K.amber,
                      () => _simSquatSequence(
                          [175, 150, 120, 130, 150, 175], 20)),
                  const SizedBox(width: 6),
                  _demoBtn(
                      s.tr('Back Lean', 'ميل الظهر'),
                      K.red,
                      () => _simSquatSequence(
                          [175, 150, 100, 80, 100, 150, 175], 75)),
                ] else ...[
                  _demoBtn(s.tr('+1 Correct Rep', '+1 تكرار صحيح'), K.green,
                      _addRep),
                  const SizedBox(width: 6),
                  _demoBtn(s.tr('Trigger Form Warning', 'تحذير الأداء'), K.amber,
                      _warn),
                  const SizedBox(width: 6),
                  _demoBtn(s.tr('Low Confidence State', 'ثقة منخفضة'),
                      Colors.grey, _lowConfidence),
                ],
              ]),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: K.red, minimumSize: const Size.fromHeight(46)),
                  onPressed: _pain,
                  icon: const Icon(Icons.report_problem_rounded),
                  label: Text(s.tr('Report Pain / Discomfort', 'الإبلاغ عن ألم / انزعاج')),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _metricPill(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }

  Widget _demoBtn(String label, Color c, VoidCallback onTap) {
    return Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          side: BorderSide(color: c),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

// ----------------------------------------------- Exercise completed page
class ExerciseCompletedScreen extends StatelessWidget {
  final Exercise exercise;
  final int correct, incorrect;
  final bool pointsAwarded;
  final int? completedLevelNumber;
  const ExerciseCompletedScreen({
    super.key,
    required this.exercise,
    required this.correct,
    required this.incorrect,
    required this.pointsAwarded,
    this.completedLevelNumber,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final plan = context.watch<KhotwaStore>().currentPatientPlan;
    final next = s.nextExercise;
    final levelFinished = completedLevelNumber != null ||
        next == null ||
        (plan?.awaitingLevelApproval ?? false) ||
        plan?.status == PlanStatus.completed;
    final total = correct + incorrect;
    final acc = total == 0 ? 100 : (correct * 100 / total).round();
    final levelLabel = completedLevelNumber ?? plan?.levelNumber ?? 2;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.3, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                    color: K.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: K.green, size: 72),
              ),
            ),
            const SizedBox(height: 20),
            Text(s.tr('Exercise Completed', 'تم إكمال التمرين'),
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: K.navy)),
            const SizedBox(height: 4),
            Text(s.tr(exercise.nameEn, exercise.nameAr),
                style: const TextStyle(color: K.muted)),
            const SizedBox(height: 22),
            Row(children: [
              _box(s.tr('Correct reps', 'تكرارات صحيحة'), '$correct', K.green),
              const SizedBox(width: 12),
              _box(s.tr('Incorrect reps', 'تكرارات خاطئة'), '$incorrect', K.red),
            ]),
            const SizedBox(height: 12),
            Text(s.tr('Accuracy $acc%', 'الدقة $acc%'),
                style: const TextStyle(fontWeight: FontWeight.w700, color: K.navy)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                  color: pointsAwarded ? K.amber.withValues(alpha: 0.12) : K.tint,
                  borderRadius: BorderRadius.circular(30)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.stars_rounded,
                    color: pointsAwarded ? K.amber : K.blue),
                const SizedBox(width: 8),
                Text(
                    pointsAwarded
                        ? s.tr('+${exercise.points} Points Earned',
                            '+${exercise.points} نقطة مكتسبة')
                        : s.tr('Practice round – points already earned',
                            'جولة تدريب – النقاط اتحسبت قبل كده'),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: pointsAwarded ? K.amber : K.blue)),
              ]),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () {
                if (levelFinished) {
                  Navigator.of(context).pushReplacement(MaterialPageRoute(
                      builder: (_) => Level2CompletedScreen(
                            completedLevelNumber: levelLabel,
                          )));
                } else {
                  Navigator.of(context).pushReplacement(MaterialPageRoute(
                      builder: (_) => AiSessionScreen(exercise: next)));
                }
              },
              child: Text(levelFinished
                  ? (plan?.status == PlanStatus.completed
                      ? s.tr('Finish Plan', 'إنهاء الخطة')
                      : s.tr('Finish Level $levelLabel',
                          'إنهاء المستوى $levelLabel'))
                  : s.tr('Next Exercise', 'التمرين التالي')),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                s.setTab(1);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: Text(s.tr('Back to My Plan', 'الرجوع لخطتي')),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _box(String label, String v, Color c) => Expanded(
        child: kCard(
          child: Column(children: [
            Text(v,
                style: TextStyle(
                    fontSize: 34, fontWeight: FontWeight.w800, color: c)),
            Text(label, style: const TextStyle(color: K.muted, fontSize: 12)),
          ]),
        ),
      );
}

// ------------------------------------------------- Level completed page
class Level2CompletedScreen extends StatelessWidget {
  final int? completedLevelNumber;
  const Level2CompletedScreen({super.key, this.completedLevelNumber});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final store = context.watch<KhotwaStore>();
    final plan = store.currentPatientPlan;
    final doctor = store.doctor;
    final isPlanDone = plan?.status == PlanStatus.completed;
    final awaiting = plan?.awaitingLevelApproval ?? true;
    final levelNum = completedLevelNumber ?? plan?.levelNumber ?? 2;
    final nextNum = plan != null && !awaiting ? plan.levelNumber : levelNum + 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            const Icon(Icons.emoji_events_rounded, color: K.amber, size: 110),
            const SizedBox(height: 16),
            Text(
                isPlanDone
                    ? s.tr('Treatment Plan Completed!', 'تم إكمال خطة العلاج!')
                    : s.tr('Level $levelNum Completed!',
                        'تم إكمال المستوى $levelNum!'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, color: K.navy)),
            const SizedBox(height: 14),
            if (isPlanDone)
              statusChip(
                s.tr('All levels completed', 'كل المستويات اكتملت'),
                K.green,
                icon: Icons.verified,
              )
            else if (awaiting)
              statusChip(
                  s.tr('Submitted for ${doctor.fullNameEn}\'s Approval',
                      'تم الإرسال لموافقة ${doctor.fullNameAr}'),
                  K.amber,
                  icon: Icons.schedule)
            else
              statusChip(
                  s.tr('Level $nextNum Unlocked', 'المستوى $nextNum اتفتح'),
                  K.green,
                  icon: Icons.lock_open_rounded),
            const SizedBox(height: 18),
            Text(
              isPlanDone
                  ? s.tr(
                      'Amazing work! You completed your rehabilitation plan with ${doctor.fullNameEn}.',
                      'مجهود رائع! خلّصت خطة التأهيل بتاعتك مع ${doctor.fullNameAr}.')
                  : awaiting
                      ? s.tr(
                          'Level $nextNum will unlock once your doctor reviews your results.',
                          'المستوى $nextNum هيتفتح بعد ما دكتورك يراجع نتايجك.')
                      : s.tr(
                          'Level $nextNum is ready in My Plan whenever you want to start.',
                          'المستوى $nextNum جاهز في خطتي في أي وقت تحب تبدأ فيه.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: K.muted, height: 1.5),
            ),
            const SizedBox(height: 18),
            kCard(
              child: Row(children: [
                const Icon(Icons.stars_rounded, color: K.amber),
                const SizedBox(width: 10),
                Text(s.tr('Total points: ${s.points}', 'مجموع النقاط: ${s.points}'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () {
                s.setTab(0);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: Text(s.tr('Back to Home', 'الرجوع للرئيسية')),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                s.setTab(1);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: Text(s.tr('View My Plan', 'عرض خطتي')),
            ),
          ]),
        ),
      ),
    );
  }
}