import 'package:flutter/foundation.dart';

class ApiConstants {
  // Base URL
  static const String baseUrl = "https://kittycash.co.in/api";

  // Dashboard Endpoints
  static const String dashboardOverview = "/dashboard/overview";
  static const String dashboardProfile = "/dashboard/profile";
  static const String dashboardTransactions = "/dashboard/transactions";

  // Trading Endpoints
  static const String tradingBuy = "/trading/buy";
  static const String tradingSell = "/trading/sell";
  static const String tradingCoins = "/trading/coins";
  static const String tradingCoinHolding = "/trading/coin-holding";

  // Coins Endpoints
  static const String coinsPriceHistory = "/coins/{coinId}/price-history";
  static const String coinsDetails = "/coins/{coinId}";

  // Wallet Endpoints
  static const String walletOverview = "/wallet/overview";
  static const String walletWithdrawals = "/payments/withdrawals";
  static const String instantWithdrawalServiceCharge =
      "/instant-withdrawal-service-charge";

  // Banner Endpoints
  static const String banners = "/banners";

  // KYC Endpoints
  static const String kycDetails = "/kyc/details";
  static const String kycSubmit = "/kyc/submit";
  static const String kycAadhaarSave = "/kyc/aadhaar/save";
  static const String kycPanSave = "/kyc/pan/save";
  static const String kycBankVerify = "/kyc/bank/verify";
  static const String kycUpdateProfile = "/kyc/update-profile";

  // Notification Endpoints
  static const String notifications = "/notifications";

  // Profile Endpoints
  static const String profile = "/profile";

  // Auth Endpoints
  static const String login = "/login";
  static const String register = "/register";
  static const String logout = "/logout";
  static const String forgotPasswordSendOtp = "/forgot-password/send-otp";
  static const String forgotPasswordVerifyOtp = "/forgot-password/verify-otp";
  static const String forgotPasswordReset = "/forgot-password/reset";

  // Referral Endpoints
  static const String referral = "/referral";
  static const String referralHistory = "/referral/history";

  // Portfolio Endpoints
  static const String portfolioOverview = "/portfolio/overview";
  static const String portfolioCoins = "/portfolio/coins";

  // Utility method to build URL with parameters
  static String buildUrl(String endpoint, {Map<String, dynamic>? params}) {
    String url = baseUrl + endpoint;

    if (params != null && params.isNotEmpty) {
      // Replace path parameters like {coinId}
      params.forEach((key, value) {
        url = url.replaceAll('{$key}', value.toString());
      });

      // Add query parameters
      final queryParams = params.entries
          .where((entry) => !endpoint.contains('{${entry.key}}'))
          .map(
            (entry) =>
                '${Uri.encodeComponent(entry.key)}=${Uri.encodeComponent(entry.value.toString())}',
          )
          .join('&');

      if (queryParams.isNotEmpty) {
        url += '?$queryParams';
      }
    }

    return url;
  }

  // Utility method to get coin price history URL
  static String getCoinPriceHistoryUrl(int coinId, {int page = 1}) {
    return buildUrl(
      coinsPriceHistory,
      params: {'coinId': coinId, 'page': page},
    );
  }

  // Utility method to get coin details URL
  static String getCoinDetailsUrl(int coinId) {
    return buildUrl(coinsDetails, params: {'coinId': coinId});
  }

  // Utility method to get trading coin URL
  static String getTradingCoinUrl(int coinId) {
    return buildUrl(tradingCoins, params: {'coinId': coinId});
  }
}
