// Receives pushes while no tab of the app is in front. The Firebase SDK shows
// the notification itself and opens its link when it is tapped.
//
// The values are the web app's public Firebase settings (lib/firebase_options.dart);
// the version is the one firebase_core_web uses. test/web_push_setup_test.dart
// fails when either drifts.
importScripts('https://www.gstatic.com/firebasejs/13.3.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/13.3.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyDPwQobVcGy2xn6dBOKEnQM_Z8Tv07T52I',
  appId: '1:139665999955:web:f48f5a3d02ea8e9b705ea6',
  messagingSenderId: '139665999955',
  projectId: 'mess-management-2600a',
  authDomain: 'mess-management-2600a.firebaseapp.com',
  storageBucket: 'mess-management-2600a.firebasestorage.app',
});

firebase.messaging();
