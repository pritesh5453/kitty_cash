import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:kitty_cash/Main/Dashboard/dashboard_model.dart';
import 'package:kitty_cash/util/globalDio.dart';
import 'package:kitty_cash/util/api_constants.dart';

class DashboardService {
  final Dio dio = ApiService.dio;

  Future<DashboardModel> getOverview() async {
    try {
      print("===== DASHBOARD API CALLED =====");

      final response = await dio.get(ApiConstants.dashboardOverview);

      print("Dashboard API Status Code: ${response.statusCode}");
      print("Dashboard API Response Body: ${response.data}");

      final data = response.data;

      if (response.statusCode == 200 && data["success"] == true) {
        print("Dashboard data keys: ${data["data"].keys.toList()}");

        // Debug the coins data
        if (data["data"]["coins"] != null) {
          print("Coins count: ${(data["data"]["coins"] as List).length}");
          if ((data["data"]["coins"] as List).isNotEmpty) {
            print("First coin raw data: ${(data["data"]["coins"] as List)[0]}");
          }
        }

        // Enhance coins with percentage change data from price history
        final enhancedData = await _enhanceCoinsWithPercentageChange(
          data["data"],
        );

        return DashboardModel.fromJson(enhancedData);
      } else {
        print("Dashboard API error: ${data["message"] ?? "Unknown error"}");
        throw Exception(data["message"] ?? "Failed to load dashboard");
      }
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Dashboard Service Error: ${e.message}");
      print("Dio Error Response: ${e.response?.data}");
      throw Exception("Network error: ${e.message}");
    } catch (e) {
      print("Dashboard Service Error: $e");
      rethrow;
    }
  }

  /// Fetch percentage change data for coins from price history API
  Future<Map<String, dynamic>> _enhanceCoinsWithPercentageChange(
    Map<String, dynamic> dashboardData,
  ) async {
    try {
      if (dashboardData["coins"] == null || dashboardData["coins"] is! List) {
        return dashboardData;
      }

      final List<dynamic> coins = dashboardData["coins"];
      final List<dynamic> enhancedCoins = [];

      for (final coin in coins) {
        if (coin is! Map<String, dynamic> || coin["id"] == null) {
          enhancedCoins.add(coin);
          continue;
        }

        final int coinId = coin["id"];
        final Map<String, dynamic> enhancedCoin = Map<String, dynamic>.from(
          coin,
        );

        try {
          // Fetch price history for this coin
          final historyResponse = await dio.get(
            ApiConstants.getCoinPriceHistoryUrl(coinId, page: 1),
          );

          if (historyResponse.statusCode == 200 &&
              historyResponse.data["success"] == true) {
            final List<dynamic> histories =
                historyResponse.data["data"]["histories"] ?? [];

            if (histories.isNotEmpty) {
              final latestHistory = histories.first;

              // Get old price and new price from history
              final double oldPrice =
                  double.tryParse(
                    latestHistory["old_price"]?.toString() ?? "0",
                  ) ??
                  0.0;

              final double newPrice =
                  double.tryParse(
                    latestHistory["new_price"]?.toString() ?? "0",
                  ) ??
                  0.0;

              // Calculate percentage change using correct formula
              double percentageChange = 0.0;
              if (oldPrice != 0 && newPrice != 0) {
                percentageChange = ((newPrice - oldPrice) / oldPrice) * 100;
              }

              enhancedCoin["percentage_change"] = percentageChange;
              enhancedCoin["old_price"] = oldPrice;
              print(
                "✅ Enhanced coin ${coinId} with percentage_change: $percentageChange, oldPrice: $oldPrice",
              );
            }
          }
        } catch (e) {
          print("❌ Failed to fetch price history for coin ${coin["id"]}: $e");
          // Keep original coin data if history fetch fails
        }

        enhancedCoins.add(enhancedCoin);
      }

      // Return enhanced data with updated coins
      final Map<String, dynamic> enhancedData = Map<String, dynamic>.from(
        dashboardData,
      );
      enhancedData["coins"] = enhancedCoins;

      return enhancedData;
    } catch (e) {
      print("❌ Error enhancing coins with percentage change: $e");
      // Return original data if enhancement fails
      return dashboardData;
    }
  }
}
