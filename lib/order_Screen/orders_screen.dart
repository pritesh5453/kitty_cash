import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:kitty_cash/util/commanappbar.dart';
import 'package:kitty_cash/util/globalDio.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final Dio dio = ApiService.dio;
  final ScrollController _scrollController = ScrollController();

  List allTransactions = [];
  List filteredTransactions = [];
  bool isLoading = true;
  bool isLoadingMore = false;
  int currentPage = 1;
  int totalPages = 1;

  final TextEditingController searchController = TextEditingController();

  final String baseUrl = "https://kittycash.co.in/api/dashboard/transactions";

  @override
  void initState() {
    super.initState();
    fetchTransactions(page: currentPage);
    searchController.addListener(_filterTransactions);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    searchController.removeListener(_filterTransactions);
    searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !isLoadingMore &&
        currentPage < totalPages) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (isLoadingMore) return;
    setState(() => isLoadingMore = true);
    await fetchTransactions(page: currentPage + 1, append: true);
    setState(() => isLoadingMore = false);
  }

  Future<void> fetchTransactions({int page = 1, bool append = false}) async {
    try {
      if (!append) setState(() => isLoading = true);

      final response = await dio.get(baseUrl, queryParameters: {'page': page});

      if (response.statusCode == 200 && response.data["success"] == true) {
        final data = response.data["data"];
        final List newTransactions = data["transactions"] ?? [];
        final pagination = data["pagination"] ?? {};

        setState(() {
          currentPage = pagination['current_page'] ?? page;
          totalPages = pagination['last_page'] ?? 1;

          if (append) {
            allTransactions.addAll(newTransactions);
          } else {
            allTransactions = newTransactions;
          }
          filteredTransactions = allTransactions;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } on DioException catch (e) {
      setState(() => isLoading = false);
      // 401 errors are handled automatically by the global interceptor
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void _filterTransactions() {
    final query = searchController.text.toLowerCase();
    if (query.isEmpty) {
      setState(() => filteredTransactions = allTransactions);
    } else {
      setState(() {
        filteredTransactions = allTransactions.where((tx) {
          final type = (tx['type'] ?? '').toString().toLowerCase();
          final coinName = tx['coin'] != null
              ? (tx['coin']['name'] ?? '').toString().toLowerCase()
              : '';
          final amount = tx['amount_inr']?.toString() ?? '';
          return type.contains(query) ||
              coinName.contains(query) ||
              amount.contains(query);
        }).toList();
      });
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);
      if (difference.inDays == 0) {
        return 'Today, ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      } else if (difference.inDays == 1) {
        return 'Yesterday, ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      } else {
        return '${date.day} ${_getMonth(date.month)}, ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      }
    } catch (_) {
      return dateStr;
    }
  }

  String _getMonth(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'buy':
        return Colors.blue;
      case 'sell':
        return Colors.green;
      case 'deposit':
        return Colors.purple;
      case 'withdraw':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'buy':
        return Icons.shopping_cart;
      case 'sell':
        return Icons.attach_money;
      case 'deposit':
        return Icons.arrow_downward;
      case 'withdraw':
        return Icons.arrow_upward;
      default:
        return Icons.swap_horiz;
    }
  }

  String _getCoinName(Map<String, dynamic>? coin) {
    if (coin == null) return '';
    return coin['name'] ?? coin['symbol'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: CommonAppBar(
        title: "Transaction History",
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: TextField(
            controller: searchController,
            decoration: const InputDecoration(
              icon: Icon(Icons.search, color: Colors.grey),
              hintText: "Search by type, coin, amount...",
              border: InputBorder.none,
            ),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : filteredTransactions.isEmpty
          ? const Center(
              child: Text(
                "No Transactions Found",
                style: TextStyle(color: Colors.grey),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                currentPage = 1;
                await fetchTransactions(page: 1, append: false);
              },
              child: ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount:
                    filteredTransactions.length + (isLoadingMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == filteredTransactions.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final tx = filteredTransactions[index];
                  final type = (tx['type'] ?? '').toString();
                  final coin = tx['coin'] as Map<String, dynamic>?;
                  final coinName = _getCoinName(coin);
                  final amount = (tx['actual_amount'] ?? 0).toDouble();
                  final date = _formatDate(tx['created_at'] ?? '');
                  final status = tx['status'] ?? 'completed';
                  final isCredit =
                      type.toLowerCase() == 'sell' ||
                      type.toLowerCase() == 'deposit';
                  final sign = isCredit ? '+' : '-';
                  final color = _getTypeColor(type);

                  return Card(
                    color: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /// Icon with background
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _getTypeIcon(type),
                              color: color,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),

                          /// Middle column: type, coin, date
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        type.toUpperCase(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: color,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    if (coinName.isNotEmpty) ...[
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: 1,
                                        ), // 👈 left space
                                        //  child: Text("Text"),
                                      ),
                                      Expanded(
                                        child: Text(
                                          '• $coinName',
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  date,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),

                          /// Right column: amount and status
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$sign₹${amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isCredit ? Colors.green : Colors.red,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                maxLines: 1,
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: status == 'completed'
                                      ? Colors.green.shade50
                                      : Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: status == 'completed'
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
