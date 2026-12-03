import 'package:flutter/foundation.dart';
import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_share_result.dart';
import 'package:printing/printing.dart';

/// Opens the system share sheet with the PDF file.
Future<SummaryShareResult> shareSummaryPdf(Uint8List pdf, {required String filename}) async {
  await Printing.sharePdf(bytes: pdf, filename: filename);
  return SummaryShareResult.shared;
}
