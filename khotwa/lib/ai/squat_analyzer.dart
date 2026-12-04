import 'pose_math.dart';
import 'squat_counter.dart';

/// One landmark as ML Kit / MediaPipe gives it. x,y normalised 0..1,
/// likelihood = visibility. With google_mlkit_pose_detection map
/// PoseLandmark.x / .y (divide by image width/height) and .likelihood.
class Lm {
  final double x, y, visibility;
  const Lm(this.x, this.y, this.visibility);
}

/// Mirrors main.py: uses LEFT shoulder/hip/knee/ankle, visibility >= 0.6.
/// Feed [left] = {'shoulder':..,'hip':..,'knee':..,'ankle':..} per frame.
class SquatAnalyzer {
  final SquatCounter counter;
  final double minVisibility;
  String status = 'No person detected';
  double? lastAngle;
  double? lastLean;

  SquatAnalyzer({SquatCounter? counter, this.minVisibility = 0.6})
      : counter = counter ?? SquatCounter();

  void onFrame(Map<String, Lm>? left) {
    if (left == null) {
      status = 'No person detected';
      return;
    }
    const need = ['shoulder', 'hip', 'knee', 'ankle'];
    if (!need.every((k) => left[k] != null && left[k]!.visibility >= minVisibility)) {
      status = 'Body not clearly visible';
      return;
    }
    final s = left['shoulder']!, h = left['hip']!, k = left['knee']!, a = left['ankle']!;
    final angle = calculateAngle([h.x, h.y], [k.x, k.y], [a.x, a.y]);
    final lean = calculateTrunkLean([s.x, s.y], [h.x, h.y]);
    if (angle == null || lean == null) {
      status = 'Unreliable pose data';
      return;
    }
    status = 'OK';
    lastAngle = angle;
    lastLean = lean;
    counter.update(angle, lean);
  }
}
