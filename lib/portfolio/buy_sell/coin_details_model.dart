double parseDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0.0;
  return 0.0;
}

class CoinDetailResponse {
  final bool success;
  final CoinDetailModel data;
  final String message;

  CoinDetailResponse({
    required this.success,
    required this.data,
    required this.message,
  });

  factory CoinDetailResponse.fromJson(Map<String, dynamic> json) {
    return CoinDetailResponse(
      success: json["success"] ?? false,
      data: CoinDetailModel.fromJson(json["data"]),
      message: json["message"] ?? "",
    );
  }
}

class CoinDetailModel {
  final int id;
  final String name;
  final String symbol;
  final double price;
  final double serviceCharge;
  final double gstCharges;

  CoinDetailModel({
    required this.id,
    required this.name,
    required this.symbol,
    required this.price,
    required this.serviceCharge,
    required this.gstCharges,
  });

  factory CoinDetailModel.fromJson(Map<String, dynamic> json) {
    return CoinDetailModel(
      id: json["id"],
      name: json["name"] ?? "",
      symbol: json["symbol"] ?? "",
      price: parseDouble(json["price"]),
      serviceCharge: parseDouble(json["service_charge"]),
      gstCharges: parseDouble(json["gst_charges"]),
    );
  }
}