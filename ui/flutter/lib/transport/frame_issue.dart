import 'dart:io';

import 'package:path/path.dart' as path;

import '../domain/manager_problem.dart';

/// Never branch on server prose. In particular, a 500 does not by itself
/// imply an incomplete installation. This policy is for /screenshot only.
enum FrameIssue {
  booting,
  retry,
  missingRuntime,
  unsupported,
  other;

  static FrameIssue classify(Object error) => switch (error) {
    Problem(status: 409) => booting,
    Problem(status: 500) => retry,
    Problem(status: 501) => unsupported,
    _ => other,
  };

  static Future<FrameIssue> gallery(
    Object error, {
    required Future<bool> Function() runtimeMissing,
  }) async {
    final issue = classify(error);
    if (issue != retry) return issue;
    try {
      return await runtimeMissing() ? missingRuntime : retry;
    } on FileSystemException {
      // A denied read does not establish that a runtime is absent.
      return retry;
    }
  }
}

Future<bool> missingSharedRuntime(String root) async {
  if (!Platform.isWindows || !RegExp(r'^[a-zA-Z]:\\').hasMatch(root)) {
    return false;
  }
  final extras = Directory(path.join(root, 'extras'));
  try {
    return !await extras
        .list(followLinks: false)
        .any(
          (file) =>
              path.basename(file.path).toLowerCase() == 'modavd_extras.dll',
        );
  } on FileSystemException catch (error) {
    // On Windows, distinguish a missing file/directory from access denied.
    return const {2, 3}.contains(error.osError?.errorCode);
  }
}
