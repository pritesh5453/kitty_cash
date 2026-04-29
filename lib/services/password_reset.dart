import 'dart:convert';
import 'package:http/http.dart' as http;

class ForgotPasswordService {
  /// SEND OTP
  Future<Map<String, dynamic>> sendOtp(String email) async {
    final response = await http.post(
      Uri.parse("https://kittycash.co.in/api/forgot-password/send-otp"),
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"email": email}),
    );

    print("SEND OTP RESPONSE: ${response.body}");

    return jsonDecode(response.body);
  }

  /// VERIFY OTP
  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String sessionId,
    required String otp,
  }) async {
    final response = await http.post(
      Uri.parse("https://kittycash.co.in/api/forgot-password/verify-otp"),
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"email": email, "session_id": sessionId, "otp": otp}),
    );

    print("VERIFY OTP RESPONSE: ${response.body}");

    return jsonDecode(response.body);
  }
}

/// RESET PASSWORD
Future<Map<String, dynamic>> resetPasswordApi({
  required String email,
  required String sessionId,
  required String otp,
  required String newPassword,
  required String newPasswordConfirmation,
}) async {
  final response = await http.post(
    Uri.parse("https://kittycash.co.in/api/forgot-password/reset"),
    headers: {"Accept": "application/json", "Content-Type": "application/json"},
    body: jsonEncode({
      "email": email,
      "session_id": sessionId,
      "otp": otp,
      "new_password": newPassword,
      "new_password_confirmation": newPasswordConfirmation,
    }),
  );

  print("RESET PASSWORD RESPONSE: ${response.body}");

  return jsonDecode(response.body);
}
