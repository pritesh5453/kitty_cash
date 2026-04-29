import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kitty_cash/Onboarding%20Screens/splashScreen.dart';

import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:kitty_cash/util/Firebase_optional.dart';
import 'package:kitty_cash/util/globalDio.dart';
import 'package:kitty_cash/services/update_service.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotifications {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Android settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Initialization settings
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification tapped: ${response.payload}');
      },
    );
  }

  static Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    // Android notification details
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'default_channel',
          'Default Channel',
          channelDescription: 'Default notification channel',
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
        );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000, // Unique ID
      title,
      body,
      platformDetails,
      payload: payload,
    );
  }
}

/// Background Notification Handler
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Background message handler
  await LocalNotifications.showNotification(
    title: message.notification?.title ?? 'Notification',
    body: message.notification?.body ?? '',
    payload: message.data.toString(),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// Init Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  /// Initialize Local Notifications
  await LocalNotifications.initialize();

  /// Register Background Handler
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

  /// Request Notification Permission
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  /// Foreground Messages
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('📩 Foreground message: ${message.notification?.title}');

    // Foreground madhe notification show kar
    LocalNotifications.showNotification(
      title: message.notification?.title ?? 'New Notification',
      body: message.notification?.body ?? '',
      payload: message.data.toString(),
    );
  });

  /// Background pasun open kelyavar
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    debugPrint('📲 Notification tapped: ${message.data}');
    // Tumhi navigation logic here add karu shakta
  });

  /// Terminated state pasun open kelyavar
  RemoteMessage? initialMessage = await FirebaseMessaging.instance
      .getInitialMessage();
  if (initialMessage != null) {
    debugPrint('🚀 App opened from terminated: ${initialMessage.data}');
    // Tumhi navigation logic here add karu shakta
  }

  /// FCM Token
  String? token = await FirebaseMessaging.instance.getToken();
  debugPrint("🔥 FCM TOKEN => $token");

  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
    debugPrint("♻️ NEW FCM TOKEN => $newToken");
  });

  /// App Preference
  // await AppPreference().initialAppPreference();

  /// Status Bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  /// Initialize Global Dio with Navigator Key
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  ApiService.init(navigatorKey);

  runApp(ProviderScope(child: MyApp(navigatorKey: navigatorKey)));

  // Check for updates after app is running
  // This will show update dialog if new version is available
  // Note: We use a delayed call to ensure the app is fully loaded
  Future.delayed(Duration(seconds: 2), () {
    if (navigatorKey.currentContext != null) {
      UpdateService().checkAndUpdate(navigatorKey.currentContext!);
    }
  });
}

class MyApp extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;

  const MyApp({super.key, required this.navigatorKey});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KittyCash',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      navigatorKey: navigatorKey,
      home: SplashScreen(),
    );
  }
}
