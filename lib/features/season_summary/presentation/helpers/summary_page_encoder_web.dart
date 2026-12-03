import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:web/web.dart' as web;

/// Encodes one captured report page as a JPEG with the browser's own encoder.
///
/// The web has no background isolate, and the `pdf` package embeds a JPEG as it
/// is, while a PNG would be decoded and compressed again on the UI thread.
Future<Uint8List> encodeSummaryPage(ui.Image image) async {
  // Straight (not premultiplied) alpha is what `ImageData` expects.
  final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final pixels = data!.buffer.asUint8ClampedList(data.offsetInBytes, data.lengthInBytes);
  final source = _canvas(image.width, image.height);
  _context(source).putImageData(web.ImageData(pixels.toJS, image.width, image.height.toJS), 0, 0);
  // JPEG has no transparency, and a partly covered edge row would turn into a dark line.
  final canvas = _canvas(image.width, image.height);
  _context(canvas)
    ..fillStyle = 'white'.toJS
    ..fillRect(0, 0, image.width, image.height)
    ..drawImage(source, 0, 0);

  final encoded = Completer<web.Blob>();
  canvas.toBlob(
    (web.Blob? blob) {
      if (blob == null) {
        encoded.completeError(StateError('The browser could not encode the page.'));
      } else {
        encoded.complete(blob);
      }
    }.toJS,
    'image/jpeg',
    0.92.toJS,
  );
  final buffer = await (await encoded.future).arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

web.HTMLCanvasElement _canvas(int width, int height) => web.HTMLCanvasElement()
  ..width = width
  ..height = height;

web.CanvasRenderingContext2D _context(web.HTMLCanvasElement canvas) => canvas.getContext('2d')! as web.CanvasRenderingContext2D;
