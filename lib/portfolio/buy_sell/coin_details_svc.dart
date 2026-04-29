import 'package:dio/dio.dart';
import 'package:kitty_cash/Api_services/api_service.dart';
import 'package:kitty_cash/portfolio/buy_sell/coin_details_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CoinDetailService {
  static const String baseUrl = "https://kittycash.co.in/api";

  Future<CoinDetailModel> fetchCoinDetail(int coinId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");

    if (token == null) {
      throw Exception("Auth token not found");
    }

    try {
      final response = await ApiService.dio.get(
        "$baseUrl/trading/coins/$coinId",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200 && response.data["success"] == true) {
        return CoinDetailModel.fromJson(response.data["data"]);
      } else {
        throw Exception(response.data["message"] ?? "Failed to fetch coin");
      }
    } catch (e) {
      print("CoinDetailService error: $e");
      rethrow;
    }
  }
}
