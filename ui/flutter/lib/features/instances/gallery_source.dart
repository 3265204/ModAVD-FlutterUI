import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../../backend.dart' show PreviewFrame;
import '../../domain/instance_state.dart';
import '../../domain/values.dart';

/// Read-only projection for the list and screen wall. Neither can acquire a
/// write lease, edit application settings, or navigate to a different target.
abstract interface class InstanceSource {
  Object get sessionKey;
  bool get live;
  InstancePower power(Json row);
  InstanceActivity? activityFor(Json row, InstancePower value);
}

abstract interface class GallerySource implements InstanceSource {
  ValueListenable<bool> get viewSuspended;
  String get installationRoot;
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  });
  Future<Uint8List> captureManually(int index);
}
