import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_share_result.dart';
import 'package:web/web.dart' as web;

/// Opens the browser's share sheet with the PDF file itself, not a link to it.
Future<SummaryShareResult> shareSummaryPdf(Uint8List pdf, {required String filename}) async {
  final navigator = web.window.navigator;
  // Missing on some browsers and on pages served over plain HTTP.
  if (!(navigator as JSObject).has('canShare')) return SummaryShareResult.unsupported;
  final file = web.File([pdf.toJS].toJS, filename, web.FilePropertyBag(type: 'application/pdf'));
  // Only the file: a title or URL would make some targets send that instead.
  final data = web.ShareData(files: [file].toJS);
  if (!navigator.canShare(data)) return SummaryShareResult.unsupported;
  try {
    await navigator.share(data).toDart;
    return SummaryShareResult.shared;
  } catch (error) {
    final reason = error.toString();
    if (reason.contains('AbortError')) return SummaryShareResult.cancelled;
    if (reason.contains('NotAllowedError')) return SummaryShareResult.needsTap;
    rethrow;
  }
}
