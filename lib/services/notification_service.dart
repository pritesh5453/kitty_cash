import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kitty_cash/services/notification_model.dart';
import 'package:kitty_cash/util/globalDio.dart';

class NotificationService {
  static final FlutterSecureStorage storage = const FlutterSecureStorage();
  static const String baseUrl = "https://kittycash.co.in/api/notifications";
  static const Duration timeoutDuration = Duration(seconds: 15);

  /// GET Notifications with pagination
  static Future<List<NotificationModel>> getNotifications(int page) async {
    try {
      final token = await storage.read(key: "auth_token");

      print("TOKEN: $token");

      final response = await ApiService.dio.get("$baseUrl?limit=10&page=$page");
      print(response.data);
      if (response.statusCode == 200) {
        final data = response.data;

        if (data["status"] == true) {
          final List list = data["data"]["data"];

          return list.map((e) => NotificationModel.fromJson(e)).toList();
        } else {
          throw Exception(data["message"] ?? "Failed to load notifications");
        }
      } else {
        throw Exception(
          "Failed to load notifications (Status: ${response.statusCode})",
        );
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception("Request timed out. Please try again.");
      }

      throw Exception("Network error: Unable to connect to server");
    } catch (e) {
      rethrow;
    }
  }

  /// Mark Single Notification Read
  static Future<void> markAsRead(String id) async {
    final response = await ApiService.dio.post("$baseUrl/$id/read");

    if (response.statusCode != 200) {
      throw Exception("Failed to mark notification as read");
    }
  }

  /// Mark Single Notification Unread
  static Future<void> markAsUnread(String id) async {
    final response = await ApiService.dio.post("$baseUrl/$id/unread");

    if (response.statusCode != 200) {
      throw Exception("Failed to mark notification as unread");
    }
  }

  /// Delete Single Notification
  static Future<void> deleteNotification(String id) async {
    final response = await ApiService.dio.delete("$baseUrl/$id");

    if (response.statusCode != 200) {
      throw Exception("Failed to delete notification");
    }
  }

  /// Delete All Notifications
  static Future<void> deleteAllNotifications() async {
    final response = await ApiService.dio.delete("$baseUrl/delete-all");

    if (response.statusCode != 200) {
      throw Exception("Failed to delete all notifications");
    }
  }

  /// Mark All Notifications Read
  static Future<void> markAllRead() async {
    final response = await ApiService.dio.post("$baseUrl/mark-all-read");

    if (response.statusCode != 200) {
      throw Exception("Failed to mark all notifications read");
    }
  }
}
