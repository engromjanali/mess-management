import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_file_share.dart';
import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_page_encoder.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_report.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// One A4 page of the report: the part of it that starts at [top].
typedef SummaryPageSlice = ({double top, double height});

typedef _PdfPageImage = ({Uint8List bytes, double topInset});

/// Turns the on-screen report into a PDF, then saves or shares it.
///
/// The report is rasterized from the widget tree instead of laid out with the
/// `pdf` package: that package can't shape Bengali, while Flutter's own text
/// rendering handles English, Bengali and Arabic (RTL) alike.
class SummaryPdfExporter {
  const SummaryPdfExporter._();

  static const double _pixelRatio = 2;

  /// Blank space kept above and below a page break, in the report's logical pixels.
  static const double _pageMargin = SummaryReport.margin;

  static const Duration _stepTimeout = Duration(seconds: 30);
  static const Duration _assembleTimeout = Duration(seconds: 60);

  /// Captures [boundary] (the full report, even where it scrolls off screen) as A4 pages.
  ///
  /// Pages are captured one at a time, so a long report never has to fit in a
  /// single image. [onProgress] is awaited before each page, which lets the
  /// caller repaint in between. Throws a [TimeoutException] when a step hangs.
  static Future<Uint8List> build(RenderRepaintBoundary boundary, {Future<void> Function(int page, int total)? onProgress}) async {
    final size = boundary.size;
    final pageHeight = (size.width * PdfPageFormat.a4.height / PdfPageFormat.a4.width).floorToDouble();
    final slices = paginate(height: size.height, pageHeight: pageHeight, breaks: _rowBreaks(boundary), margin: _pageMargin);
    final pages = <_PdfPageImage>[];
    for (final (index, slice) in slices.indexed) {
      await onProgress?.call(index + 1, slices.length);
      final bytes = await _capture(boundary, Rect.fromLTWH(0, slice.top, size.width, slice.height));
      pages.add((bytes: bytes, topInset: index == 0 ? 0 : _pageMargin * PdfPageFormat.a4.width / size.width));
    }
    return compute(_assemble, pages).timeout(_assembleTimeout);
  }

  /// Splits a report of [height] into pages of at most [pageHeight], ending a
  /// page at the last of [breaks] that fits so no row is cut in two. Every page
  /// but the first leaves [margin] free at its top, and every broken page at its
  /// bottom. A block taller than a page is cut where the page ends.
  static List<SummaryPageSlice> paginate({required double height, required double pageHeight, required List<double> breaks, double margin = 0}) {
    final slices = <SummaryPageSlice>[];
    var top = 0.0;
    while (top < height) {
      final room = pageHeight - (top == 0 ? 0 : margin);
      if (height - top <= room) {
        slices.add((top: top, height: height - top));
        break;
      }
      final limit = top + room - margin;
      final fitting = breaks.where((position) => position > top && position <= limit);
      final end = fitting.isEmpty ? limit : fitting.reduce(math.max);
      slices.add((top: top, height: end - top));
      top = end;
    }
    return slices;
  }

  /// Offers the PDF file itself to the system share sheet.
  static Future<SummaryShareResult> share(Uint8List pdf, {required String filename}) => shareSummaryPdf(pdf, filename: filename);

  /// Saves [pdf] as a file. The web downloads it through the browser and desktop
  /// writes it to the Downloads folder (the returned path); phones have no folder
  /// the user can reach from the app, so they use the share sheet ("Save to files").
  static Future<String?> download(Uint8List pdf, {required String filename}) async {
    if (kIsWeb || Platform.isAndroid || Platform.isIOS) {
      // The browser saves the file; phones open the share sheet.
      await Printing.sharePdf(bytes: pdf, filename: filename);
      return null;
    }
    final directory = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    final file = File('${directory.path}${Platform.pathSeparator}$filename');
    await file.writeAsBytes(pdf, flush: true);
    return file.path;
  }

  /// The bottom edge of every report row, in the boundary's coordinates.
  static List<double> _rowBreaks(RenderRepaintBoundary boundary) {
    final breaks = <double>[];
    void visit(RenderObject object) {
      if (object is RenderMetaData && object.metaData == SummaryReport.pageBreakAfter) {
        breaks.add(MatrixUtils.transformPoint(object.getTransformTo(boundary), Offset(0, object.size.height)).dy);
      }
      object.visitChildren(visit);
    }

    visit(boundary);
    return breaks;
  }

  static Future<Uint8List> _capture(RenderRepaintBoundary boundary, Rect area) async {
    if (!boundary.attached) throw StateError('The report was closed.');
    // `RenderRepaintBoundary.toImage` only captures the whole boundary; its layer can capture one page.
    // ignore: invalid_use_of_protected_member
    final layer = boundary.layer! as OffsetLayer;
    final image = await layer.toImage(area, pixelRatio: _pixelRatio).timeout(_stepTimeout);
    try {
      return await encodeSummaryPage(image).timeout(_stepTimeout);
    } finally {
      image.dispose();
    }
  }

  static Future<Uint8List> _assemble(List<_PdfPageImage> pages) {
    final document = pw.Document();
    for (final page in pages) {
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Align(
            alignment: pw.Alignment.topCenter,
            child: pw.Padding(padding: pw.EdgeInsets.only(top: page.topInset), child: pw.Image(pw.MemoryImage(page.bytes), fit: pw.BoxFit.fitWidth, alignment: pw.Alignment.topCenter, width: PdfPageFormat.a4.width)),
          ),
        ),
      );
    }
    return document.save();
  }
}
