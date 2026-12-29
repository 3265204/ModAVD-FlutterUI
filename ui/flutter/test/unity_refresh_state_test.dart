import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/unity_refresh_state.dart';

void main() {
  test(
    'Unity force is isolated from self-test preferences and fails closed',
    () {
      const row = {
        'index': 2,
        'available': true,
        'target': 165,
        'enabled': true,
      };
      final old = UnityRefreshState.read(row, 2);
      expect(old.forceEnabled, isFalse);
      expect(old.canForce, isFalse);
      const force = {...row, 'force_supported': true, 'force_profiles': 3};
      expect(UnityRefreshState.read(force, 2).canForce, isTrue);
      expect(UnityRefreshState.read(force, 2).forceProfiles, 3);
      expect(UnityRefreshState.read(force, 3).canForce, isFalse);
      expect(
        UnityRefreshState.read({...force, 'target': 60}, 2).canForce,
        isFalse,
      );
      expect(
        UnityRefreshState.read({
          ...force,
          'target': 60,
          'available': false,
          'force_enabled': true,
        }, 2).canForce,
        isTrue,
      );
    },
  );
  const ready = {
    'index': 3,
    'available': true,
    'enabled': true,
    'target': 240,
    'state': 'ready',
  };
  test('requires an explicit Next engine capability', () {
    const supported = {
      'engine': 'next',
      'engine_caps': {'known': true, 'unity_refresh': true},
    };
    expect(supportsUnityRefresh(supported), isTrue);
    expect(supportsUnityRefresh({...supported, 'engine': 'classic'}), isFalse);
    expect(supportsUnityRefresh({'engine': 'next'}), isFalse);
    expect(
      supportsUnityRefresh({
        ...supported,
        'engine_caps': {'known': false, 'unity_refresh': true},
      }),
      isFalse,
    );
  });

  test('a missing or malformed opt-in always defaults to off', () {
    final defaults = <String, dynamic>{...ready}..remove('enabled');
    for (final data in [
      defaults,
      for (final flag in [null, false, 'true', 1])
        {...defaults, 'enabled': flag},
    ]) {
      final state = UnityRefreshState.read(data, 3);
      expect(state.enabled, isFalse);
      expect(state.canCheckApp, isFalse);
      expect(state.canTest(linux: true), isFalse);
    }
  });

  test('requires available component, enabled setting and high refresh', () {
    expect(UnityRefreshState.read(ready, 3).canTest(linux: true), isTrue);
    expect(
      UnityRefreshState.read({...ready, 'target': 300}, 3).canTest(linux: true),
      isTrue,
    );
    expect(
      UnityRefreshState.read({...ready, 'target': 500}, 3).canTest(linux: true),
      isTrue,
    );
    expect(
      UnityRefreshState.read({...ready, 'target': 60}, 3).canTest(linux: true),
      isFalse,
    );
    expect(
      UnityRefreshState.read({
        ...ready,
        'enabled': false,
      }, 3).canTest(linux: true),
      isFalse,
    );
    expect(
      UnityRefreshState.read({
        ...ready,
        'available': false,
      }, 3).canTest(linux: true),
      isFalse,
    );
    expect(UnityRefreshState.read(ready, 4).canTest(linux: true), isFalse);
  });
  test('allows component preparation or repair only with engine support', () {
    expect(UnityRefreshState.read(ready, 3).canPrepare, isTrue);
    expect(UnityRefreshState.read(ready, 4).canPrepare, isFalse);
    final missing = {...ready, 'available': false, 'state': 'unavailable'};
    expect(UnityRefreshState.read(missing, 3).canPrepare, isFalse);
    expect(
      UnityRefreshState.read({...missing, 'installable': true}, 3).canPrepare,
      isTrue,
    );
  });
  test('Linux requires a ready preflight even after a prior observation', () {
    for (final status in [
      'testing',
      'unexpected',
      'unavailable',
      'skipped',
      'unsupported',
      'error',
      null,
    ]) {
      expect(
        UnityRefreshState.read({
          ...ready,
          'state': status,
        }, 3).canTest(linux: true),
        isFalse,
        reason: status,
      );
    }
    final observed = UnityRefreshState.read({...ready, 'state': 'observed'}, 3);
    expect(observed.status, UnityRefreshStatus.observed);
    expect(observed.canTest(linux: true), isFalse);
    expect(observed.canTest(linux: false), isTrue);
  });

  test('rejects a response for another package', () {
    final state = UnityRefreshState.read(
      {...ready, 'package': 'dev.other'},
      3,
      package: 'dev.example',
    );
    expect(state.valid, isFalse);
    expect(state.canTest(linux: true), isFalse);
  });
}
