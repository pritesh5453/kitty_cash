import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:kitty_cash/portfolio/portfolio_Screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BuyCoinScreen extends StatefulWidget {
  final int coinId;
  final String coinName;
  final double serviceCharge;
  final double gstCharges;
  final double coinPrice;

  const BuyCoinScreen({
    super.key,
    required this.coinId,
    required this.coinName,
    required this.serviceCharge,
    required this.gstCharges,
    required this.coinPrice,
  });

  @override
  State<BuyCoinScreen> createState() => _BuyCoinScreenState();
}

class _BuyCoinScreenState extends State<BuyCoinScreen> {
  final TextEditingController amountController = TextEditingController();

  bool loading = false;
  bool showCalculation = false;

  double coinAmount = 0;
  double serviceChargeAmount = 0;
  double gstAmount = 0;
  double totalCharge = 0;
  double totalDeduct = 0;
  double finalPayable = 0;

  // Price history
  List<dynamic> historyList = [];
  int historyCurrentPage = 1;
  int historyLastPage = 1;
  bool historyLoading = false;
  String? historyError;

  @override
  void initState() {
    super.initState();
    _fetchPriceHistory();
  }

  ////////////////////////////////////////////////////////////
  /// CALCULATE API
  ////////////////////////////////////////////////////////////

  Future<void> calculateBuy() async {
    final amountText = amountController.text;
    if (amountText.isEmpty) {
      setState(() => showCalculation = false);
      return;
    }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      setState(() => showCalculation = false);
      return;
    }

    // Guard against division by zero (though coinPrice should never be zero)
    if (widget.coinPrice <= 0) return;

    // Perform local calculations
    double coinAmount = amount / widget.coinPrice;
    double serviceChargeAmount = amount * (widget.serviceCharge / 100);
    // GST is calculated on the service charge amount
    double gstAmount = serviceChargeAmount * (widget.gstCharges / 100);
    double totalCharge = serviceChargeAmount + gstAmount;
    double finalPayable = amount + totalCharge;

