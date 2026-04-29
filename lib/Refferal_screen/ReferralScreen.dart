import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:kitty_cash/Refferal_screen/how_it_works_screen.dart';
import 'package:kitty_cash/util/commanappbar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:kitty_cash/util/globalDio.dart';

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  final Dio dio = ApiService.dio;

  bool loading = true;
  String? errorMessage;
  Map<String, dynamic>? userData;
  Map<String, dynamic>? referralData;

  @override
  void initState() {
    super.initState();
    loadReferralData();
  }

  Future<void> loadReferralData() async {
    try {
      setState(() {
        loading = true;
        errorMessage = null;
      });

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("auth_token");

      print("===== LOADING REFERRAL DATA =====");
      print("Token: ${token?.substring(0, token.length > 10 ? 10 : 0)}...");

      if (token == null || token.isEmpty) {
        setState(() {
          loading = false;
          errorMessage = "User not logged in";
        });
        return;
      }

      // Try different possible API endpoints - prioritized list
      List<String> endpoints = [
        "/trading/referral-history",
        "/referral-history",
        "/referral",
      ];

      bool success = false;
      Map<String, dynamic>? responseData;

      for (String endpoint in endpoints) {
        try {
          print("Trying endpoint: https://kittycash.co.in/api$endpoint");

          final response = await dio.get(
            "https://kittycash.co.in/api$endpoint",
            options: Options(headers: {"Accept": "application/json"}),
          );

          print("Endpoint $endpoint - Status: ${response.statusCode}");
          print("Response: ${response.data}");

          if (response.statusCode == 200) {
            final data = response.data;

            // Check if response has valid data structure
            if (data["success"] == true && data["data"] != null) {
              responseData = data;
              success = true;
              print("Success with endpoint: $endpoint");
              break;
            }
          }
        } catch (e) {
          print("Error with endpoint $endpoint: $e");
          continue;
        }
      }

      if (success && responseData != null) {
        _parseReferralResponse(responseData);
      } else {
        // If all endpoints fail, create default data
        _createDefaultReferralData();
      }
    } catch (e) {
      print("Referral Screen Error: $e");
      setState(() {
        loading = false;
        errorMessage = "Failed to load referral data: $e";
      });
    }
  }

  void _parseReferralResponse(Map<String, dynamic> data) {
    print("Parsing referral response: $data");

    if (data["success"] == true && data["data"] != null) {
      final dataMap = data["data"];

      final user = dataMap["user"] ?? {};
      final settings = dataMap["referral_settings"] ?? {};
      final commissions = dataMap["commissions"] ?? {};

      // Debug: Print all available keys in settings
      print("=== DEBUG: referral_settings keys: ${settings.keys.toList()}");
      print("=== DEBUG: commissions keys: ${commissions.keys.toList()}");
      print("=== DEBUG: settings content: $settings");

      final level1 = commissions["level_1"] ?? {};
      final level2 = commissions["level_2"] ?? {};

      final userInfo = {
        "referral_code": user["referral_code"] ?? "E48fsdsds53",
      };

      // Helper function to get percentage from settings with multiple possible keys
      double _getSettingPercentage(
        Map<String, dynamic>? settings,
        String level,
      ) {
        if (settings == null) return 0.0;

        // Try multiple possible key names
        final possibleKeys = [
          "${level}_percentage",
          "${level}_commission",
          "${level}_rate",
          "commission_${level}",
          "rate_${level}",
          "percentage_${level}",
          "level_${level}_percentage",
        ];

        for (final key in possibleKeys) {
          if (settings.containsKey(key) && settings[key] != null) {
            final value = settings[key];
            if (value is num) return value.toDouble();
            if (value is String) {
              final parsed = double.tryParse(value);
              if (parsed != null) return parsed;
            }
          }
        }
        return 0.0;
      }

      final level1Percentage = _getSettingPercentage(settings, "level_1");
      final level2Percentage = _getSettingPercentage(settings, "level_2");

      final commissionInfo = {
        "total_earned": commissions["total_earned"] ?? 0,

        "level_1": {
          "earned": level1["earned"] ?? 0,
          "count": level1["count"] ?? 0,
          "percentage": level1Percentage > 0 ? level1Percentage : 20.0,
        },

        "level_2": {
          "earned": level2["earned"] ?? 0,
          "count": level2["count"] ?? 0,
          "percentage": level2Percentage > 0 ? level2Percentage : 10.0,
        },
      };

      print("Final user info: $userInfo");
      print("Final commission info: $commissionInfo");

      setState(() {
        userData = userInfo;
        referralData = commissionInfo;

        loading = false;
        errorMessage = null;
      });
    } else {
      _createDefaultReferralData();
    }
  }

  void _createDefaultReferralData() {
    print("Creating default referral data");

    setState(() {
      userData = {"referral_code": "E48fsdsds53"};

      referralData = {
        "total_earned": 0,
        "level_1": {"earned": 0, "count": 0, "percentage": 20},
        "level_2": {"earned": 0, "count": 0, "percentage": 10},
      };

      loading = false;
      errorMessage = null;
    });
  }

  // Get referral code with safe fallback
  String get referralCode {
    if (userData != null && userData!["referral_code"] != null) {
      return userData!["referral_code"].toString();
    }
    return "E48fsdsds53";
  }

  // Get total earned with safe fallback
  double get totalEarned {
    if (referralData != null && referralData!["total_earned"] != null) {
      return _parseDouble(referralData!["total_earned"]);
    }
    return 0.0;
  }

  // Get level 1 data
  Map<String, dynamic> get level1Data {
    if (referralData != null && referralData!["level_1"] != null) {
      return Map<String, dynamic>.from(referralData!["level_1"]);
    }
    return {"earned": 0.0, "count": 0, "percentage": 20};
  }

  // Get level 2 data
  Map<String, dynamic> get level2Data {
    if (referralData != null && referralData!["level_2"] != null) {
      return Map<String, dynamic>.from(referralData!["level_2"]);
    }
    return {"earned": 0.0, "count": 0, "percentage": 10};
  }

  // Parse double safely
  double _parseDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? defaultValue;
    }
    if (value is num) return value.toDouble();
    return defaultValue;
  }

  // Parse int safely
  int _parseInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value) ?? defaultValue;
    }
    if (value is num) return value.toInt();
    return defaultValue;
  }

  // Share function
  void _shareReferralCode() async {
    final String code = referralCode;
    final String shareMessage =
        "Join me on GCC and start earning! 🎉\n\n"
        "Use my referral code: $code\n\n"
        "Download the app now: https://kittycash.co.in/Kitty_Cash.apk\n"
        "Don't miss out on this amazing opportunity! 💰";

    try {
      await Share.share(shareMessage);
    } catch (e) {
      print("Share error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to share. Please try again."),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading state
    if (loading) {
      return Scaffold(
        backgroundColor: const Color(0xffF6F7FB),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Show error or no data state
    if (errorMessage != null) {
      return Scaffold(
        backgroundColor: const Color(0xffF6F7FB),
        appBar: AppBar(
          elevation: 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xff1E88E5), Color(0xff42A5F5)],
              ),
            ),
          ),
          title: const Text(
            "Referrals",
            style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
          ),
        ),
        body: _buildErrorWidget(),
      );
    }

    // Use helper methods for type-safe conversions
    final double total = totalEarned;
    final double level1Earned = _parseDouble(level1Data["earned"]);
    final int level1Count = _parseInt(level1Data["count"], defaultValue: 0);
    final double level1Percentage = _parseDouble(
      level1Data["percentage"],
      defaultValue: 20,
    );

    final double level2Earned = _parseDouble(level2Data["earned"]);
    final int level2Count = _parseInt(level2Data["count"], defaultValue: 0);
    final double level2Percentage = _parseDouble(
      level2Data["percentage"],
      defaultValue: 10,
    );

    return Scaffold(
      backgroundColor: const Color(0xffF6F7FB),

      /// 🔹 BODY
      body: Column(
        children: [
          const CommonAppBar(title: "Referrals"),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// 🔹 REFERRAL CODE CARD
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Your Referral Code",
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  referralCode,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _shareReferralCode,
                              icon: const Icon(
                                Icons.share,
                                size: 18,
                                color: Colors.white,
                              ),
                              label: const Text(
                                "Share",
                                style: TextStyle(color: Colors.white),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// 🔹 REFERRAL EARNINGS HEADER
                  Row(
                    children: const [
                      Icon(Icons.card_giftcard, size: 18, color: Colors.blue),
                      SizedBox(width: 6),
                      Text(
                        "Referral Earnings",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// 🔹 PERCENTAGE CHIPS
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: const Text(
                            "2-Level System",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Text(
                            "Level 1 : ${level1Percentage.toStringAsFixed(0)}%",
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Text(
                            "Level 2 : ${level2Percentage.toStringAsFixed(0)}%",
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.orange.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  /// 🔹 TOTAL EARNED CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xffFFA726), Color(0xffFB8C00)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Total Earned",
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "₹ ${total.toStringAsFixed(2)}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  /// 🔹 LEVEL CARDS
                  Row(
                    children: [
                      Expanded(
                        child: _levelCard(
                          title: "Level 1",
                          percentage: level1Percentage,
                          amount: level1Earned,
                          count: level1Count,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _levelCard(
                          title: "Level 2",
                          percentage: level2Percentage,
                          amount: level2Earned,
                          count: level2Count,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  /// 🔹 HOW IT WORKS BUTTON
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HowItWorksScreen(
                              level1Percentage: level1Percentage,
                              level2Percentage: level2Percentage,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: const Text(
                        "How it works?",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 🔹 COMMON CARD DECORATION
BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

/// 🔹 LEVEL CARD WIDGET
Widget _levelCard({
  required String title,
  required double percentage,
  required double amount,
  required int count,
  required Color color,
}) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.1),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: color,
                fontSize: 16,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "${percentage.toStringAsFixed(0)}%",
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          "₹ ${amount.toStringAsFixed(2)}",
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.people_outline, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 4),
            Text(
              "$count Referrals",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
      ],
    ),
  );
}

/// 🔹 ERROR WIDGET
Widget _buildErrorWidget() {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.card_giftcard,
              size: 64,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "No Referral Data",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            "Start referring friends to earn commissions!\nYour referral code will appear here.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              // Retry loading data
              // loadReferralData();
            },
            icon: const Icon(Icons.refresh),
            label: const Text("Retry"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    ),
  );
}
