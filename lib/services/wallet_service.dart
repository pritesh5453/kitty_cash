import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:kitty_cash/portfolio/wallet_model.dart';
import 'package:kitty_cash/util/globalDio.dart';

class WalletDashboardService {
  static const String baseUrl = "https://kittycash.co.in/api";
  final Dio dio = ApiService.dio;

  Future<DashboardWalletResponse> fetchDashboardWallet() async {
    try {
      final response = await dio.get("$baseUrl/wallet/details");

      print("📡 STATUS = ${response.statusCode}");
      print("📦 BODY = ${response.data}");

      if (response.statusCode == 200) {
        return DashboardWalletResponse.fromJson(json.decode(response.data));
      } else {
        throw Exception("Server error ${response.statusCode}");
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      throw Exception("Network error: ${e.message}");
    }
  }
}
