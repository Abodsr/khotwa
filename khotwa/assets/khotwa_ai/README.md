# Khotwa AI: Dart port of the squat logic

Source: Khotwa-AI-Hackathon (Python, MediaPipe). That repo has ONE exercise: squat.

## How the Python judges a squat
- Landmarks: LEFT shoulder, hip, knee, ankle. All must have visibility >= 0.6, otherwise the frame is skipped.
- Knee angle = angle at knee between hip and ankle. Trunk lean = angle of shoulder-hip line from vertical.
- State machine: wait until knee angle >= 140 (UP). Angle < 155 starts DOWN. Back to >= 140 finishes a rep.
- A rep is good if min knee angle <= 90 (depth) AND max lean <= 65. Else feedback "Go lower!" or "Keep your back straighter!".
- Session score = good reps / total reps * 100.
Not in the repo: other exercises, API, FastAPI server, backend. The README lists them only as plans.

## Files
- lib/ai/pose_math.dart: calculateAngle, calculateTrunkLean
- lib/ai/squat_counter.dart: SquatCounter (same thresholds), summary() JSON
- lib/ai/squat_analyzer.dart: per-frame wrapper with the visibility check
- test/squat_test.dart: 6 tests

## Wiring into the Flutter app (not done or tested here)
pubspec: google_mlkit_pose_detection, camera. Per camera frame:

    final poses = await poseDetector.processImage(inputImage);
    if (poses.isEmpty) { analyzer.onFrame(null); return; }
    final lm = poses.first.landmarks;
    Lm f(PoseLandmarkType t) { final l = lm[t]!; return Lm(l.x / imgW, l.y / imgH, l.likelihood); }
    analyzer.onFrame({
      'shoulder': f(PoseLandmarkType.leftShoulder), 'hip': f(PoseLandmarkType.leftHip),
      'knee': f(PoseLandmarkType.leftKnee), 'ankle': f(PoseLandmarkType.leftAnkle)});
    // analyzer.counter.counter, .feedback, .stage drive the UI.
    // On finish: analyzer.counter.summary() -> write to the session store (correct/incorrect reps, score).

Use the SAME normalisation for x and y as the Python (0..1 each). Mind camera rotation on Android/iOS and front-camera mirroring.
