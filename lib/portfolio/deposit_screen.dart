import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kitty_cash/portfolio/deposit_money_form_screen.dart';
import 'package:kitty_cash/services/auth_service.dart';
import 'package:kitty_cash/util/commanappbar.dart';
import 'package:qr_flutter/qr_flutter.dart';

class DepositScreen extends StatefulWidget {
  const DepositScreen({super.key});

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  final AuthService _authService = AuthService();

  final Map<String, dynamic> _staticBankDetails = {
    'account_holder_name': 'kittycash',
    'bank_name': 'State Bank of India',
    'account_number': '41136293295',
    'ifsc_code': 'SBIN0061395',
    'qr_image': null,
  };

  Map<String, dynamic>? _bankDetails;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchBankDetails();
  }

  Future<void> _fetchBankDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    print("Fetching bank details...");
    final result = await _authService.getActiveBankDetails();

    print("API Result: $result");

    setState(() {
      _isLoading = false;
      if (result['status'] == true) {
        _bankDetails = result['data'];
        print("Bank details loaded successfully!");
        print("QR Image: ${_bankDetails?['qr_image']}");
        print("Bank Details keys: ${_bankDetails?.keys.toList()}");
      } else {
        _errorMessage = result['message'];
        print("API Error: $_errorMessage");
        _bankDetails = _staticBankDetails;
      }
    });
  }

  Widget _backendQr({double size = 60}) {
    // Try different possible field names for QR image
    var qr =
        _bankDetails?['qr_code_image'] ??
        _bankDetails?['qr'] ??
        _bankDetails?['qrcode'] ??
        _bankDetails?['qr_code'] ??
        _bankDetails?['qrImage'] ??
        _bankDetails?['payment_qr'];

    print("QR Image field value: $qr");
    print("QR field type: ${qr?.runtimeType}");
    print("QR is null or empty: ${qr == null || qr.toString().isEmpty}");

    // If backend provides QR image, show it
    if (qr != null && qr.toString().isNotEmpty) {
      print("Attempting to decode base64 QR image...");
      try {
        return Image.network(
          _bankDetails?['qr_code_image'],
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            print("Base64 decode error: $error");
            // Fall back to generated QR if base64 fails
            return _generatedQr(size: size);
          },
        );
      } catch (e) {
        print("Base64 decode exception: $e");
        // Fall back to generated QR if decoding fails
        return _generatedQr(size: size);
      }
    }

    // Generate QR from bank details
    print("Using generated QR code instead of backend QR image");
    return _generatedQr(size: size);
  }

  // Generate QR code from bank details using qr_flutter
  Widget _generatedQr({double size = 60}) {
    final qrData = _getQrData();
    if (qrData.isEmpty) {
      return SizedBox(width: size, height: size);
    }

    return QrImageView(
      data: qrData,
      version: QrVersions.auto,
      size: size,
      backgroundColor: Colors.white,
      errorCorrectionLevel: QrErrorCorrectLevel.M,
    );
  }

  void _showQRCodePopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Scan QR Code",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _backendQr(size: 200),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Scan this QR code to get bank details",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF194EEE),
                  ),
                  child: const Text("Close"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Column(
        children: [
          const CommonAppBar(title: "Deposit Money"),
          Expanded(
            // ← Add Expanded here
            child: SafeArea(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bankDetailsCard(),
                          const SizedBox(height: 16),
                          _instructionsCard(),
                          const SizedBox(height: 100), // optional spacing
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF9F2D),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DepositMoneyFormScreen(),
                  ),
                );
              },
              child: const Text(
                "Deposit",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getQrData() {
    final acc =
        _bankDetails!['account_number'] ?? _staticBankDetails['account_number'];
    final ifsc = _bankDetails!['ifsc_code'] ?? _staticBankDetails['ifsc_code'];
    final bank = _bankDetails!['bank_name'] ?? _staticBankDetails['bank_name'];
    final holder =
        _bankDetails!['account_holder_name'] ??
        _staticBankDetails['account_holder_name'];

    print("Generating QR with data:");
    print("  Account: $acc");
    print("  IFSC: $ifsc");
    print("  Bank: $bank");
    print("  Holder: $holder");

    // Create UPI-compatible QR format for bank transfer
    // Format: upi://pay?pa=<account>@<ifsc>.bank&pn=<name>&cu=INR
    // Note: IFSC should be lowercase for UPI
    final upiId = '$acc@${ifsc.toString().toLowerCase()}.bank';
    final upiQrData =
        'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(holder.toString())}&cu=INR&orgid=189&txnType=PAY';

    // For non-UPI scanners, also include readable format
    final readableFormat =
        'Bank:${bank.toString().toUpperCase()}|Acc:$acc|IFSC:$ifsc|Holder:${holder.toString().toUpperCase()}';

    print("  UPI QR Data: $upiQrData");
    print("  Readable QR Data: $readableFormat");

    // Return UPI format for compatibility with Google Pay, PhonePe, Paytm
    return upiQrData;
  }

  Widget _bankDetailsCard() {
    if (_bankDetails == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade300, width: 1),
        ),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 8),
            const Text(
              "Failed to load bank details",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchBankDetails,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF194EEE),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFF9F2D), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          const Text(
            "KittyCash Bank Details",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 16),

          // QR Code - Smaller and on left with text
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // QR Code with tap functionality
              GestureDetector(
                onTap: _showQRCodePopup,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: _backendQr(size: 70),
                ),
              ),
              const SizedBox(width: 12),
              // Text next to QR
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Scan QR Code",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF194EEE),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Tap to enlarge",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: Divider(thickness: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  "OR",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(child: Divider(thickness: 1)),
            ],
          ),
          const SizedBox(height: 16),

          // Account Holder
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 14),
              children: [
                const TextSpan(
                  text: "Account Holder:",
                  style: TextStyle(color: Colors.grey),
                ),
                const WidgetSpan(
                  child: SizedBox(width: 12), // 👈 gap between both
                ),
                TextSpan(
                  text: _bankDetails!['account_holder_name']
                      .toString()
                      .toUpperCase(),
                  style: const TextStyle(color: Colors.black),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Bank Name
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 14),
              children: [
                const TextSpan(
                  text: "Bank Name:",
                  style: TextStyle(color: Colors.grey), // 👈 label grey
                ),
                const WidgetSpan(
                  child: SizedBox(width: 8), // 👈 space
                ),
                TextSpan(
                  text: _bankDetails?['bank_name']?.toString() ?? "—",
                  style: const TextStyle(
                    color: Colors.black,
                  ), // 👈 value normal
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Account Number with Copy
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 14),
                    children: [
                      const TextSpan(
                        text: "Account Number:",
                        style: TextStyle(color: Colors.grey), // 👈 label grey
                      ),
                      const WidgetSpan(
                        child: SizedBox(width: 8), // 👈 space
                      ),
                      TextSpan(
                        text: _bankDetails!['account_number'].toString(),
                        style: const TextStyle(
                          color: Colors.black,
                        ), // 👈 value normal
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildCopyButton(_bankDetails!['account_number'].toString()),
            ],
          ),

          const SizedBox(height: 20),

          // IFSC Code with Copy
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 14),
                    children: [
                      const TextSpan(
                        text: "IFSC Code:",
                        style: TextStyle(color: Colors.grey), // 👈 label grey
                      ),
                      const WidgetSpan(
                        child: SizedBox(width: 8), // 👈 space
                      ),
                      TextSpan(
                        text: _bankDetails!['ifsc_code']
                            .toString()
                            .toUpperCase(),
                        style: const TextStyle(
                          color: Colors.black,
                        ), // 👈 value normal
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 15),
              _buildCopyButton(
                _bankDetails!['ifsc_code'].toString().toUpperCase(),
              ),
            ],
          ),

          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                "Note: Using default data. $_errorMessage",
                style: const TextStyle(color: Colors.orange, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCopyButton(String text) {
    return InkWell(
      onTap: () {
        Clipboard.setData(ClipboardData(text: text));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Copied to clipboard"),
            duration: Duration(seconds: 1),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          "Copy",
          style: TextStyle(fontSize: 12, color: Colors.blue),
        ),
      ),
    );
  }

  Widget _instructionsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFF9F2D), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Deposit Instructions",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildInstructionItem(
            "Choose your deposit amount from the options below.",
          ),
          const SizedBox(height: 4),
          _buildInstructionItem(
            "Transfer the exact amount to the bank account details shown above",
          ),
          const SizedBox(height: 4),
          _buildInstructionItem(
            "After payment, enter the UTR/Reference number & proof in the next step",
          ),
          const SizedBox(height: 4),
          _buildInstructionItem(
            "Your deposit will be verified manually by our team within 24 hrs",
          ),
          const SizedBox(height: 4),
          _buildInstructionItem(
            "Once approved, the amount will be credited to your wallet",
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "• ",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
      ],
    );
  }
}
