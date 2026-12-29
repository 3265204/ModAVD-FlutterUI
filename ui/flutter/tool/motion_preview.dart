import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/manager_launch.dart';
import 'package:modavd_fluent/main.dart' show Launcher;
import 'package:modavd_fluent/model.dart';

import 'motion_frame_probe.dart';

/// Windows hot-reload target for checking motion. Does not run the normal
/// bootstrap, read appearance from disk, attach to a manager, or start ADB.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Banner(
        message: 'DEV · FIXTURE',
        location: BannerLocation.bottomEnd,
        color: const Color(0xff95382e),
        child: Launcher(manager: MotionPreviewManager()),
      ),
    ),
  );
}

class MotionPreviewManager extends Manager {
  MotionPreviewManager({this.probeFrames = true})
    : super.forLaunch(const ManagerLaunch()) {
    live = true;
    info = {
      'api_version': 1,
      'root': {
        'engines': [
          {'kind': 'classic'},
          {'kind': 'next'},
        ],
        'keymap_supported': true,
      },
      'version': 'DEV fixture',
    };
    instances = [
      for (final (i, name) in [
        'Pixel 8',
        'Android 17',
        '测试机 · 大屏',
        'Tablet',
        '备用设备',
        'Android 14',
        'Wide display',
        'Compact',
      ].indexed)
        {
          'index': i,
          'title': name,
          'status': 'offline',
          'running': false,
          'booted': false,
          'engine': i.isEven ? 'classic' : 'next',
          'config': {
            'cpu': 4,
            'memory_mb': 4096,
            'width': i == 6 ? 1920 : 1080,
            'height': i == 6 ? 1080 : 1920,
            'fps': 60,
          },
          'engine_caps': {'known': true, 'keymap': true, 'boot': false},
        },
    ];
    jobs = [
      {
        'id': 'fixture-1',
        'index': 0,
        'kind': 'create',
        'state': 'done',
        'created_at': '2026-12-16T08:00:00Z',
      },
    ];
    uiPreferences.value = (
      theme: 'dark',
      languageChoice: 'zh-CN',
      language: 'zh-CN',
      systemLanguage: 'zh-CN',
    );
  }

  final bool probeFrames;
  final _FixtureBackend _fixture = _FixtureBackend();

  @override
  bool get connected {
    if (probeFrames) MotionFrameProbe.attach();
    return true;
  }

  @override
  Backend get api => _fixture;

  @override
  void setViewSuspended(bool paused) => viewSuspended.value = paused;

  @override
  Future<void> writeTheme(String value) async {
    if (!const {'system', 'light', 'dark'}.contains(value)) return;
    final old = uiPreferences.value;
    uiPreferences.value = (
      theme: value,
      languageChoice: old.languageChoice,
      language: old.language,
      systemLanguage: old.systemLanguage,
    );
  }

  @override
  Future<void> writeLanguage(String value) async {
    if (!const {'auto', 'zh-CN', 'en'}.contains(value)) return;
    final old = uiPreferences.value;
    uiPreferences.value = (
      theme: old.theme,
      languageChoice: value,
      language: value == 'auto' ? 'zh-CN' : value,
      systemLanguage: old.systemLanguage,
    );
  }

  @override
  Future<void> connect(String selected, {bool launch = false}) async =>
      throw UnsupportedError('DEV: no manager connection');

  @override
  Future<void> connectSession(Future<Session> Function() open) async =>
      throw UnsupportedError('DEV: no session connection');

  @override
  Future<void> refresh() async => notifyListeners();

  @override
  void disconnect() {}

  @override
  Future<Uint8List> captureManually(int index) async =>
      throw UnsupportedError('DEV: no simulator capture');

  @override
  void dispose() {
    _fixture.close();
    super.dispose();
  }
}

class _FixtureBackend extends Backend {
  _FixtureBackend()
    : super(
        Session.parse('motion-preview-fixture', {
          'root': 'motion-preview-fixture',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
      );

  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Map<String, dynamic>? query,
    List<String>? files,
    String field = 'file',
    Uint8List? raw,
    bool binary = false,
    bool plain = false,
  }) async {
    if (method != 'GET' || files != null || raw != null) {
      throw UnsupportedError('DEV: operation blocked');
    }
    if (plain && RegExp(r'^/instances/\d+/log$').hasMatch(route)) {
      // Fixture-only content for checking mixed-script log typography.
      return '00:01:00 I/Launcher: READY · 模拟器就绪\n'
          '00:01:01 D/Instance: id=0 packet=DEV_FIXTURE_01928374650192837465'
          '01928374650192837465019283746501928374650192837465 · 连接正常';
    }
    return switch (route) {
      '/components' => {
        'components': [
          for (final (id, version) in [
            if (query?['engine'] == 'next')
              ('next-emulator', '37.0.0')
            else
              ('emulator', '35.6.11'),
            ('system-image', query?['engine'] == 'next' ? 'API 37' : 'API 34'),
            ('platform-tools', '36.0.0'),
          ])
            {'id': id, 'version': version, 'build': version, 'installed': true},
        ],
      },
      _ => <String, dynamic>{},
    };
  }

  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void>? canceled, {
    String? after,
  }) async => (png: null, frame: null);

  @override
  Stream<Event> events({Future<void>? abort}) => const Stream.empty();
}
