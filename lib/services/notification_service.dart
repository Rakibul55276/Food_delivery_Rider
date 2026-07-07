import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth_service.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  static Function(RemoteMessage message)? onNewOrderReceived;

  static Future<void> init() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final token = await _messaging.getToken();
    print('FCM TOKEN => $token');

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
    );

    const androidChannel = AndroidNotificationChannel(
      'rider_orders_channel',
      'Rider Orders',
      description: 'New order notifications for riders',
      importance: Importance.high,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      showLocalNotification(message);

      if (onNewOrderReceived != null) {
        onNewOrderReceived!(message);
      }
    });

    await saveFcmToken();
  }

  static Future<void> saveFcmToken() async {
    final fcmToken = await _messaging.getToken();
    final authToken = await AuthService.token();

    if (fcmToken == null || authToken == null) return;

    await http.post(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/fcm-token'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      },
      body: jsonEncode({
        'fcm_token': fcmToken,
      }),
    );
  }

  static Future<void> showLocalNotification(RemoteMessage message) async {
    const androidDetails = AndroidNotificationDetails(
      'rider_orders_channel',
      'Rider Orders',
      channelDescription: 'New order notifications for riders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: message.notification?.title ?? 'New Order',
      body: message.notification?.body ?? 'A new order is available',
      notificationDetails: notificationDetails,
    );
  }
}