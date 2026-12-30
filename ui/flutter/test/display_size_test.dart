import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/display_size.dart';
import 'package:modavd_fluent/domain/instance_target.dart';

void main() {
  test('accepts even landscape canvases within the backend limits', () {
    expect(const DisplaySize(160, 160).valid, isTrue);
    expect(const DisplaySize(4096, 2160).valid, isTrue);
    expect(const DisplaySize(4098, 2160).valid, isFalse);
    expect(const DisplaySize(1600, 158).valid, isFalse);
    expect(const DisplaySize(1601, 900).valid, isFalse);
    expect(const DisplaySize(900, 1600).valid, isFalse);
  });

  test('an edit supplies the other edge without sending preset zero', () {
    final size = DisplaySize.fromConfig({'width': 900, 'height': 1600});
    expect(size.patch({'width': 1920}), {'width': 1920, 'height': 900});
    expect(size.patch({'resolution': 0, 'height': 960}), {
      'width': 1600,
      'height': 960,
    });
    expect(size.patch({'resolution': 720}), {'resolution': 720});
    expect(size.patch({'dpi': 320, 'orientation': 'portrait'}), {
      'dpi': 320,
      'orientation': 'portrait',
    });
  });

  test('a changed canvas conflicts only with display size edits', () {
    final before = {
      'config': {'resolution': 0, 'width': 1600, 'height': 900},
    };
    final after = {
      'config': {'resolution': 0, 'width': 1920, 'height': 900},
    };
    for (final key in ['width', 'height', 'resolution']) {
      expect(settingsConflict(before, after, [key]), isTrue);
    }
    expect(settingsConflict(before, after, ['dpi', 'orientation']), isFalse);
  });
}
