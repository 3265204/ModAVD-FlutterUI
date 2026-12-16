/// Pixel-distance samples from the original Settings recording (1182x896).
/// Times are original presentation timestamps relative to the first frame of
/// the entering body. In-motion duplicates are kept; settled frames end the
/// track. The capture starts earlier, but waiting on the old scene is not an
/// animation and does not delay an accepted command.
final class RecordedMotion {
  const RecordedMotion(this.referenceExtent, this.frames);

  final int referenceExtent;
  final List<(int microseconds, int pixels)> frames;

  Duration get duration => Duration(microseconds: frames.last.$1);
  double get viewportLead => frames.first.$2 / referenceExtent;

  /// Sample the capture on any refresh rate without inventing another ease.
  double remaining(double progress) {
    if (progress <= 0) return 1;
    if (progress >= 1) return 0;
    final elapsed = progress * frames.last.$1;
    for (var i = 1; i < frames.length; i++) {
      final (t1, p1) = frames[i];
      if (t1 >= elapsed) {
        final (t0, p0) = frames[i - 1];
        final f = (elapsed - t0) / (t1 - t0);
        return (p0 + (p1 - p0) * f) / frames.first.$2;
      }
    }
    return 0;
  }
}

abstract final class SettingsMotionRecording {
  static const enter = RecordedMotion(860, [
    (0, 147),
    (16630, 83),
    (33360, 51),
    (50220, 33),
    (67030, 22),
    (83950, 22),
    (100750, 10),
    (117600, 7),
    (134880, 7),
    (151640, 5),
    (168440, 3),
    (185410, 2),
    (202080, 1),
    (218750, 0),
  ]);

  static const back = RecordedMotion(860, [
    (0, 147),
    (16640, 82),
    (33470, 51),
    (50790, 33),
    (67720, 24),
    (84440, 16),
    (101290, 16),
    (118160, 11),
    (135150, 7),
    (152010, 5),
    (168800, 3),
    (185550, 2),
    (202360, 1),
    (219010, 1),
    (235740, 0),
  ]);

  static const sectionLater = RecordedMotion(780, [
    (0, 139),
    (16760, 139),
    (33560, 76),
    (50520, 45),
    (67180, 28),
    (84000, 19),
    (100640, 12),
    (117300, 12),
    (134090, 8),
    (150740, 5),
    (167930, 3),
    (184560, 2),
    (201220, 1),
    (217870, 1),
    (235000, 0),
  ]);

  static const sectionEarlier = RecordedMotion(780, [
    (0, 140),
    (17020, 76),
    (34320, 45),
    (51050, 29),
    (67980, 19),
    (84680, 19),
    (101930, 13),
    (118680, 8),
    (135490, 6),
    (152500, 3),
    (169410, 2),
    (186050, 1),
    (202840, 1),
    (219670, 1),
    (236330, 0),
  ]);
}
