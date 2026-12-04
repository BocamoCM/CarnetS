import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// En Android/iOS no se usa: allí se usa image_picker.
Widget webFilePicker({required void Function(Uint8List bytes) onPicked}) =>
    const SizedBox.shrink();
