import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:kitty_cash/Main/Dashboard/dashboard_model.dart';
import 'package:kitty_cash/util/globalDio.dart';

class BannerService {
  static const String baseUrl = "https://kittycash.co.in/api";
  final Dio dio = ApiService.dio;

  Future<List<BannerModel>> getBanners() async {
    try {
      print("===== BANNER API CALLED =====");

      final response = await dio.get("$baseUrl/banners");

      print("Banner API Status Code: ${response.statusCode}");
      print("Banner API Response Body: ${response.data}");

      if (response.statusCode != 200) {
        print("Banner API error: Status code ${response.statusCode}");
        return [];
      }

      final Map<String, dynamic> jsonBody =
          json.decode(response.data) as Map<String, dynamic>;

      print("Banner JSON parsed successfully");
      print("Banner JSON keys: ${jsonBody.keys.toList()}");

      /// CASE 1: { data: [] }
      if (jsonBody["data"] is List) {
        final list = jsonBody["data"] as List;
        print("Found 'data' key with ${list.length} items");
        return list.map((e) => BannerModel.fromJson(e)).toList();
      }

      /// CASE 2: { banners: [] }
      if (jsonBody["banners"] is List) {
        final list = jsonBody["banners"] as List;
        print("Found 'banners' key with ${list.length} items");
        return list.map((e) => BannerModel.fromJson(e)).toList();
      }

      /// CASE 3: Direct array response []
      if (jsonBody is List) {
        final list = jsonBody as List;
        print("Response is direct list with ${list.length} items");
        return list.map((e) => BannerModel.fromJson(e)).toList();
      }

      /// CASE 4: { result: { data: [] } }
      if (jsonBody["result"] is Map && (jsonBody["result"])["data"] is List) {
        final list = (jsonBody["result"])["data"] as List;
        print("Found 'result.data' key with ${list.length} items");
        return list.map((e) => BannerModel.fromJson(e)).toList();
      }

      /// CASE 5: { success: true, data: [] }
      if (jsonBody["success"] == true && jsonBody["data"] is List) {
        final list = jsonBody["data"] as List;
        print("Found 'success.data' key with ${list.length} items");
        return list.map((e) => BannerModel.fromJson(e)).toList();
      }

      print("No matching banner format found, returning empty list");
      return [];
    } on DioException catch (e) {
      // 401 errors are handled automatically by the global interceptor
      print("Banner API Error: ${e.message}");
      return [];
    } catch (e) {
      print("Banner API Error: $e");
      return [];
    }
  }
}
