import 'dart:convert';
import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:short_navigation/short_navigation.dart';
import 'package:vegesea/layout/chat/chat_screen.dart';
import 'package:vegesea/layout/orders/orders_screen.dart';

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
      final Map<String, dynamic> notificationJson = {
        'data': message.data,
        'notification': message.notification != null
            ? {
                'title': message.notification!.title,
                'body': message.notification!.body,
              }
            : null,
      };
      log("🔔 Foreground Notification Received (JSON): ${jsonEncode(notificationJson)}");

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

        if (response.payload != null) {
          try {
            if (response.payload == 'chat') {
              Go.to(const OrdersScreen());
              return;
            }

            if (response.payload!.startsWith('order_')) {
              int? orderId = int.tryParse(response.payload!.substring(6));
              if (orderId != null) {
                log("Local Notification: Navigating to order $orderId");
                Go.toName("order_details_page", arguments: orderId);
                return;
              }
            }
          } catch (e) {
            log("Error handling notification response: $e");
          }
        }

        // Default navigation
        Go.to(const OrdersScreen());
      },
    );
  }

  Future<void> _showNotification(RemoteMessage message) async {
    log("Showing notification for message: ${message.data}");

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

    // Determine payload based on message data
    String payload = 'chat';
    if (message.data.containsKey('order_id')) {
      payload = 'order_${message.data['order_id']}';
    } else if (message.data['type'] == 'chat') {
      payload = 'chat';
    }

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecond, // Unique ID
      message.notification?.title ?? "New Message",
      message.notification?.body ?? "You have received a message",
      notificationDetails,
      payload: payload,
    );
  }

  void _handleMessage(RemoteMessage? message) async {
    if (message == null) return;

    // Convert message info to JSON for debugging
    final Map<String, dynamic> notificationJson = {
      'data': message.data,
      'notification': message.notification != null
          ? {
              'title': message.notification!.title,
              'body': message.notification!.body,
            }
          : null,
    };
    log("🚀 Notification Clicked/Opened (JSON): ${jsonEncode(notificationJson)}");

    log("Notification Data: ${message.data}");
    log("Notification Title: ${message.notification?.title}");
    log("Notification Body: ${message.notification?.body}");

    // Better chat check: either by title or a 'type' field in data
    bool isChat = message.notification?.title == "لديك رسالة جديدة" ||
        message.notification?.title == "New Message" ||
        message.data['type'] == 'chat';

    if (isChat) {
      log("Opening Chat Screen from notification");
      Go.to(const ChatScreen());
      return;
    }

    int? categoryID =
        int.tryParse(message.data['category_id']?.toString() ?? '');
    int? productID = int.tryParse(message.data['product_id']?.toString() ?? '');
    int? orderID = int.tryParse(message.data['order_id']?.toString() ?? '');

    // Attempt to extract Order ID from body if not found in data
    if (orderID == null && message.notification?.body != null) {
      log("Order ID not found in data, attempting to extract from body: ${message.notification!.body}");
      // Matches # followed by numbers, potentially with underscores/dots (e.g. #26_1_91)
      final RegExp orderRegExp = RegExp(r'#(\d+)(?:_[\d.]+)?');
      final match = orderRegExp.firstMatch(message.notification!.body!);
      if (match != null) {
        orderID = int.tryParse(match.group(1)!);
        log("Extracted orderID from body: $orderID");
      }
    }

    log("IDs extracted - categoryID: $categoryID, productID: $productID, orderID: $orderID");

    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (categoryID != null) prefs.setInt("category_id", categoryID);
    if (productID != null) prefs.setInt("product_id", productID);
    if (orderID != null) prefs.setInt("order_id", orderID);

    if (orderID != null) {
      log("Navigating to order details for ID: $orderID");
      Go.toName("order_details_page", arguments: orderID);
      return;
    }

    if (productID != null) {
      log("Navigating to product details for ID: $productID");
      Go.toName("product_details_page", arguments: productID);
      return;
    }

    if (categoryID != null) {
      log("Navigating to sub categories for ID: $categoryID");
      Go.toName("sub_categories_page", arguments: categoryID);
      return;
    }

    log("No specific ID found, navigating to root_view");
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
