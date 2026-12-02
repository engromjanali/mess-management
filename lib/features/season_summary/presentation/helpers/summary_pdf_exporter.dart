import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Turns the on-screen report into a PDF, then saves or shares it.
///
/// The report is rasterized from the widget tree instead of laid out with the
/// `pdf` package: that package can't shape Bengali, while Flutter's own text
/// rendering handles English, Bengali and Arabic (RTL) alike.
class SummaryPdfExporter {
  const SummaryPdfExporter._();

  static const double _pixelRatio = 2.5;

  /// Captures [boundary] (the full report, even where it scrolls off screen) as A4 pages.
  static Future<Uint8List> build(RenderRepaintBoundary boundary) async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final pageHeight = (image.width * PdfPageFormat.a4.height / PdfPageFormat.a4.width).floor();
    final document = pw.Document();
    for (var top = 0; top < image.height; top += pageHeight) {
      final sliceHeight = (image.height - top).clamp(1, pageHeight);
      final png = await _slice(image, top, sliceHeight);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Align(alignment: pw.Alignment.topCenter, child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fitWidth, width: PdfPageFormat.a4.width)),
        ),
      );
    }
    return document.save();
  }

  /// Opens the system share sheet (on the web the browser downloads the file instead).
  static Future<void> share(Uint8List pdf, {required String filename}) => Printing.sharePdf(bytes: pdf, filename: filename);

  /// Saves [pdf] as a file. The web downloads it through the browser and desktop
  /// writes it to the Downloads folder (the returned path); phones have no folder
  /// the user can reach from the app, so they use the share sheet ("Save to files").
  static Future<String?> download(Uint8List pdf, {required String filename}) async {
    if (kIsWeb || Platform.isAndroid || Platform.isIOS) {
      await share(pdf, filename: filename);
      return null;
    }
    final directory = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    final file = File('${directory.path}${Platform.pathSeparator}$filename');
    await file.writeAsBytes(pdf, flush: true);
    return file.path;
  }

  static Future<Uint8List> _slice(ui.Image image, int top, int height) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(image, Rect.fromLTWH(0, top.toDouble(), image.width.toDouble(), height.toDouble()), Rect.fromLTWH(0, 0, image.width.toDouble(), height.toDouble()), Paint());
    final slice = await recorder.endRecording().toImage(image.width, height);
    final data = await slice.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}
