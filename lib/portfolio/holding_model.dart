// ================= SAFE DOUBLE PARSER =================
double parseDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0.0;
  return 0.0;
}

//////////////////////////////////////////////////////////
// PORTFOLIO MODEL
//////////////////////////////////////////////////////////

class PortfolioModel {
  final double totalBalance;
  final double coinHoldingsValue;
  final double totalInvested;
  final double totalProfitLoss;
  final double totalProfitLossPercentage;
  final List<HoldingModel> holdings;

  PortfolioModel({
    required this.totalBalance,
    required this.coinHoldingsValue,
    required this.totalInvested,
    required this.totalProfitLoss,
    required this.totalProfitLossPercentage,
    required this.holdings,
  });

  factory PortfolioModel.fromJson(Map<String, dynamic> json) {
    return PortfolioModel(
      totalBalance: parseDouble(json['total_balance']),
      coinHoldingsValue: parseDouble(json['coin_holdings_value']),
      totalInvested: parseDouble(json['total_invested']),
      totalProfitLoss: parseDouble(json['total_profit_loss']),
      totalProfitLossPercentage:
          parseDouble(json['total_profit_loss_percentage']),
      holdings: (json['holdings'] as List)
          .map((e) => HoldingModel.fromJson(e))
          .toList(),
    );
  }
}

//////////////////////////////////////////////////////////
// HOLDING MODEL
//////////////////////////////////////////////////////////

class HoldingModel {
  final CoinModel coin;
  final double balance;
  final double avgPrice;
  final double currentPrice;
  final double currentValue;
  final double investedValue;
  final double pnl;
  final double pnlPercentage;

  HoldingModel({
    required this.coin,
    required this.balance,
    required this.avgPrice,
    required this.currentPrice,
    required this.currentValue,
    required this.investedValue,
    required this.pnl,
    required this.pnlPercentage,
  });

  factory HoldingModel.fromJson(Map<String, dynamic> json) {
    return HoldingModel(
      coin: CoinModel.fromJson(json['coin']),
      balance: parseDouble(json['balance']),
      avgPrice: parseDouble(json['avg_price']),
      currentPrice: parseDouble(json['current_price']),
      currentValue: parseDouble(json['current_value']),
      investedValue: parseDouble(json['invested_value']),
      pnl: parseDouble(json['pnl']),
      pnlPercentage: parseDouble(json['pnl_percentage']),
    );
  }
}

//////////////////////////////////////////////////////////
// COIN MODEL
//////////////////////////////////////////////////////////

class CoinModel {
  final int id;
  final String name;
  final String symbol;
  final String image;

  CoinModel({
    required this.id,
    required this.name,
    required this.symbol,
    required this.image,
  });

  factory CoinModel.fromJson(Map<String, dynamic> json) {
    return CoinModel(
      id: json['id'],
      name: json['name'] ?? '',
      symbol: json['symbol'] ?? '',
      image: json['image'] ?? '',
    );
  }
}