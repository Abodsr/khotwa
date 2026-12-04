/// Port of SquatCounter in exercise_detection.py (same thresholds and logic).
class RepRecord {
  final int rep;
  final double minAngle;
  final bool depthOk;
  final double maxLean;
  final bool backOk;
  bool get fullyGood => depthOk && backOk;
  RepRecord(this.rep, this.minAngle, this.depthOk, this.maxLean, this.backOk);

  Map<String, dynamic> toJson() => {
        'rep': rep,
        'min_angle': double.parse(minAngle.toStringAsFixed(2)),
        'depth_ok': depthOk,
        'max_lean': double.parse(maxLean.toStringAsFixed(2)),
        'back_ok': backOk,
        'fully_good': fullyGood,
      };
}

class SquatCounter {
  final double upThreshold, startThreshold, goodDepth, maxLean;
  SquatCounter({
    this.upThreshold = 140,
    this.startThreshold = 155,
    this.goodDepth = 90,
    this.maxLean = 65,
  });

  String? stage; // null, 'UP', 'DOWN'
  double _minAngle = 180;
  double _maxLeanSeen = 0;
  int counter = 0;
  String feedback = 'Stand straight';
  final List<RepRecord> repLog = [];

  void update(double angle, [double? lean]) {
    if (!angle.isFinite) return;
    if (lean != null && !lean.isFinite) return;

    if (stage == null) {
      if (angle >= upThreshold) {
        stage = 'UP';
        feedback = 'Ready';
      }
      return;
    }
    if (stage == 'UP') {
      if (angle < startThreshold) {
        stage = 'DOWN';
        _minAngle = angle;
        _maxLeanSeen = lean ?? 0;
      }
    } else if (stage == 'DOWN') {
      if (angle < _minAngle) _minAngle = angle;
      if (lean != null && lean > _maxLeanSeen) _maxLeanSeen = lean;
      if (angle >= upThreshold) {
        _finishRep();
        stage = 'UP';
      }
    }
  }

  void _finishRep() {
    counter++;
    final depthOk = _minAngle <= goodDepth;
    final backOk = _maxLeanSeen <= maxLean;
    if (depthOk && backOk) {
      feedback = 'Good rep!';
    } else if (!depthOk) {
      feedback = 'Go lower!';
    } else {
      feedback = 'Keep your back straighter!';
    }
    repLog.add(RepRecord(counter, _minAngle, depthOk, _maxLeanSeen, backOk));
    _minAngle = 180;
    _maxLeanSeen = 0;
  }

  int get goodReps => repLog.where((r) => r.fullyGood).length;
  int get badReps => repLog.length - goodReps;

  Map<String, dynamic> summary() {
    final total = repLog.length;
    return {
      'total_reps': total,
      'good_reps': goodReps,
      'bad_reps': badReps,
      'score': total > 0 ? (goodReps / total * 100).round() : 0,
      'reps': repLog.map((r) => r.toJson()).toList(),
    };
  }
}
