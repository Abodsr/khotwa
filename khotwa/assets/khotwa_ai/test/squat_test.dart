import 'package:test/test.dart';
import 'package:khotwa_ai/ai/pose_math.dart';
import 'package:khotwa_ai/ai/squat_counter.dart';
import 'package:khotwa_ai/ai/squat_analyzer.dart';

void main() {
  test('angle matches python self-tests', () {
    expect(calculateAngle([0, 1], [0, 0], [1, 0]), closeTo(90, 1e-9));
    expect(calculateAngle([0, 1], [0, 0], [0, -1]), closeTo(180, 1e-9));
    expect(calculateAngle([1, 1], [0, 0], [1, 0]), closeTo(45, 1e-9));
    expect(calculateAngle([0, 0], [0, 0], [1, 1]), isNull);
    expect(calculateAngle([double.nan, 1], [0, 0], [1, 1]), isNull);
  });

  test('trunk lean matches python self-tests', () {
    expect(calculateTrunkLean([0, 0], [0, 1]), closeTo(0, 1e-9));
    expect(calculateTrunkLean([1, 0], [0, 1]), closeTo(45, 1e-9));
    expect(calculateTrunkLean([1, 0], [0, 0]), closeTo(90, 1e-9));
    expect(calculateTrunkLean([0, 0], [0, 0]), isNull);
  });

  test('counter reproduces the Python result on the same sequence', () {
    // Expected values were produced by running the original
    // exercise_detection.SquatCounter on this exact input.
    final s = SquatCounter();
    s.update(175, 20);
    for (final a in [150, 120, 100, 80, 70, 100, 145, 175]) s.update(a.toDouble(), 25);
    for (final a in [150, 130, 120, 130, 150, 175]) s.update(a.toDouble(), 25);
    for (final a in [150, 100, 80, 100, 150, 175]) s.update(a.toDouble(), 80);
    for (final a in [150, 100, 80]) s.update(a.toDouble(), 30); // unfinished rep
    final sum = s.summary();
    expect(sum['total_reps'], 3);
    expect(sum['good_reps'], 1);
    expect(sum['bad_reps'], 2);
    expect(sum['score'], 33);
    expect(s.repLog[0].minAngle, 70);
    expect(s.repLog[0].fullyGood, isTrue);
    expect(s.repLog[1].depthOk, isFalse);
    expect(s.repLog[2].backOk, isFalse);
    expect(s.repLog[2].maxLean, 80);
  });

  test('feedback strings', () {
    final s = SquatCounter()..update(175, 10);
    for (final a in [150, 130, 150, 175]) s.update(a.toDouble(), 10);
    expect(s.feedback, 'Go lower!');
  });

  test('analyzer skips low-visibility frames', () {
    final an = SquatAnalyzer();
    final low = {
      'shoulder': const Lm(0.5, 0.2, 0.9),
      'hip': const Lm(0.5, 0.5, 0.9),
      'knee': const Lm(0.5, 0.7, 0.3),
      'ankle': const Lm(0.5, 0.9, 0.9),
    };
    an.onFrame(low);
    expect(an.status, 'Body not clearly visible');
    expect(an.counter.stage, isNull);
    an.onFrame(null);
    expect(an.status, 'No person detected');
  });

  test('analyzer: synthetic standing->squat->standing counts one good rep', () {
    final an = SquatAnalyzer();
    Map<String, Lm> frame(double kneeAngleDeg) {
      // hip above knee; ankle placed so the knee angle equals kneeAngleDeg
      const hip = Lm(0.5, 0.4, 1), knee = Lm(0.5, 0.6, 1);
      final r = kneeAngleDeg * 3.141592653589793 / 180;
      // vector knee->hip is (0,-0.2); rotate by r for knee->ankle
      final ax = 0.5 - 0.2 * -1 * _sin(r) * -1;
      final ay = 0.6 + -0.2 * _cos(r);
      return {
        'shoulder': const Lm(0.5, 0.1, 1),
        'hip': hip,
        'knee': knee,
        'ankle': Lm(ax, ay, 1),
      };
    }
    for (final a in [175, 150, 110, 80, 110, 150, 175]) an.onFrame(frame(a.toDouble()));
    expect(an.counter.counter, 1);
    expect(an.counter.repLog.first.minAngle, closeTo(80, 0.01));
    expect(an.counter.repLog.first.fullyGood, isTrue);
  });
}

double _sin(double x) => _s(x);
double _cos(double x) => _s(x + 1.5707963267948966);
double _s(double x) {
  // tiny Taylor sin, enough for test geometry
  x = (x + 3.141592653589793) % (2 * 3.141592653589793) - 3.141592653589793;
  double t = x, sum = x;
  for (var n = 1; n < 12; n++) {
    t *= -x * x / ((2 * n) * (2 * n + 1));
    sum += t;
  }
  return sum;
}
