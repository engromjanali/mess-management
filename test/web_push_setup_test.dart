import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final worker = File('web/firebase-messaging-sw.js').readAsStringSync();

  test('The service worker uses the web app Firebase settings', () {
    final options = File('lib/firebase_options.dart').readAsStringSync();
    final web = options.substring(options.indexOf('static const FirebaseOptions web'));
    final block = web.substring(0, web.indexOf(');'));
    for (final key in ['apiKey', 'appId', 'messagingSenderId', 'projectId', 'authDomain', 'storageBucket']) {
      final value = RegExp("$key: '([^']+)'").firstMatch(block)!.group(1)!;
      expect(worker, contains("$key: '$value'"), reason: key);
    }
  });

  test('The service worker loads the Firebase version the app uses', () {
    final config = File('.dart_tool/package_config.json').readAsStringSync();
    final root = RegExp(r'"name": "firebase_core_web",\s*"rootUri": "([^"]+)"').firstMatch(config)!.group(1)!;
    final source = File.fromUri(Directory('.dart_tool').absolute.uri.resolve('$root/lib/src/firebase_sdk_version.dart')).readAsStringSync();
    final version = RegExp(r"supportedFirebaseJsSdkVersion = '([^']+)'").firstMatch(source)!.group(1)!;
    expect(worker, contains('firebasejs/$version/firebase-app-compat.js'));
    expect(worker, contains('firebasejs/$version/firebase-messaging-compat.js'));
  });
}
