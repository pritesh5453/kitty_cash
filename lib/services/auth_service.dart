import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kitty_cash/util/globalDio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthService {
  static const String baseUrl = "https://kittycash.co.in/api";
  final Dio dio = ApiService.dio;

  // Helper method to get token from storage

  Future<String?> getFirebaseToken() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    String? token = await messaging.getToken();
    print("Firebase Token: $token");
    return token;
  }

  // ================= LOGIN =================
  // Future<Map<String, dynamic>> login({
  //   required String email,
  //   required String password,
  // }) async {
  //   print("===== LOGIN API CALLED =====");
  //   print("Email: $email");
  //   print("Password: $password");

  //   try {
  //     final response = await dio.post(
  //       "$baseUrl/login",
  //       options: Options(
  //         headers: {
  //           "Accept": "application/json",
  //           // "Authorization":
  //           // //    "Bearer rF09gA38E8OrXy85lPN91DAyZuyBzp6JGcinptUd8e947ee5",
  //         },
  //       ),
  //       data: {"email": email, "password": password},
  //     );

  //     print("Status Code: ${response.statusCode}");
  //     print("Response Body: ${response.data}");

  //     // Response.data is already parsed by Dio, no need to decode
  //     final data = response.data;

  //     // If login successful, save the token
  //     if (response.statusCode == 200 && data['token'] != null) {
  //       final prefs = await SharedPreferences.getInstance();
  //       await prefs.setString('auth_token', data['token']);

  //       // Also save to FlutterSecureStorage for globalDio interceptor
  //       await ApiService.storage.write(key: 'auth_token', value: data['token']);
  //     }

  //     return data;
  //   } on DioException catch (e) {
  //     // 401 errors are handled automatically by the global interceptor
  //     return {"status": false, "message": "Network error: ${e.message}"};
  //   }
  // }
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    String? firebaseToken = await FirebaseMessaging.instance.getToken();

    print("===== LOGIN API CALLED =====");
    print("Email: $email");
    print("Password: $password");
    print("Firebase Token: $firebaseToken");

    try {
      final response = await dio.post(
        "$baseUrl/login",
        options: Options(headers: {"Accept": "application/json"}),
        data: {
          "email": email,
          "password": password,
          "firebase_token": firebaseToken, // 👈 add this
        },
      );

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.data}");

      final data = response.data;

      if (response.statusCode == 200 && data['token'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['token']);

        await ApiService.storage.write(key: 'auth_token', value: data['token']);
      }

      return data;
    } on DioException catch (e) {
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // ================= VERIFY OTP =================
  Future<Map<String, dynamic>> verifyOtp({
    required String sessionId,
    required String otp,
    required String email,
  }) async {
    try {
      final response = await dio.post(
        "$baseUrl/verify-otp",
        data: {"session_id": sessionId, "otp": otp},
      );

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      if (response.statusCode == 200) {
        return {
          "status": true,
          "message": data["message"] ?? "OTP verified",
          "data": data,
        };
      } else {
        return {"status": false, "message": data["message"] ?? "Invalid OTP"};
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  Future<Map<String, dynamic>> resendOtp({
    required String email,
    required String mobile,
    String? sessionId,
  }) async {
    print("===== RESEND OTP API CALLED =====");
    print("Email: $email");
    print("Mobile: $mobile");
    print("Session ID: $sessionId");

    try {
      // Try resend-otp endpoint with session_id
      print("Trying resend-otp endpoint with session_id...");
      var response = await dio.post(
        "$baseUrl/resend-otp",
        data: {
          "email": email,
          "mobile": mobile,
          if (sessionId != null) "session_id": sessionId,
        },
      );

      print("Resend-otp Status Code: ${response.statusCode}");
      print("Resend-otp Response Body: ${response.data}");

      // If resend-otp fails (404 or other), try register endpoint
      if (response.statusCode != 200) {
        print(
          "Resend-otp failed (${response.statusCode}), trying register endpoint...",
        );
        response = await dio.post(
          "$baseUrl/register",
          data: {
            "email": email,
            "mobile": mobile,
            if (sessionId != null) "session_id": sessionId,
          },
        );
        print("Register endpoint - Status Code: ${response.statusCode}");
        print("Register endpoint - Response Body: ${response.data}");
      }

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      if (response.statusCode == 200) {
        // Check if response has session_id in different formats
        var newSessionId =
            data['session_id'] ??
            data['SessionId'] ??
            data['data']?['session_id'] ??
            data['data']?['SessionId'] ??
            sessionId ??
            "";
        print("Session ID found: $newSessionId");

        // Return properly formatted response with session_id
        return {
          "status": true,
          "data": {"session_id": newSessionId, ...data},
          "message": data["message"] ?? "OTP sent",
        };
      } else {
        return {
          "status": false,
          "message":
              data["message"] ??
              data["errors"]?.toString() ??
              "Failed to send OTP",
        };
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Error resending OTP: $e");
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // ================= REGISTER =================
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String mobile,
    required String password,
    required String confirmPassword,
    required String dob,
    required String referral,
  }) async {
    try {
      final response = await dio.post(
        "$baseUrl/register",
        data: {
          "name": name,
          "email": email,
          "phone": mobile,
          "password": password,
          "password_confirmation": confirmPassword,
          if (referral.isNotEmpty) "referral_code": referral,
        },
      );

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          "status": true,
          "message": data["message"] ?? "Registration successful",
          "data": data,
        };
      } else {
        return {
          "status": false,
          "message": data["message"] ?? "Registration failed",
        };
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // ================= GET ACTIVE BANK DETAILS =================
  Future<Map<String, dynamic>> getActiveBankDetails() async {
    print("===== GET ACTIVE BANK DETAILS API CALLED =====");

    try {
      final response = await dio.get("$baseUrl/bank-details/active");

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.data}");

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      // Debug: Print the full response structure
      print("Data keys: ${data.keys.toList()}");
      print("Data['success']: ${data['success']}");
      print("Data['data']: ${data['data']}");
      print("Data['message']: ${data['message']}");

      if (response.statusCode == 200) {
        if (data['success'] == true) {
          // Check what data['data'] contains
          var bankData = data['data'];
          print("Bank data type: ${bankData.runtimeType}");
          if (bankData is Map) {
            print("=== ALL BANK DATA FIELDS ===");
            print("Bank data keys: ${bankData.keys.toList()}");
            print("QR Image field (qr_image): ${bankData['qr_code_image']}");
            // Print all fields to find QR image
            bankData.forEach((key, value) {
              String valueStr = value?.toString() ?? 'null';
              if (valueStr.length > 100) {
                valueStr = valueStr.substring(0, 100) + '...';
              }
              print("  $key : $valueStr");
            });
          }

          return {
            "status": true,
            "message": "Bank details fetched successfully",
            "data": data['data'],
          };
        } else {
          // Fixed: Return status false when success is false
          return {
            "status": false,
            "message": data['message'] ?? "Failed to fetch bank details",
            "data": data,
          };
        }
      } else if (response.statusCode == 401) {
        return {
          "status": false,
          "message": "Authentication failed. Please login again.",
        };
      } else {
        return {
          "status": false,
          "message": data['message'] ?? "Failed to fetch bank details",
        };
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Error fetching bank details: $e");
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // ================= DEPOSIT METHODS =================

  // Get deposit history with pagination
  Future<Map<String, dynamic>> getDepositHistory({
    int page = 1,
    String? status,
    String? startDate,
    String? endDate,
    String sort = 'desc',
    int perPage = 20,
  }) async {
    print("===== GET DEPOSIT HISTORY API CALLED =====");
    print("Page: $page");

    try {
      // Build query parameters
      Map<String, dynamic> queryParams = {
        'page': page,
        'sort': sort,
        'per_page': perPage,
      };

      if (status != null) queryParams['status'] = status;
      if (startDate != null) queryParams['start_date'] = startDate;
      if (endDate != null) queryParams['end_date'] = endDate;

      final response = await dio.get(
        "$baseUrl/payments/deposits",
        queryParameters: queryParams,
      );

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.data}");

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      // Debug: Print the structure of response
      print("Data keys: ${data.keys.toList()}");
      print("Success value: ${data['success']}");
      print("Data content: ${data['data']}");

      // Handle different response formats
      bool isSuccess = data['success'] == true || data['status'] == true;

      if (response.statusCode == 200 && isSuccess) {
        // Return the full data for proper parsing in UI
        return {
          "status": true,
          "message": data['message'] ?? "Deposit history fetched successfully",
          "data": data['data'] ?? data,
        };
      } else {
        return {
          "status": false,
          "message":
              data['message'] ??
              data['error'] ??
              "Failed to fetch deposit history",
        };
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Error fetching deposit history: $e");
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // Submit deposit request
  Future<Map<String, dynamic>> submitDeposit({
    required String amount,
    required String utrNumber,
    required File paymentScreenshot,
  }) async {
    print("===== SUBMIT DEPOSIT API CALLED =====");
    print("Amount: $amount");
    print("UTR: $utrNumber");

    try {
      final formData = FormData.fromMap({
        'amount': amount,
        'utr_number': utrNumber,
        'payment_screenshot': await MultipartFile.fromFile(
          paymentScreenshot.path,
          filename: paymentScreenshot.path.split('/').last,
        ),
      });

      final response = await dio.post(
        "$baseUrl/payments/deposits",
        data: formData,
      );

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.data}");

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          "status": true,
          "message":
              data['message'] ?? "Deposit request submitted successfully",
          "data": data['data'] ?? data,
        };
      } else {
        return {
          "status": false,
          "message": data['message'] ?? "Failed to submit deposit request",
        };
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Error submitting deposit: $e");
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // View single deposit details
  Future<Map<String, dynamic>> getDepositDetails(int depositId) async {
    print("===== GET DEPOSIT DETAILS API CALLED =====");
    print("Deposit ID: $depositId");

    try {
      final response = await dio.get("$baseUrl/payments/deposits/$depositId");

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.data}");

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          "status": true,
          "message": data['message'] ?? "Deposit details fetched successfully",
          "data": data['data'],
        };
      } else {
        return {
          "status": false,
          "message": data['message'] ?? "Failed to fetch deposit details",
        };
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Error fetching deposit details: $e");
      return {"status": false, "message": "Network error: ${e.message}"};
    }
  }

  // Add this method to save token after login
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    // Also save to FlutterSecureStorage for globalDio interceptor
    await ApiService.storage.write(key: 'auth_token', value: token);
  }

  // Add this method to clear token on logout
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    // Also clear from FlutterSecureStorage
    await ApiService.storage.delete(key: 'auth_token');
  }
}
