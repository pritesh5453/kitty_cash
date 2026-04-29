import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:kitty_cash/Auth/Login/forget_password/create_password.dart';
import 'package:kitty_cash/services/password_reset.dart';

class EnterCodeScreen extends StatefulWidget {
  final String email;
  final String sessionId;

  const EnterCodeScreen({
    super.key,
    required this.email,
    required this.sessionId,
    required String otp,
  });

  @override
  State<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends State<EnterCodeScreen> {
  final List<TextEditingController> otpControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );

  final List<FocusNode> otpFocusNodes = List.generate(
    6,
    (index) => FocusNode(),
  );

  final ForgotPasswordService _service = ForgotPasswordService();
  bool isLoading = false;
  int _secondsRemaining = 30;
  bool _canResend = false;
  Timer? _timer;
  String? _errorMessage;
  int _attemptCount = 0;
  late String _currentSessionId; // Store session ID in state

  @override
  void initState() {
    super.initState();
    _currentSessionId = widget.sessionId; // Initialize from widget parameter
    _startTimer();
  }

  void _startTimer() {
    _canResend = false;
    _secondsRemaining = 30;

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        setState(() {
          _canResend = true;
        });
        timer.cancel();
      }
    });
  }

  String getOtp() {
    return otpControllers.map((e) => e.text).join();
  }

  void _clearOtpFields() {
    for (var controller in otpControllers) {
      controller.clear();
    }
    // Reset attempt count when clearing
    _attemptCount = 0;

    // Focus on first field after clearing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(otpFocusNodes[0]);
    });
  }

  Future<void> verifyOtp() async {
    String otp = getOtp();

    if (otp.length != 6) {
      _showErrorSnackBar("Please enter complete 6-digit OTP");
      return;
    }

    setState(() {
      isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _service.verifyOtp(
        email: widget.email,
        sessionId:
            _currentSessionId, // Use state variable instead of widget.sessionId
        otp: otp,
      );

      print("VERIFY OTP RESPONSE: $response");
      print("RESPONSE TYPE: ${response.runtimeType}");
      print("RESPONSE KEYS: ${response.keys}");

      // Handle 2factor.in API specific errors
      if (response.containsKey("exception")) {
        _attemptCount++;

        String errorMessage = response["message"] ?? "";
        print("EXCEPTION MESSAGE: $errorMessage");

        // Check for specific 2factor.in error codes
        if (errorMessage.contains("400 Bad Request")) {
          if (errorMessage.contains("OTP Expired")) {
            _showErrorSnackBar(
              "OTP has expired. Please request a new one.",
              action: SnackBarAction(label: 'Resend', onPressed: resendOtp),
            );
            setState(() {
              _errorMessage = "OTP expired. Request new OTP.";
            });
          } else if (errorMessage.contains("Invalid OTP")) {
            _showErrorSnackBar("Invalid OTP. Please check and try again.");
            setState(() {
              _errorMessage = "Invalid OTP. $_attemptCount/3 attempts";
            });

            // Auto-clear invalid OTP
            _clearOtpFields();

            // Block after 3 attempts
            if (_attemptCount >= 3) {
              _showErrorSnackBar(
                "Too many invalid attempts. Please request new OTP.",
                action: SnackBarAction(label: 'Resend', onPressed: resendOtp),
                duration: const Duration(seconds: 5),
              );
            }
          } else {
            // Generic 400 error
            _showErrorSnackBar(
              "Verification failed. Please try again or request new OTP.",
              action: SnackBarAction(label: 'Resend', onPressed: resendOtp),
            );
            _clearOtpFields();
          }
        } else if (errorMessage.contains("404")) {
          _showErrorSnackBar(
            "OTP service unavailable. Please try resending OTP.",
            action: SnackBarAction(label: 'Resend', onPressed: resendOtp),
          );
        } else if (errorMessage.contains("500")) {
          _showErrorSnackBar("Server error. Please try again later.");
        } else {
          _showErrorSnackBar("Verification failed. Please try again.");
          _clearOtpFields();
        }
      }
      // Check if response has status field (success case)
      else if (response.containsKey("status")) {
        if (response["status"] == true || response["status"] == "true") {
          // Success - navigate to create password
          _showSuccessSnackBar("OTP verified successfully!");

          // Small delay for snackbar to be seen
          await Future.delayed(const Duration(milliseconds: 500));

          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CreatePasswordScreen(
                  email: widget.email,
                  sessionId: widget.sessionId,
                  otp: otp,
                ),
              ),
            );
          }
        } else {
          // API returned status false
          String errorMsg = response["message"] ?? "Invalid OTP";
          _showErrorSnackBar(errorMsg);
          setState(() {
            _errorMessage = errorMsg;
          });
          _clearOtpFields();
        }
      } else {
        // Unexpected response format
        print("UNEXPECTED RESPONSE FORMAT: $response");
        _showErrorSnackBar("Unexpected error. Please try again.");
      }
    } catch (e) {
      print("VERIFY OTP ERROR: $e");
      print("ERROR TYPE: ${e.runtimeType}");
      _showErrorSnackBar("Connection error. Please check your internet.");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _showErrorSnackBar(
    String message, {
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: duration,
        action: action,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Resend OTP
  Future<void> resendOtp() async {
    if (!_canResend) {
      _showErrorSnackBar("Please wait for timer to expire");
      return;
    }

    setState(() {
      isLoading = true;
      _errorMessage = null;
      _attemptCount = 0; // Reset attempts on resend
    });

    try {
      print("RESENDING OTP TO: ${widget.email}");
      final response = await _service.sendOtp(widget.email);
      print("RESEND OTP RESPONSE: $response");

      if (response.containsKey("status") && response["status"] == true) {
        _showSuccessSnackBar("OTP sent successfully");
        _startTimer();
        _clearOtpFields();

        // Update session ID if returned
        if (response.containsKey("session_id")) {
          _currentSessionId = response["session_id"];
          print("UPDATED SESSION ID: $_currentSessionId");
        }
      } else {
        String errorMsg = response["message"] ?? "Failed to resend OTP";
        if (errorMsg.contains("400")) {
          errorMsg = "Unable to resend OTP. Please try again later.";
        } else if (errorMsg.contains("429")) {
          errorMsg = "Too many requests. Please wait and try again.";
        }
        _showErrorSnackBar(errorMsg);
      }
    } catch (e) {
      print("RESEND ERROR: $e");
      _showErrorSnackBar("Network error. Please try again.");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    for (var controller in otpControllers) {
      controller.dispose();
    }
    for (var node in otpFocusNodes) {
      node.dispose();
    }
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black54),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              /// OTP Verification Title
              const Text(
                "OTP Verification",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0A1B44),
                ),
              ),
              const SizedBox(height: 16),

              /// Description with email
              Text.rich(
                TextSpan(
                  text: "We sent a verification code to\n",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                  children: [
                    TextSpan(
                      text: widget.email,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0A1B44),
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),

              /// OTP Boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(6, (index) => _otpBox(index)),
              ),
              const SizedBox(height: 20),

              /// Error Message Display (if any)
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.red.shade400,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (_attemptCount >= 3)
                        TextButton(
                          onPressed: resendOtp,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(50, 30),
                          ),
                          child: const Text(
                            'Resend',
                            style: TextStyle(
                              color: Color(0xFF2F6BFF),
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),

              /// Timer and Resend
              if (!_canResend)
                Text(
                  "Resend in ${_secondsRemaining.toString().padLeft(2, '0')}s",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else
                GestureDetector(
                  onTap: isLoading ? null : resendOtp,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      "Resend OTP",
                      style: TextStyle(
                        fontSize: 14,
                        color: isLoading
                            ? Colors.grey.shade400
                            : const Color(0xFF2F6BFF),
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: isLoading
                            ? Colors.grey.shade400
                            : const Color(0xFF2F6BFF),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 30),

              /// Verify OTP Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (isLoading || _attemptCount >= 3)
                      ? null
                      : verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2F6BFF),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isLoading
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              "Verifying...",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          _attemptCount >= 3 ? "Request New OTP" : "Verify OTP",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _otpBox(int index) {
    return SizedBox(
      width: 45,
      height: 52,
      child: TextField(
        controller: otpControllers[index],
        focusNode: otpFocusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        autofocus: index == 0,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          counterText: "",
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF2F6BFF), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.red.shade400, width: 1),
          ),
        ),
        onChanged: (value) {
          // Clear error message when user starts typing
          if (_errorMessage != null) {
            setState(() {
              _errorMessage = null;
            });
          }

          if (value.isNotEmpty && index < 5) {
            FocusScope.of(context).requestFocus(otpFocusNodes[index + 1]);
          } else if (value.isEmpty && index > 0) {
            FocusScope.of(context).requestFocus(otpFocusNodes[index - 1]);
          }
        },
      ),
    );
  }
}
