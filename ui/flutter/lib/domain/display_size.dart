import 'values.dart';

/// The guest canvas stays wide. Rotation is a separate setting, including
/// for older instances that still have a tall hardware canvas.
final class DisplaySize {
  const DisplaySize(this.width, this.height);
  final int width, height;

  factory DisplaySize.fromConfig(Json config) {
    final w = int.tryParse(val(config['width'])) ?? 1600;
    final h = int.tryParse(val(config['height'])) ?? 900;
    return w >= h ? DisplaySize(w, h) : DisplaySize(h, w);
  }

  bool get valid =>
      width >= height &&
      height >= 160 &&
      width <= 4096 &&
      width.isEven &&
      height.isEven;

  Json get fields => {'width': width, 'height': height};

  /// Forms return only changed fields. Rebuild the pair when one side changes.
  DisplaySize? edit(Json changes) {
    if (changes['resolution'] != 0 &&
        !changes.containsKey('width') &&
        !changes.containsKey('height')) {
      return null;
    }
    return DisplaySize(
      changes['width'] as int? ?? width,
      changes['height'] as int? ?? height,
    );
  }

  Json patch(Json changes) {
    final size = edit(changes);
    if (size == null) return changes;
    return {...changes, ...size.fields}..remove('resolution');
  }
}
