import 'package:flutter/material.dart';
import 'package:kitty_cash/Auth/Login/forget_password/otp_screen.dart';
import 'package:kitty_cash/services/password_reset.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final emailController = TextEditingController();
  bool isLoading = false;
  bool _hasNavigated = false; // Prevent double navigation

  Future<void> _sendOtpToEmail() async {
    // Prevent multiple calls
    if (isLoading || _hasNavigated) {
      return;
    }

    if (emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter email")));
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final service = ForgotPasswordService();
      final response = await service.sendOtp(emailController.text.trim());

      if (response["status"] == true) {
        final sessionId = response["session_id"];

        // Mark as navigated to prevent double navigation
        _hasNavigated = true;

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EnterCodeScreen(
              email: emailController.text.trim(),
              sessionId: sessionId,
              otp: '',
            ),
          ),
        ).then((_) {
          // Reset flag when returning from OTP screen
          if (mounted) {
            setState(() {
              _hasNavigated = false;
            });
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response["message"] ?? "Failed")),
        );
      }
    } catch (e) {
      print("ERROR: $e");

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Something went wrong")));
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.pop(context),
              ),

              const SizedBox(height: 10),

              _stepIndicator(activeStep: 1),

              const SizedBox(height: 30),

              const Text(
                "Password reset",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0A1B44),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Please enter your registered email address to reset your password",
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),

              const SizedBox(height: 24),

              /// EMAIL FIELD
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: "Email address",
                  prefixIcon: const Icon(Icons.mail_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              /// CONTINUE BUTTON
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _sendOtpToEmail,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2F6BFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Continue",
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ),

              const SizedBox(height: 30),

              // const Text(
              //   "By registering you accept our Terms & Conditions and Privacy Policy. "
              //   "Your data will be security encrypted with TLS",
              //   textAlign: TextAlign.center,
              //   style: TextStyle(fontSize: 11, color: Colors.black54),
              // ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Row _stepIndicator({required int activeStep}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = index + 1 == activeStep;

        return Row(
          children: [
            CircleAvatar(
              radius: 10,
              backgroundColor: isActive
                  ? const Color(0xFF2F6BFF)
                  : Colors.grey.shade300,
              child: Text(
                "${index + 1}",
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ),
            if (index != 2)
              Container(width: 30, height: 2, color: Colors.grey.shade300),
          ],
        );
      }),
    );
  }
}
