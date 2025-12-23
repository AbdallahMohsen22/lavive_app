import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:short_navigation/short_navigation.dart';
import 'package:vegesea/layout/chat/chat_screen.dart';
import 'package:vegesea/shared/shared/constants.dart';

class FirebaseNotifications {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  Future<void> initNotifications() async {
    // Request permissions
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get and store device token
    String? deviceToken = await _firebaseMessaging.getToken();
    if (deviceToken != null) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      prefs.setString("device_token", deviceToken);
      log("Device Token: $deviceToken");
    }

    // Initialize local notifications
    _initializeLocalNotifications();

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      log('Received a foreground message: ${message.data}');

      if (message.notification != null) {
        _showNotification(message);
      }
    });

    _handleBackgroundNotification();
  }

  void _initializeLocalNotifications() {
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings initializationSettings =
    InitializationSettings(android: initializationSettingsAndroid);

    _flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  Future<void> _showNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'message_channel_id',
      'Message Notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      //sound: RawResourceAndroidNotificationSound('notification_sound'), // Custom sound
    );

    const NotificationDetails notificationDetails =
    NotificationDetails(android: androidDetails);

    await _flutterLocalNotificationsPlugin.show(
      0, // Notification ID
      message.notification?.title ?? "New Message",
      message.notification?.body ?? "You have received a message",
      notificationDetails,
    );
  }

  void _handleMessage(RemoteMessage? message) async {
    if (message == null) return;

    int? categoryID = int.tryParse(message.data['category_id'] ?? '');
    int? productID = int.tryParse(message.data['product_id'] ?? '');
    int? orderID = int.tryParse(message.data['order_id'] ?? '');

    log("categoryID: $categoryID, productID: $productID, orderID: $orderID");

    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (categoryID != null) prefs.setInt("category_id", categoryID);
    if (productID != null) prefs.setInt("product_id", productID);
    if (orderID != null) prefs.setInt("order_id", orderID);

    if (message.notification?.title == "لديك رسالة جديدة") {
      Go.to(ChatScreen());
      return;
    }

    if (orderID != null) {
      Go.toName("order_details_page", arguments: orderID);
      return;
    }

    if (productID != null) {
      Go.toName("product_details_page", arguments: productID);
      return;
    }

    if (categoryID != null) {
      Go.toName("sub_categories_page", arguments: categoryID);
      return;
    }

    Go.toName("root_view");
  }

  Future<void> _handleBackgroundNotification() async {
    FirebaseMessaging.instance.getInitialMessage().then(_handleMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }
}