    setState(() {
      this.coinAmount = coinAmount;
      this.serviceChargeAmount = serviceChargeAmount;
      this.gstAmount = gstAmount;
      this.totalCharge = totalCharge;
      this.finalPayable = finalPayable;
      showCalculation = true;
    });
  }
  ////////////////////////////////////////////////////////////
  /// BUY API
  ////////////////////////////////////////////////////////////

  Future<void> buyCoin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");

    final amount = double.tryParse(amountController.text);
    if (token == null || amount == null) return;

    setState(() => loading = true);

    final response = await http.post(
      Uri.parse("https://kittycash.co.in/api/trading/buy"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"coin_id": widget.coinId, "inr_amount": amount}),
    );

    final data = jsonDecode(response.body);

    setState(() => loading = false);

    if (data["success"] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const PortfolioScreen()),
      );
    } else {
      String errorMessage = data["message"] ?? "Transaction failed";

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
      );
    }
  }

  ////////////////////////////////////////////////////////////
  /// PRICE HISTORY
  ////////////////////////////////////////////////////////////

  Future<void> _fetchPriceHistory({int page = 1}) async {
    setState(() {
      historyLoading = true;
      historyError = null;
    });

    try {
      // Get token if available (optional)
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("auth_token");

      final uri = Uri.parse(
        "https://kittycash.co.in/api/coins/${widget.coinId}/price-history?page=$page",
      );

      print("📡 Fetching price history from: $uri");

      final headers = {"Content-Type": "application/json"};
      if (token != null) {
        headers["Authorization"] = "Bearer $token";
      }

      final response = await http.get(uri, headers: headers);

      print("📡 Response status: ${response.statusCode}");
      print("📡 Response body: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            historyList = data['data']['histories'] ?? [];
            historyCurrentPage =
                data['data']['pagination']['current_page'] ?? 1;
            historyLastPage = data['data']['pagination']['last_page'] ?? 1;
          });
        } else {
          setState(() {
            historyError = data['message'] ?? 'Failed to load history';
          });
        }
      } else {
        setState(() {
          historyError = 'Server error: ${response.statusCode}';
        });
      }
    } catch (e) {
      print("❌ Network error: $e");
      setState(() {
        historyError = 'Network error: $e';
      });
    } finally {
      setState(() {
        historyLoading = false;
      });
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy, HH:mm').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  ////////////////////////////////////////////////////////////

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF2F7),
      body: Column(
        children: [
          /// HEADER
          Container(
            padding: const EdgeInsets.only(
              top: 50,
              left: 20,
              right: 20,
              bottom: 30,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Buy ${widget.coinName}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Buy Card (existing content)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// Coin Price
                        Center(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "₹ ${widget.coinPrice.toStringAsFixed(2)}",
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    widget.coinName,
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                              const Text("Current Price"),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Text("INR Amount"),
                        const SizedBox(height: 8),

                        TextField(
                          controller: amountController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => calculateBuy(),
                          decoration: InputDecoration(
                            prefixText: "₹ ",
                            hintText: "Enter amount",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        if (showCalculation) ...[
                          orangeBox(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("You will Approximately receive"),
                                const SizedBox(height: 6),
                                Text(
                                  "${coinAmount.toStringAsFixed(4)} ${widget.coinName}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          orangeBox(
                            child: Column(
                              children: [
                                _rowItem(
                                  "Service Charge (${widget.serviceCharge}%)",
                                  "₹${serviceChargeAmount.toStringAsFixed(2)}",
                                ),
                                _rowItem(
                                  "GST (${widget.gstCharges}%)",
                                  "₹${gstAmount.toStringAsFixed(2)}",
                                ),
                                const Divider(),
                                _rowItem(
                                  "Total Amount to Pay",
                                  "₹${finalPayable.toStringAsFixed(2)}",
                                  bold: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        const Row(
                          children: [
                            Icon(Icons.list),
                            SizedBox(width: 8),
                            Text(
                              "Important Instructions",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        const Text("• A platform fee plus GST will be Applied"),
                        const SizedBox(height: 6),
                        const Text(
                          "• Funds will be debited from your INR wallet",
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "• Transaction may take 2-5 minutes to Process",
                        ),
                        const SizedBox(height: 6),
                        const Text("• All transactions are irreversible"),

                        const SizedBox(height: 30),

                        /// Buy / Cancel buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text("Cancel"),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: ElevatedButton(
                                  onPressed: showCalculation ? buyCoin : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E88E5),
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: const Color(
                                      0xFF1E88E5,
                                    ).withOpacity(0.5),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(35),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: const Text(
                                    "Buy Coin",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Price History Card (new)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.history, size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Price Update History",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (historyLoading && historyList.isEmpty)
                          const Center(child: CircularProgressIndicator())
                        else if (historyError != null)
                          Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 40,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  historyError!,
                                  style: const TextStyle(color: Colors.red),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: () => _fetchPriceHistory(page: 1),
                                  child: const Text("Retry"),
                                ),
                              ],
                            ),
                          )
                        else if (historyList.isEmpty)
                          const Center(
                            child: Text("No price update history available"),
                          )
                        else
                          Column(
                            children: [
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: historyList.length,
                                itemBuilder: (context, index) {
                                  final h = historyList[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _formatDate(h['created_at']),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                              // ),
                                              // Container(
                                              //   padding:
                                              //       const EdgeInsets.symmetric(
                                              //         horizontal: 8,
                                              //         vertical: 2,
                                              //       ),
                                              //   decoration: BoxDecoration(
                                              //     color: Colors.blue.shade50,
                                              //     borderRadius:
                                              //         BorderRadius.circular(12),
                                            ),
                                            // child: Text(
                                            //   "by ${h['changed_by']}",
                                            //   style: TextStyle(
                                            //     fontSize: 11,
                                            //     color: Colors.blue.shade700,
                                            //   ),
                                            // ),
                                            //   ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    "Old Price",
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  Text(
                                                    "₹${double.parse(h['old_price'].toString()).toStringAsFixed(2)}",
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(
                                              Icons.arrow_forward,
                                              size: 16,
                                              color: Colors.grey,
                                            ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  const Text(
                                                    "New Price",
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  Text(
                                                    "₹${double.parse(h['new_price'].toString()).toStringAsFixed(2)}",
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.green,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(
                                              double.parse(
                                                        h['percentage_change']
                                                            .toString(),
                                                      ) >=
                                                      0
                                                  ? Icons.trending_up
                                                  : Icons.trending_down,
                                              size: 14,
                                              color:
                                                  double.parse(
                                                        h['percentage_change']
                                                            .toString(),
                                                      ) >=
                                                      0
                                                  ? Colors.green
                                                  : Colors.orange,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              "${double.parse(h['percentage_change'].toString()) >= 0 ? '+' : ''}${double.parse(h['percentage_change'].toString()).abs().toStringAsFixed(2)}% change",
                                              style: TextStyle(
                                                fontSize: 12,
                                                color:
                                                    double.parse(
                                                          h['percentage_change']
                                                              .toString(),
                                                        ) >=
                                                        0
                                                    ? Colors.green
                                                    : Colors.orange,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 10),

                              // Pagination
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left),
                                    onPressed: historyCurrentPage > 1
                                        ? () => _fetchPriceHistory(
                                            page: historyCurrentPage - 1,
                                          )
                                        : null,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      "$historyCurrentPage / $historyLastPage",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right),
                                    onPressed:
                                        historyCurrentPage < historyLastPage
                                        ? () => _fetchPriceHistory(
                                            page: historyCurrentPage + 1,
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget orangeBox({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.orange),
    ),
    child: child,
  );
}

class _rowItem extends StatelessWidget {
  final String title;
  final String value;
  final bool bold;

  const _rowItem(this.title, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
