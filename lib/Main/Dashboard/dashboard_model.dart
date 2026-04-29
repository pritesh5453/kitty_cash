import 'package:kitty_cash/util/globalDio.dart';

//////////////////////////////////////////////////////////////
// DASHBOARD MODEL
//////////////////////////////////////////////////////////////

class DashboardModel {
  final UserModel? user;
  final List<CoinModel> coins;

  DashboardModel({required this.user, required this.coins});

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    UserModel? user;
    List<CoinModel> coins = [];

    // USER
    if (json["user"] != null && json["user"] is Map<String, dynamic>) {
      user = UserModel.fromJson(json["user"]);
    }

    // COINS
    if (json["coins"] != null && json["coins"] is List) {
      coins = (json["coins"] as List)
          .map((coin) => CoinModel.fromJson(coin))
          .toList();
    }

    print("✅ Coins Parsed: ${coins.length}");

    return DashboardModel(user: user, coins: coins);
  }
}

//////////////////////////////////////////////////////////////
// USER MODEL
//////////////////////////////////////////////////////////////

class UserModel {
  final int id;
  final String name;
  final String email;

  UserModel({required this.id, required this.name, required this.email});

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json["id"] ?? 0,
      name: json["name"] ?? json["user_name"] ?? "Investor",
      email: json["email"] ?? "",
    );
  }
}

//////////////////////////////////////////////////////////////
// COIN MODEL
//////////////////////////////////////////////////////////////

class CoinModel {
  final int id;
  final String name;
  final String symbol;
  final String image;
  final double price;
  final double percentage_change;
  final double serviceCharge;
  final double gstCharges;
  final double valueChange;

  CoinModel({
    required this.id,
    required this.name,
    required this.symbol,
    required this.image,
    required this.price,
    required this.percentage_change,
    required this.serviceCharge,
    required this.gstCharges,
    required this.valueChange,
  });

  factory CoinModel.fromJson(Map<String, dynamic> json) {
    print("DEBUG COIN: $json");

    // ✅ PRICE
    final double price = _parseDouble(json, ["price"]);
    print("DEBUG: Price = $price");

    // ✅ Get old price for percentage calculation
    final double oldPrice = _parseDouble(json, [
      "old_price",
      "previous_price",
      "last_price",
    ]);
    print("DEBUG: Old Price = $oldPrice");

    // ✅ Calculate percentage change using correct formula
    double percentageChange = 0.0;
    if (oldPrice != 0 && price != 0) {
      percentageChange = ((price - oldPrice) / oldPrice) * 100;
      print("DEBUG: Calculated percentage_change = $percentageChange");
    } else {
      // Fallback to API provided percentage change if available
      percentageChange = _parseDouble(json, [
        "percentage_change",
        "percent_change",
      ]);
      print("DEBUG: Using API percentage_change = $percentageChange");
    }

    // ✅ VALUE CHANGE
    final double valueChange = (price * percentageChange) / 100;
    print(
      "DEBUG: Final percentage_change = $percentageChange, valueChange = $valueChange",
    );

    return CoinModel(
      id: json["id"] ?? 0,
      name: json["name"] ?? "Unknown",
      symbol: json["symbol"] ?? "",
      image: json["image"] ?? "",
      price: price,
      percentage_change: percentageChange,
      serviceCharge: _parseDouble(json, ["service_charge"]),
      gstCharges: _parseDouble(json, ["gst_charges"]),
      valueChange: valueChange,
    );
  }

  //////////////////////////////////////////////////////////////
  static double _parseDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        if (json[key] is num) return (json[key] as num).toDouble();
        if (json[key] is String) {
          return double.tryParse(json[key]) ?? 0.0;
        }
      }
    }
    return 0.0;
  }

  // Helper method to calculate percentage change
  static double calculatePercentageChange(
    double currentPrice,
    double oldPrice,
  ) {
    if (oldPrice == 0) return 0.0;
    return ((currentPrice - oldPrice) / oldPrice) * 100;
  }
}

//////////////////////////////////////////////////////////////
// BANNER MODEL
//////////////////////////////////////////////////////////////

class BannerModel {
  final int id;
  final String title;
  final String image;

  BannerModel({required this.id, required this.title, required this.image});

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: json["id"] ?? 0,
      title: json["title"] ?? "",
      image: json["image"] ?? "",
    );
  }
}

//////////////////////////////////////////////////////////////
// BANNER SERVICE
//////////////////////////////////////////////////////////////

class BannerService {
  Future<List<BannerModel>> getBanners() async {
    final response = await ApiService.dio.get(
      "https://kittycash.co.in/api/banners",
    );

    if (response.data["success"] == true) {
      final List data = response.data["data"];
      return data.map((e) => BannerModel.fromJson(e)).toList();
    }

    return [];
  }
}
