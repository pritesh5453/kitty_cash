import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:kitty_cash/Main/Buy/buy.dart';
import 'package:kitty_cash/portfolio/sell_coins.dart';
import 'package:kitty_cash/portfolio/wallet_screen.dart';
import 'package:kitty_cash/services/portfolio_service.dart';
import 'package:kitty_cash/util/globalDio.dart'; // Make sure to import your Dio instance
import 'package:shared_preferences/shared_preferences.dart';
import 'wallet_model.dart';

// ================= NEW MODEL FOR DASHBOARD OVERVIEW =================
class DashboardOverviewModel {
  final double coinHoldingsValue; // total value of coin holdings
  final double totalInvested; // total amount invested in coins
  final double totalProfitLoss; // overall profit/loss in rupees
  final double totalProfitLossPercentage; // overall profit/loss percentage

  DashboardOverviewModel({
    required this.coinHoldingsValue,
    required this.totalInvested,
    required this.totalProfitLoss,
    required this.totalProfitLossPercentage,
  });

  factory DashboardOverviewModel.fromJson(Map<String, dynamic> json) {
    final portfolio = json['portfolio'] as Map<String, dynamic>;
    return DashboardOverviewModel(
      coinHoldingsValue: (portfolio['coin_holdings_value'] as num).toDouble(),
      totalInvested: (portfolio['total_invested'] as num).toDouble(),
      totalProfitLoss: (portfolio['total_profit_loss'] as num).toDouble(),
      totalProfitLossPercentage:
          (portfolio['total_profit_loss_percentage'] as num).toDouble(),
    );
  }
}

// ================= NEW SERVICE FOR DASHBOARD OVERVIEW =================
class DashboardOverviewService {
  static const String baseUrl = "https://kittycash.co.in/api";

  Future<DashboardOverviewModel> fetchOverview() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("auth_token");
      if (token == null) throw Exception("No auth token");

      final response = await ApiService.dio.get(
        "$baseUrl/dashboard/overview",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200 && response.data["success"] == true) {
        return DashboardOverviewModel.fromJson(response.data["data"]);
      } else {
        throw Exception(response.data["message"] ?? "Failed to load overview");
      }
    } catch (e) {
      print("DashboardOverviewService error: $e");
      rethrow;
    }
  }
}

