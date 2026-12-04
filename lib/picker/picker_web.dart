import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// Un <input type="file"> real e invisible que se pone encima del botón.
/// Así el toque lo recibe directamente el navegador y el móvil abre
/// su menú nativo (cámara, fototeca o archivos), también en Safari/iPhone.
Widget webFilePicker({required void Function(Uint8List bytes) onPicked}) {
  return HtmlElementView.fromTagName(
    tagName: 'input',
    onElementCreated: (Object element) {
      final input = element as web.HTMLInputElement;
      input.type = 'file';
      input.accept = 'image/*';
      input.style
        ..opacity = '0'
        ..width = '100%'
        ..height = '100%'
        ..cursor = 'pointer';
      input.onchange = ((web.Event _) {
        final files = input.files;
        if (files == null || files.length == 0) return;
        final file = files.item(0);
        if (file == null) return;
        final reader = web.FileReader();
        reader.onload = ((web.Event _) {
          final result = reader.result;
          if (result != null) {
            onPicked((result as JSArrayBuffer).toDart.asUint8List());
          }
          input.value = ''; // permite volver a elegir la misma foto
        }).toJS;
        reader.readAsArrayBuffer(file);
      }).toJS;
    },
  );
}
