import 'dart:typed_data';
import 'dart:ui' as ui;

/// Encodes one captured report page. Off the web the engine encodes the PNG away
/// from the UI thread, and the PDF is assembled in a background isolate.
Future<Uint8List> encodeSummaryPage(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