// ================= PORTFOLIO SCREEN =================
class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  late Future<PortfolioModel> portfolioFuture;
  late Future<DashboardOverviewModel> overviewFuture;

  @override
  void initState() {
    super.initState();
    portfolioFuture = PortfolioService().fetchPortfolio();
    overviewFuture = DashboardOverviewService().fetchOverview();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      body: Column(
        children: [
          _topBar(),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: Future.wait([portfolioFuture, overviewFuture]),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.length < 2) {
                  return const Center(child: Text('No data available'));
                }

                final portfolioData = snapshot.data![0] as PortfolioModel;
                final overviewData =
                    snapshot.data![1] as DashboardOverviewModel;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _portfolioCard(overviewData),
                      const SizedBox(height: 16),
                      _myWalletButton(context),
                      const SizedBox(height: 24),
                      _myHoldingsHeader(),
                      const SizedBox(height: 12),

                      if (portfolioData.coins.isEmpty)
                        const Center(
                          child: Text(
                            "No holdings found",
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      else
                        ...portfolioData.coins.map((coin) => _coinCard(coin)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 16,
        right: 16,
        bottom: 20,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E7BFF), Color(0xFF4A9BFF)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: const Row(
        children: [
          // SizedBox(width: 2),
          Text(
            "Portfolio",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Updated to use DashboardOverviewModel
  Widget _portfolioCard(DashboardOverviewModel data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Total Portfolio Value",
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              Text(
                "₹${data.coinHoldingsValue.toStringAsFixed(2)}",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: data.totalProfitLoss >= 0
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "${data.totalProfitLoss >= 0 ? '+' : ''}"
                  "${data.totalProfitLossPercentage.toStringAsFixed(2)}%",
                  style: TextStyle(
                    color: data.totalProfitLoss >= 0
                        ? Colors.green
                        : Colors.red,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _amountColumn("Invested Amount", data.totalInvested),
              _amountColumn("Profit / Loss", data.totalProfitLoss),
            ],
          ),
        ],
      ),
    );
  }

  Widget _myWalletButton(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3D6BFF), Color(0xFF5A7CFF)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3D6BFF).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WalletScreen()),
          );
        },
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance_wallet, color: Colors.white),
            SizedBox(width: 8),
            Text(
              "My Wallet",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _myHoldingsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "My Holdings",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        // Container(
        //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        //   decoration: BoxDecoration(
        //     color: Colors.blue.withOpacity(0.1),
        //     borderRadius: BorderRadius.circular(20),
        //   ),
        // ),
      ],
    );
  }

  Widget _coinCard(CoinModel coin) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Navigate to coin details if needed
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                // Top row with coin info and value
                Row(
                  children: [
                    // Coin image with gradient border
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Colors.blue, Colors.lightBlue],
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        backgroundImage: NetworkImage(coin.image),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Coin name and symbol - Expanded with flex
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            coin.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "Symbol: ${coin.symbol}",
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Current price - with fixed width
                    Container(
                      constraints: const BoxConstraints(maxWidth: 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              "₹${coin.price.toStringAsFixed(2)}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "Price",
                              style: const TextStyle(
                                color: Colors.blue,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Profit/Loss Row
                Row(
                  children: [
                    // Holdings Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Holdings: ${coin.balance?.toStringAsFixed(4) ?? '0.0000'} ${coin.symbol}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Invested: ₹${coin.investedValue?.toStringAsFixed(2) ?? '0.00'}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Profit/Loss Indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: coin.pnl != null && coin.pnl! >= 0
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            coin.pnl != null
                                ? "${coin.pnl! >= 0 ? '+' : ''}₹${coin.pnl!.abs().toStringAsFixed(2)}"
                                : "₹0.00",
                            style: TextStyle(
                              color: coin.pnl != null && coin.pnl! >= 0
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            coin.pnlPercentage != null
                                ? "${coin.pnlPercentage! >= 0 ? '+' : ''}${coin.pnlPercentage!.abs().toStringAsFixed(2)}%"
                                : "0.00%",
                            style: TextStyle(
                              color:
                                  coin.pnlPercentage != null &&
                                      coin.pnlPercentage! >= 0
                                  ? Colors.green
                                  : Colors.red,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Bottom row with action buttons
                Row(
                  children: [
                    // Service charges info (kept for future use)
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            // Service charge chip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Action Buttons Row
                    Row(
                      children: [
                        // Buy Button
                        Container(
                          width: 65,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.orange, Colors.deepOrange],
                            ),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () async {
                              final response = await ApiService.dio.get(
                                "https://kittycash.co.in/api/trading/coins/${coin.id}",
                              );

                              final data = response.data["data"];

                              final double serviceCharge =
                                  (data["service_charge"] as num).toDouble();
                              final double gstCharges =
                                  (data["gst_charges"] as num).toDouble();
                              final double price = (data["price"] as num)
                                  .toDouble();

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BuyCoinScreen(
                                    coinId: coin.id,
                                    coinName: coin.name,
                                    serviceCharge: serviceCharge,
                                    gstCharges: gstCharges,
                                    coinPrice: price,
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.arrow_downward, size: 12),
                                  SizedBox(width: 2),
                                  Text(
                                    "Buy",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Sell Button
                        Container(
                          width: 65,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.red, Colors.deepOrange],
                            ),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SellCoinScreen(coinId: coin.id),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.arrow_upward, size: 12),
                                  SizedBox(width: 2),
                                  Text(
                                    "Sell",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Info Chip Widget (kept for completeness, though not used)
  Widget _infoChip({
    required IconData icon,
    required String label,
    Color color = Colors.grey,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// Amount Column Widget (unchanged)
class _amountColumn extends StatelessWidget {
  final String title;
  final double amount;

  const _amountColumn(this.title, this.amount, {super.key});

  @override
  Widget build(BuildContext context) {
    final Color valueColor = amount < 0
        ? Colors.red
        : amount > 0
        ? Colors.blue
        : Colors.grey;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          "₹${amount.toStringAsFixed(2)}",
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: valueColor,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}
