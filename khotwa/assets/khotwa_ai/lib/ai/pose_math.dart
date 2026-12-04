import 'dart:math' as math;

/// Port of angle_calculation.py. Points are [x, y]. Returns null on bad data.
double? calculateAngle(List<double> a, List<double> b, List<double> c) {
  if (![a, b, c].every(_valid)) return null;
  final bax = a[0] - b[0], bay = a[1] - b[1];
  final bcx = c[0] - b[0], bcy = c[1] - b[1];
  final nba = math.sqrt(bax * bax + bay * bay);
  final nbc = math.sqrt(bcx * bcx + bcy * bcy);
  if (nba <= 1e-8 || nbc <= 1e-8) return null;
  final cosine = ((bax * bcx + bay * bcy) / (nba * nbc)).clamp(-1.0, 1.0);
  final angle = math.acos(cosine) * 180 / math.pi;
  return angle.isFinite ? angle : null;
}

/// Trunk angle from vertical. 0 = upright, 90 = horizontal.
double? calculateTrunkLean(List<double> shoulder, List<double> hip) {
  if (!_valid(shoulder) || !_valid(hip)) return null;
  final dx = (shoulder[0] - hip[0]).abs();
  final dy = (shoulder[1] - hip[1]).abs();
  if (math.sqrt(dx * dx + dy * dy) <= 1e-8) return null;
  final lean = math.atan2(dx, dy) * 180 / math.pi;
  return lean.isFinite ? lean : null;
}

bool _valid(List<double> p) =>
    p.length == 2 && p[0].isFinite && p[1].isFinite;
