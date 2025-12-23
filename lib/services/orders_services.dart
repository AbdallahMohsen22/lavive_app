import 'dart:developer';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:vegesea/models/all_orders_model.dart';
import 'package:vegesea/models/one_order_model.dart';
import 'package:vegesea/shared/shared/Network/end_points.dart';

Future<AllOrdersModel> fetchAllOrders() async {
  String? token;
  await SharedPreferences.getInstance().then((value) {
    token = value.getString("token");
  });
  final url = Uri.parse("$BASE_URL/order");
  final response = await http.get(url, headers: {
    "Accept": "application/json",
    'Authorization': 'Bearer $token'
  });

  log("Response status code: ${response.statusCode}");
  log("Response body: ${response.body}");

  if (response.statusCode == 200) {
    try {
      final jsonResponse = jsonDecode(response.body);
      log("All orders ==>>$jsonResponse");
      return AllOrdersModel.fromJson(jsonResponse);
    } catch (e, stackTrace) {
      log("Error parsing AllOrdersModel: $e");
      log("Stack trace: $stackTrace");
      throw Exception("Failed to parse orders: $e");
    }
  } else {
    log("Failed to load orders. Status: ${response.statusCode}, Body: ${response.body}");
    throw Exception("Failed to load orders");
  }
}

Future<OneOrderModel> fetchOrder(int orderID) async {
  String? token;
  await SharedPreferences.getInstance().then((value) {
    token = value.getString("token");
  });
  final url = Uri.parse("$BASE_URL/order/$orderID");
  final response = await http.get(url, headers: {
    "Accept": "application/json",
    'Authorization': 'Bearer $token'
  });
  if (response.statusCode == 200) {
    final jsonResponse = jsonDecode(response.body);
    log("One order ==>>$jsonResponse");
    return OneOrderModel.fromJson(jsonResponse);
  } else {
    throw Exception("Failed to load order");
  }
}
