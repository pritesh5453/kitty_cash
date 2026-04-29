import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kitty_cash/portfolio/pending_transaction.dart';
import 'package:intl/intl.dart';
import 'package:kitty_cash/services/auth_service.dart';
import 'package:kitty_cash/services/wallet_service.dart';
import 'package:kitty_cash/util/commanappbar.dart';

class DepositMoneyFormScreen extends StatefulWidget {
  const DepositMoneyFormScreen({super.key});

  @override
  State<DepositMoneyFormScreen> createState() => _DepositMoneyFormScreenState();
}

class _DepositMoneyFormScreenState extends State<DepositMoneyFormScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;

  // Controllers
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _utrController = TextEditingController();

  // API Service
  final AuthService _authService = AuthService();
  final WalletDashboardService _walletService = WalletDashboardService();

  // State variables
  bool _isLoading = false;
  bool _isHistoryLoading = false;
  Map<String, dynamic> _depositHistory = {};
  List<dynamic> _deposits = [];
  Map<String, dynamic> _pagination = {};
  int _currentPage = 1;
  String? _selectedStatus;

  // Date formatter
  final DateFormat _dateFormat = DateFormat('MMM d, yyyy\nHH:mm');

  // Deposit limits
  final double _minDeposit = 100;
  final double _maxDeposit = 50000;

  @override
  void initState() {
    super.initState();
    _fetchDepositHistory();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _utrController.dispose();
    super.dispose();
  }

  // =================================================
  // 🔹 FETCH DEPOSIT HISTORY
  // =================================================
  Future<void> _fetchDepositHistory({int page = 1}) async {
    setState(() {
      _isHistoryLoading = true;
      _currentPage = page;
    });

    try {
      final result = await _authService.getDepositHistory(
        page: page,
        status: _selectedStatus,
      );

      print("===== DEPOSIT HISTORY RESPONSE =====");
      print("Status: ${result['status']}");
      print("Data: ${result['data']}");
      print("=====================================");

      if (result['status'] == true) {
        final depositData = result['data'];
        List<dynamic> depositsList = [];
        Map<String, dynamic> paginationData = {};

        if (depositData != null) {
          if (depositData['deposits'] != null) {
            depositsList = depositData['deposits'] as List<dynamic>;
            paginationData = depositData['pagination'] ?? {};
          } else if (depositData['data'] != null) {
            depositsList = depositData['data'] as List<dynamic>;
            paginationData = {
              'current_page': depositData['current_page'] ?? 1,
              'last_page': depositData['last_page'] ?? 1,
              'total': depositData['total'] ?? 0,
            };
          } else if (depositData is List) {
            depositsList = depositData;
          }
        }

        setState(() {
          _depositHistory = result;
          _deposits = depositsList;
          _pagination = paginationData;
        });

        print("Total deposits found: ${depositsList.length}");
      } else {
        _showSnackBar(result['message'], isError: true);
      }
    } catch (e) {
      print("Error fetching deposit history: $e");
      _showSnackBar('Error loading deposit history', isError: true);
    } finally {
      setState(() {
        _isHistoryLoading = false;
      });
    }
  }

  // =================================================
  // 🔹 SUBMIT DEPOSIT
  // =================================================
  Future<void> _submitDeposit() async {
    if (_amountController.text.isEmpty) {
      _showSnackBar('Please enter amount', isError: true);
      return;
    }

    if (_utrController.text.isEmpty) {
      _showSnackBar('Please enter UTR number', isError: true);
      return;
    }

    if (_selectedImage == null) {
      _showSnackBar('Please upload payment screenshot', isError: true);
      return;
    }

    double amount = double.tryParse(_amountController.text) ?? 0;

    if (amount < _minDeposit) {
      _showSnackBar(
        'Minimum deposit amount is ₹${_minDeposit.toStringAsFixed(0)}',
        isError: true,
      );
      return;
    }

    if (amount > _maxDeposit) {
      _showSnackBar(
        'Maximum deposit amount is ₹${_maxDeposit.toStringAsFixed(0)}',
        isError: true,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _authService.submitDeposit(
        amount: _amountController.text,
        utrNumber: _utrController.text,
        paymentScreenshot: File(_selectedImage!.path),
      );

      if (result['status'] == true) {
        _showSnackBar('Deposit request submitted successfully!');
        final amount = _amountController.text;
        final utr = _utrController.text;

        _amountController.clear();
        _utrController.clear();
        setState(() {
          _selectedImage = null;
        });

        // Refresh deposit history
        _fetchDepositHistory();

        // Fetch wallet balance after successful deposit
        String? walletBalance;
        try {
          final walletResponse = await _walletService.fetchDashboardWallet();
          walletBalance = walletResponse.data.user.balances.inrBalance
              .toStringAsFixed(2);
          print("Wallet Balance fetched: ₹$walletBalance");
        } catch (e) {
          print("Error fetching wallet balance: $e");
        }

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TransactionPendingScreen(
                amount: amount,
                utrNumber: utr,
                transactionId: result['data']?['id']?.toString() ?? 'N/A',
                walletBalance: walletBalance,
              ),
            ),
          );
        }
      } else {
        _showSnackBar(result['message'], isError: true);
      }
    } catch (e) {
      print("Error submitting deposit: $e");
      _showSnackBar('Error submitting deposit', isError: true);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // =================================================
  // 🔹 VIEW DEPOSIT DETAILS
  // =================================================
  Future<void> _viewDepositDetails(int depositId) async {
    try {
      final result = await _authService.getDepositDetails(depositId);

      if (result['status'] == true) {
        _showDepositDetailsDialog(result['data']);
      } else {
        _showSnackBar(result['message'], isError: true);
      }
    } catch (e) {
      print("Error loading deposit details: $e");
      _showSnackBar('Error loading deposit details', isError: true);
    }
  }

  // =================================================
  // 🔹 SHOW DEPOSIT DETAILS DIALOG
  // =================================================
  void _showDepositDetailsDialog(Map<String, dynamic>? deposit) {
    if (deposit == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deposit Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow(
                'Amount:',
                '₹${deposit['amount'] == null ? 'N/A' : _formatAmount(deposit['amount'])}',
              ),
              _detailRow('UTR:', deposit['utr_number'] ?? 'N/A'),
              _detailRow('Status:', deposit['status'] ?? 'N/A'),
              _detailRow('Date:', _formatDate(deposit['created_at'])),
              if (deposit['remarks'] != null)
                _detailRow('Remarks:', deposit['remarks']),
              if (deposit['approved_at'] != null)
                _detailRow(
                  'Approved Date:',
                  _formatDate(deposit['approved_at']),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  // =================================================
  // 🔹 HELPER METHODS
  // =================================================
  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return _dateFormat.format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'approved':
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() => _selectedImage = image);
        _showSnackBar('Image selected successfully');
      }
    } catch (e) {
      _showSnackBar('Error picking image', isError: true);
    }
  }

  // =================================================
  // 🔹 FILTER DEPOSITS BY STATUS
  // =================================================
  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _filterOption('All', null),
            _filterOption('Pending', 'pending'),
            _filterOption('Approved', 'approved'),
            _filterOption('Rejected', 'rejected'),
          ],
        ),
      ),
    );
  }

  Widget _filterOption(String label, String? value) {
    return ListTile(
      title: Text(label),
      onTap: () {
        Navigator.pop(context);
        setState(() {
          _selectedStatus = value;
          _currentPage = 1;
        });
        _fetchDepositHistory(page: 1);
      },
    );
  }

  // =================================================
  // 🔹 BUILD METHODS
  // =================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70), // height control
        child: CommonAppBar(title: "Deposit Money"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _depositFormCard(),
            const SizedBox(height: 16),
            _depositHistoryCard(),
          ],
        ),
      ),
    );
  }

  Widget _depositFormCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFF9F2D), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.account_balance_wallet, color: Color(0xFF1E7BFF)),
              SizedBox(width: 8),
              Text(
                "Deposit Money",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            "Add funds to your KittyCash wallet securely",
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),

          const Text(
            "₹ Deposit Amount *",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          _inputField(
            "Enter amount in rupees",
            controller: _amountController,
            keyboardType: TextInputType.number,
            prefix: "₹ ",
            inputFormatters: [],
          ),
          const SizedBox(height: 4),
          Text(
            "Min: ₹${_minDeposit.toStringAsFixed(0)} ",
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 14),

          const Text(
            "UTR / Reference Number *",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),

          _inputField(
            "Enter UTR number",
            controller: _utrController,
            hintText: "e.g., 123456789",
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 14),

          const Text(
            "Payment Screenshot *",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1ECFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "Choose File",
                    style: TextStyle(
                      color: Color(0xFF6A5AE0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _selectedImage == null
                      ? "No file chosen"
                      : _selectedImage!.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),

          if (_selectedImage != null) ...[
            const SizedBox(height: 12),
            Stack(
              alignment: Alignment.topRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(_selectedImage!.path),
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    padding: const EdgeInsets.all(4),
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedImage = null;
                    });
                  },
                ),
              ],
            ),
          ],

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3D6BFF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isLoading ? null : _submitDeposit,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      "Submit Deposit Request",
                      style: TextStyle(color: Colors.white),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _depositHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFF9F2D), width: 2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.history, color: Color(0xFF1E7BFF)),
                  SizedBox(width: 8),
                  Text(
                    "Deposit History",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (_selectedStatus != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(_selectedStatus).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _selectedStatus!,
                        style: TextStyle(
                          fontSize: 11,
                          color: _getStatusColor(_selectedStatus),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedStatus = null;
                            _currentPage = 1;
                          });
                          _fetchDepositHistory(page: 1);
                        },
                        child: const Icon(Icons.close, size: 14),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7FB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: const [
                _TH("Date", flex: 2),
                _TH("Amount"),
                _TH("UTR", flex: 2),
                _TH("Status"),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // History List
          if (_isHistoryLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_deposits.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.history, size: 40, color: Colors.grey[400]),
                    const SizedBox(height: 8),
                    Text(
                      "No deposit history found",
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _deposits.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final deposit = _deposits[index];
                return _historyRow(deposit);
              },
            ),

          // Pagination
          if (_pagination.isNotEmpty && (_pagination['last_page'] ?? 1) > 1)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _currentPage > 1
                        ? () => _fetchDepositHistory(page: _currentPage - 1)
                        : null,
                    icon: Icon(
                      Icons.chevron_left,
                      color: _currentPage > 1 ? Colors.blue : Colors.grey,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Page $_currentPage of ${_pagination['last_page']}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _currentPage < (_pagination['last_page'] ?? 1)
                        ? () => _fetchDepositHistory(page: _currentPage + 1)
                        : null,
                    icon: Icon(
                      Icons.chevron_right,
                      color: _currentPage < (_pagination['last_page'] ?? 1)
                          ? Colors.blue
                          : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _historyRow(Map<String, dynamic> deposit) {
    final status = deposit['status'] ?? 'pending';
    final statusColor = _getStatusColor(status);

    return InkWell(
      onTap: () => _viewDepositDetails(deposit['id']),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _cell(_formatDate(deposit['created_at']), flex: 2),
            _cell(
              "₹${_formatAmount(deposit['amount_inr'])}",
              color: Colors.blue,
              fontWeight: FontWeight.w600,
            ),

            _cell(deposit['utr_number'] ?? '-', flex: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputField(
    String hint, {
    TextEditingController? controller,
    TextInputType? keyboardType,
    String? prefix,
    String? hintText,
    required List<TextInputFormatter> inputFormatters,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          hintText: hintText ?? hint,
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          border: InputBorder.none,
          prefixText: prefix,
        ),
      ),
    );
  }

  // Method to get total deposit amount
  double getTotalDepositAmount() {
    double total = 0;
    for (var deposit in _deposits) {
      if (deposit['status']?.toLowerCase() == 'completed') {
        total += _parseAmountDouble(deposit['amount_inr']);
      }
    }
    return total;
  }

  // Method to get pending deposit amount
  double getPendingDepositAmount() {
    double total = 0;
    for (var deposit in _deposits) {
      if (deposit['status']?.toLowerCase() == 'pending') {
        total += _parseAmountDouble(deposit['amount_inr']);
      }
    }
    return total;
  }

  // Robust amount parsing helper: accepts number, string, or map and returns double
  double _parseAmountDouble(dynamic amount) {
    if (amount == null) return 0;
    try {
      // If API returns an object like {"amount": 1000}
      if (amount is Map) {
        if (amount['amount_inr'] != null)
          amount = amount['amount_inr'];
        else if (amount['value'] != null)
          amount = amount['value'];
      }

      if (amount is num) return amount.toDouble();
      final s = amount.toString();
      // Some APIs return amounts in paisa/paise (integer). If value looks large
      // we do not auto-convert here; keep numeric value as-is. Caller can
      // interpret units if needed.
      return double.tryParse(s) ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // Format amount for display (no currency symbol)
  String _formatAmount(dynamic amount) {
    if (amount == null) return '0';
    try {
      if (amount is Map) {
        if (amount['amount_inr'] != null)
          amount = amount['amount_inr'];
        else if (amount['value'] != null)
          amount = amount['value'];
      }

      final d = _parseAmountDouble(amount);
      if (d == d.roundToDouble()) return d.toInt().toString();
      return d.toStringAsFixed(2);
    } catch (e) {
      return amount.toString();
    }
  }
}

// ================= Helper Widgets =================
class _TH extends StatelessWidget {
  final String text;
  final int flex;

  const _TH(this.text, {this.flex = 1});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}

Widget _cell(
  String text, {
  int flex = 1,
  Color? color,
  FontWeight fontWeight = FontWeight.normal,
}) {
  return Expanded(
    flex: flex,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 11, color: color, fontWeight: fontWeight),
      overflow: TextOverflow.ellipsis,
      maxLines: 2,
    ),
  );
}
