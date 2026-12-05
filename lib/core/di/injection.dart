import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/core/di/injection.config.dart';

final getIt = GetIt.instance;

@InjectableInit(preferRelativeImports: true)
Future<void> configureDependencies() async {
  if (!kIsWeb) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } else if (AppConstants.webPushKey.isNotEmpty) {
    // Only browser notifications need it, so the app still opens without it.
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform).timeout(const Duration(seconds: 8));
    } catch (_) {
      debugPrint('Browser notifications unavailable.');
    }
  }
  await getIt.init();
}
