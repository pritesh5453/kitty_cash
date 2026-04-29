import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kitty_cash/services/auth_service.dart';
import 'package:kitty_cash/util/enum.dart';
import 'package:kitty_cash/util/main_home_screen.dart';

class OtpRegisterPage extends StatefulWidget {
  final String email;
  final String mobile;
  final String sessionId;
  final String name;
  final String password;
  final String confirmPassword;
  final String dob;
  final String referral;

  const OtpRegisterPage({
    super.key,
    required this.email,
    required this.mobile,
    required this.sessionId,
    required this.name,
    required this.password,
    required this.confirmPassword,
    required this.dob,
    required this.referral,
  });

  @override
  State<OtpRegisterPage> createState() => _OtpRegisterPageState();
}

class _OtpRegisterPageState extends State<OtpRegisterPage>
    with TickerProviderStateMixin {
  final List<TextEditingController> otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());

  bool loading = false;
  int resendSeconds = 30;
  bool canResend = false;
  Timer? _timer;
  late String _sessionId;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _sessionId = widget.sessionId;

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _animationController.forward();
    startResendTimer();
  }

  @override
  void dispose() {
    for (var c in otpControllers) {
      c.dispose();
    }
    for (var f in focusNodes) {
      f.dispose();
    }
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  // ⏱ Resend timer
  void startResendTimer() {
    _timer?.cancel();
    resendSeconds = 30;
    canResend = false;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSeconds == 0) {
        setState(() => canResend = true);
        timer.cancel();
      } else {
        setState(() => resendSeconds--);
      }
    });
  }

  // 🔐 OTP verify
  Future<void> verifyOtp() async {
    String otp = otpControllers.map((e) => e.text).join();

    if (otp.length != 6) {
      _showErrorDialog("Please enter a valid 6-digit OTP");
      return;
    }

    setState(() => loading = true);

    final res = await AuthService().verifyOtp(
      sessionId: _sessionId,
      otp: otp,
      email: widget.email,
    );

    setState(() => loading = false);

    if (res["status"] == true) {
      _showSnackbar("OTP verified successfully!", false);
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        // Navigate to MainHomeScreen (with bottom navigation)
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const MainHomeScreen(initialTab: BottomTab.home),
          ),
          (route) => false,
        );
      }
    } else {
      _showErrorDialog(_getReadableError(res["message"]));
    }
  }

  // 🔁 Resend OTP
  Future<void> resendOtp() async {
    if (_sessionId.isEmpty) {
      _showErrorDialog("Session expired. Please start again.");
      return;
    }

    setState(() => loading = true);

    final res = await AuthService().resendOtp(
      email: widget.email,
      mobile: widget.mobile,
      sessionId: _sessionId,
    );

    setState(() => loading = false);

    if (res["status"] == true) {
      // Update session ID if new one is returned
      if (res["data"]?["session_id"] != null) {
        _sessionId = res["data"]["session_id"];
      }
      startResendTimer();

      for (var c in otpControllers) {
        c.clear();
      }

      FocusScope.of(context).requestFocus(focusNodes[0]);

      _showSnackbar("OTP resent successfully!", false);
    } else {
      _showErrorDialog(_getReadableError(res["message"]));
    }
  }

  // 🧠 Sanitize backend error
  String _getReadableError(String message) {
    final m = message.toLowerCase();

    if (m.contains("otp")) {
      return "Invalid OTP. Please try again.";
    }

    if (m.contains("400") ||
        m.contains("bad request") ||
        m.contains("file_get_contents") ||
        m.contains("failed to open stream")) {
      return "Something went wrong while verifying OTP. Please try again.";
    }

    return "Verification failed. Please try again.";
  }

  // ✅ Success snackbar
  void _showSnackbar(String msg, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade400 : Colors.green.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  // ❌ Error popup
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              const Text(
                "Invalid OTP",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0A1B44),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2F6BFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "OK",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔙 Header
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: Color(0xFF2F6BFF),
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        "OTP Verification",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0A1B44),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // 📱 Info
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          "We sent a verification code to",
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.mobile,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2F6BFF),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // 🔢 OTP boxes
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      return Container(
                        width: 48,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: focusNodes[index].hasFocus
                                ? const Color(0xFF2F6BFF)
                                : Colors.grey.shade300,
                            width: 1.5,
                          ),
                        ),
                        child: TextField(
                          controller: otpControllers[index],
                          focusNode: focusNodes[index],
                          maxLength: 1,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            counterText: "",
                            border: InputBorder.none,
                          ),
                          onChanged: (v) {
                            if (v.isNotEmpty && index < 5) {
                              FocusScope.of(
                                context,
                              ).requestFocus(focusNodes[index + 1]);
                            } else if (v.isEmpty && index > 0) {
                              FocusScope.of(
                                context,
                              ).requestFocus(focusNodes[index - 1]);
                            }
                          },
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 30),

                  // ⏱ Resend
                  Center(
                    child: GestureDetector(
                      onTap: canResend ? resendOtp : null,
                      child: Text(
                        canResend
                            ? "Resend OTP"
                            : "Resend in 00:$resendSeconds",
                        style: TextStyle(
                          color: canResend
                              ? const Color(0xFF2F6BFF)
                              : Colors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // ✅ Verify
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: loading ? null : verifyOtp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2F6BFF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Verify OTP",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
