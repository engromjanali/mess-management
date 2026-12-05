import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/core/helpers/api_date.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';

void main() {
  test('A calendar date keeps its day as a local date, in both forms the server has sent', () {
    for (final value in ['2026-12-05T00:00:00Z', '2026-12-05']) {
      expect(parseApiDay(value), DateTime(2026, 12, 5), reason: value);
      expect(tryParseApiDay(value)!.isUtc, isFalse, reason: value);
    }
    for (final value in [null, '', 'soon', 5]) {
      expect(tryParseApiDay(value), isNull, reason: '$value');
    }
  });

  test('In the open app silent pushes are quiet, others pop up and vibrate without sound', () {
    final quiet = NotificationHelper.androidDetails({'silent': 'true'});
    expect((quiet.channelId, quiet.playSound, quiet.enableVibration, quiet.importance), (NotificationHelper.quietChannel, false, false, Importance.low));
    final normal = NotificationHelper.androidDetails({});
    expect((normal.channelId, normal.playSound, normal.enableVibration, normal.importance, normal.silent), (NotificationHelper.openChannel, false, true, Importance.high, false));
  });
}
