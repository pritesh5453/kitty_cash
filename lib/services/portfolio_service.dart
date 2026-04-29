import 'package:dio/dio.dart';
import 'package:kitty_cash/portfolio/wallet_model.dart';
import 'package:kitty_cash/util/globalDio.dart';

class PortfolioService {
  static const String baseUrl = "https://kittycash.co.in/api";
  final Dio dio = ApiService.dio;

  Future<PortfolioModel> fetchPortfolio() async {
    try {
      final response = await dio.get("$baseUrl/trading/holdings");

      print("📡 STATUS = ${response.statusCode}");
      print("📦 BODY = ${response.data}");

      if (response.statusCode == 200) {
        final body = response.data;

        if (body["success"] == true) {
          final holdings = body["data"]["holdings"] ?? [];

          return PortfolioModel.fromJson({
            "total_balance": 0.0,
            "coin_holdings_value": 0.0,
            "total_invested": 0.0,
            "total_profit_loss": 0.0,
            "total_profit_loss_percentage": 0.0,
            "coins": holdings.map((h) {
              return {
                "id": h["coin"]["id"],
                "name": h["coin"]["name"],
                "symbol": h["coin"]["symbol"],
                "image": h["coin"]["image"],
                "price": (h["current_price"] as num).toDouble(),
                "service_charge": 0,
                "gst_charges": 0,
                "balance": (h["balance"] as num).toDouble(),
                "invested_value": (h["invested_value"] as num).toDouble(),
                "pnl": (h["pnl"] as num).toDouble(),
                "pnl_percentage": (h["pnl_percentage"] as num).toDouble(),
              };
            }).toList(),
          });
        } else {
          throw Exception(body["message"] ?? "Failed to load holdings");
        }
      } else {
        throw Exception("Server error ${response.statusCode}");
      }
    } on DioException catch (e) {
      throw Exception("Network error: ${e.message}");
    }
  }
}
