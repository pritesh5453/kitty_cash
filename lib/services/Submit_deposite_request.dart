import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:kitty_cash/util/globalDio.dart';

class AuthService {
  static const String baseUrl = "https://kittycash.co.in/api";
  final Dio dio = ApiService.dio;

  Future<Map<String, dynamic>> submitDeposit({
    required String amount,
    required String utr_Number,
    required File payment_Screenshot,
  }) async {
    try {
      print("===== SUBMIT DEPOSIT API CALLED =====");
      print("Amount: $amount");
      print("UTR: $utr_Number");
      print("IMAGE PATH: ${payment_Screenshot.path}");

      final formData = FormData.fromMap({
        'amount': amount,
        'utr_number': utr_Number,
        'payment_screenshot': await MultipartFile.fromFile(
          payment_Screenshot.path,
          filename: payment_Screenshot.path.split('/').last,
        ),
      });

      final response = await dio.post(
        "$baseUrl/deposit",
        data: formData,
      );

      print("STATUS => ${response.statusCode}");
      print("BODY => ${response.data}");

      return jsonDecode(response.data);
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      return {
        "status": false,
        "message": "Network error: ${e.message}",
        "data": {},
      };
    }
  }
}
