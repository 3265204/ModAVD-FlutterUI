import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/transport/frame_issue.dart';

void main() {
  test(
    'capture advice uses the endpoint status and a positive runtime check, not server language',
    () async {
      var calls = 0;
      Future<bool> absent() async {
        calls++;
        return true;
      }

      for (final message in ['opaque', '取不到画面', 'could not capture', 'الفشل']) {
        final failure = Problem(message, 500);
        expect(
          await FrameIssue.gallery(failure, runtimeMissing: absent),
          FrameIssue.missingRuntime,
        );
        expect(
          await FrameIssue.gallery(failure, runtimeMissing: () async => false),
          FrameIssue.retry,
        );
        expect(
          await FrameIssue.gallery(
            failure,
            runtimeMissing: () async => throw const FileSystemException(),
          ),
          FrameIssue.retry,
        );
      }
      for (final entry in {
        409: FrameIssue.booting,
        501: FrameIssue.unsupported,
        404: FrameIssue.other,
      }.entries) {
        expect(
          await FrameIssue.gallery(
            Problem('取不到画面', entry.key),
            runtimeMissing: absent,
          ),
          entry.value,
        );
      }
      expect(calls, 4);
    },
  );
  test(
    'redaction stays locale-neutral without changing unrelated instance names and paths',
    () {
      final text = safe("测试 D:\\测试\\关闭.txt ?token=secret ${'a' * 64}");
      expect(text, contains(r'测试 D:\测试\关闭.txt'));
      expect(text, isNot(contains('secret')));
      expect(text, isNot(contains('a' * 64)));
      expect(text, isNot(contains('已隐藏')));
    },
  );
}
