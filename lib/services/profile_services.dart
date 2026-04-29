import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:kitty_cash/util/globalDio.dart';

class KYCService {
  static const String baseUrl = "https://kittycash.co.in/api";
  final Dio dio = ApiService.dio;

  Future<Map<String, dynamic>> updateProfile({
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await dio.post(
        "$baseUrl/kyc/update-profile",
        data: body,
      );

      print("KYC STATUS => ${response.statusCode}");
      print("KYC BODY => ${response.data}");

      // Response.data is already parsed by Dio, no need to decode
      final data = response.data;
      return {
        "status":
            response.statusCode != null &&
            response.statusCode! >= 200 &&
            response.statusCode! < 300,
        "message": data["message"] ?? "",
        "data": data,
      };
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      return {
        "status": false,
        "message": "Network error: ${e.message}",
        "data": {},
      };
    }
  }

  Future<Map<String, dynamic>> submitPersonalDetails({
    required String name,
    required String phone,
    required String dob,
    required String gender,
    required String address,
    required String city,
    required String pincode,
    required String state,
  }) async {
    final body = {
      "name": name,
      "phone": phone,
      "date_of_birth": dob, // ✅ FIX
      "gender": gender,
      "address": address,
      "city": city,
      "postal_code": pincode, // ✅ FIX
      "state": state,
    };

    return await updateProfile(body: body);
  }
}
