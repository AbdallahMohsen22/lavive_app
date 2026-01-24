import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:short_navigation/short_navigation.dart';
import 'package:vegesea/layout/chat/chat_screen.dart';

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

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        log("Local Notification Clicked: ${response.payload}");
        // We can pass a payload when showing the notification to handle it here
        if (response.payload != null) {
          // If you have specific logic based on payload, add it here
          Go.to(const ChatScreen());
        } else {
          Go.to(const ChatScreen());
        }
      },
    );
  }

  Future<void> _showNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'message_channel_id',
      'Message Notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails notificationDetails =
        NotificationDetails(android: androidDetails);

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecond, // Unique ID
      message.notification?.title ?? "New Message",
      message.notification?.body ?? "You have received a message",
      notificationDetails,
      payload: 'chat', // Add payload to identify it as a chat message
    );
  }

  void _handleMessage(RemoteMessage? message) async {
    if (message == null) return;

    log("Handling notification message: ${message.data}");

    // Better chat check: either by title or a 'type' field in data
    bool isChat = message.notification?.title == "لديك رسالة جديدة" ||
        message.notification?.title == "New Message" ||
        message.data['type'] == 'chat';

    if (isChat) {
      log("Opening Chat Screen from notification");
      Go.to(const ChatScreen());
      return;
    }

    int? categoryID = int.tryParse(message.data['category_id'] ?? '');
    int? productID = int.tryParse(message.data['product_id'] ?? '');
    int? orderID = int.tryParse(message.data['order_id'] ?? '');

    log("categoryID: $categoryID, productID: $productID, orderID: $orderID");

    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (categoryID != null) prefs.setInt("category_id", categoryID);
    if (productID != null) prefs.setInt("product_id", productID);
    if (orderID != null) prefs.setInt("order_id", orderID);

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
    // When the app is opened from a terminated state
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        log("App opened from terminated state via notification");
        _handleMessage(message);
      }
    });

    // When the app is in background but not terminated
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      log("App opened from background via notification");
      _handleMessage(message);
    });
  }
}
