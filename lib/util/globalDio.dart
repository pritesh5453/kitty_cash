import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:kitty_cash/Auth/Login/login_screen.dart';

class ApiService {
  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: "https://kittycash.co.in/api",
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
      validateStatus: (status) {
        return status != null && status < 500;
      },
    ),
  );

  static final FlutterSecureStorage storage = const FlutterSecureStorage();

  static void init(GlobalKey<NavigatorState> navigatorKey) {
    dio.interceptors.add(
      InterceptorsWrapper(
        /// Attach token automatically
        onRequest: (options, handler) async {
          final token = await storage.read(key: "auth_token");

          if (token != null && token.isNotEmpty) {
            options.headers["Authorization"] = "Bearer $token";
          }

          return handler.next(options);
        },

        /// Handle response errors
        onResponse: (response, handler) async {
          if (response.statusCode == 401) {
            await storage.delete(key: "auth_token");

            navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }

          return handler.next(response);
        },

        /// Handle Dio errors
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401) {
            await storage.delete(key: "auth_token");

            navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }

          return handler.next(e);
        },
      ),
    );
  }
}
