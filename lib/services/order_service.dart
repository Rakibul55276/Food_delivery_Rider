import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth_service.dart';

class OrderService {
  static Future<Map<String, String>> _headers({
    bool jsonContent = false,
  }) async {
    final token = await AuthService.token();

    return {
      'Accept': 'application/json',
      if (jsonContent) 'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<List<dynamic>> getOrders() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/orders'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['orders'] ?? data['data'] ?? [];
    }

    return [];
  }

  static Future<Map<String, dynamic>?> getOrderDetails(int orderId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/orders/$orderId'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data['order'] != null) {
        return Map<String, dynamic>.from(data['order']);
      }

      if (data['data'] != null) {
        return Map<String, dynamic>.from(data['data']);
      }

      return Map<String, dynamic>.from(data);
    }

    return null;
  }

  static Future<bool> acceptOrder(int orderId) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/orders/$orderId/accept'),
      headers: await _headers(),
    );

    return response.statusCode == 200;
  }

  static Future<bool> declineOrder(int orderId) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/orders/$orderId/decline'),
      headers: await _headers(),
    );

    return response.statusCode == 200;
  }

  static Future<bool> updateOrderStatus({
    required int orderId,
    required String status,
  }) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/orders/$orderId/status'),
      headers: await _headers(jsonContent: true),
      body: jsonEncode({
        'status': status,
        'order_status': status,
        'rider_status': status,
      }),
    );

    return response.statusCode == 200;
  }

  static Future<bool> updateStatus(int orderId, String status) async {
    return updateOrderStatus(
      orderId: orderId,
      status: status,
    );
  }

  static Future<bool> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/location'),
      headers: await _headers(jsonContent: true),
      body: jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
      }),
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }
}