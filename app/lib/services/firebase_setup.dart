import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../data/api.dart';

/// Firebase is the last setup step. Until google-services.json is added and
/// FIREBASE_ENABLED=true, every call here does nothing.
class FirebaseSetup {
  static bool _on = false;

  static Future<void> init() async {
    if (!AppConfig.firebaseEnabled) return;
    try {
      await Firebase.initializeApp();
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (e, s) {
        FirebaseCrashlytics.instance.recordError(e, s, fatal: true);
        return true;
      };
      _on = true;
    } catch (e) {
      debugPrint('Firebase not set up yet: $e');
    }
  }

  static Future<void> afterLogin(Api api, String userId) async {
    if (!_on) return;
    unawaited(FirebaseCrashlytics.instance.setUserIdentifier(userId));
    unawaited(FirebaseAnalytics.instance.setUserId(id: userId));
    try {
      final m = FirebaseMessaging.instance;
      await m.requestPermission();
      m.onRegistered.listen((token) => api.registerPushToken(token).ignore());
      await m.register();
    } catch (_) {}
  }

  static void event(String name, [Map<String, Object>? params]) {
    if (!_on) return;
    unawaited(FirebaseAnalytics.instance.logEvent(name: name, parameters: params));
  }
}
