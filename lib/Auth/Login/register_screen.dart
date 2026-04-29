import 'package:flutter/material.dart';
import 'package:kitty_cash/Auth/Login/Otp_Page.dart';
import 'package:kitty_cash/Auth/Login/login_screen.dart';
import 'package:kitty_cash/services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool isLoading = false;
  bool isPasswordFocused = false;
  bool isConfirmPasswordFocused = false;

  // Validation states
  bool hasMinLength = false;
  bool hasUppercase = false;
  bool hasLowercase = false;
  bool hasNumber = false;
  bool hasSpecialChar = false;
  bool passwordsMatch = true;

  // Track if fields have been touched
  bool _nameTouched = false;
  bool _mobileTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _confirmPasswordTouched = false;
  bool _dobTouched = false;

  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final dobController = TextEditingController();
  final referralController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _animationController.forward();

    _passwordFocusNode.addListener(() {
      setState(() {
        isPasswordFocused = _passwordFocusNode.hasFocus;
      });
    });

    _confirmPasswordFocusNode.addListener(() {
      setState(() {
        isConfirmPasswordFocused = _confirmPasswordFocusNode.hasFocus;
      });
    });

    // Add listeners for real-time password validation
    passwordController.addListener(_validatePassword);
    confirmPasswordController.addListener(_checkPasswordsMatch);
  }

  void _validatePassword() {
    String password = passwordController.text;
    setState(() {
      hasMinLength = password.length >= 8;
      hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
      hasLowercase = RegExp(r'[a-z]').hasMatch(password);
      hasNumber = RegExp(r'[0-9]').hasMatch(password);
      hasSpecialChar = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password);
    });
    _checkPasswordsMatch();
  }

  void _checkPasswordsMatch() {
    setState(() {
      passwordsMatch =
          passwordController.text == confirmPasswordController.text ||
          confirmPasswordController.text.isEmpty;
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    emailController.dispose();
    passwordController.removeListener(_validatePassword);
    passwordController.dispose();
    confirmPasswordController.removeListener(_checkPasswordsMatch);
    confirmPasswordController.dispose();
    dobController.dispose();
    referralController.dispose();
    _animationController.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  // 👤 Name validation function
  String? validateName(String? name) {
    if (name == null || name.isEmpty) {
      return "Name is required";
    }
    if (name.length < 3) {
      return "Name must be at least 3 characters";
    }
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(name)) {
      return "Name can only contain letters and spaces";
    }
    return null;
  }

  // 📱 Mobile number validation function
  String? validateMobile(String? mobile) {
    if (mobile == null || mobile.isEmpty) {
      return "Mobile number is required";
    }
    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
      return "Please enter a valid 10-digit mobile number";
    }
    return null;
  }

  // 📧 Email validation function
  String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return "Email is required";
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      return "Please enter a valid email address";
    }
    return null;
  }

  // 📅 Date validation function

  // 🔐 Strong password validation function
  String? validateStrongPassword(String? password) {
    if (password == null || password.isEmpty) {
      return "Password is required";
    }
    if (password.length < 8) {
      return "Password must be at least 8 characters long";
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return "Password must contain at least one uppercase letter";
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return "Password must contain at least one lowercase letter";
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return "Password must contain at least one number";
    }
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) {
      return "Password must contain at least one special character";
    }
    return null;
  }

  // 📅 Date picker function
  Future<void> _selectDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(
        const Duration(days: 6570),
      ), // ~18 years ago
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(
        const Duration(days: 6570),
      ), // Max 18 years old
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2F6BFF),
              onPrimary: Colors.white,
              onSurface: Color(0xFF0A1B44),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF2F6BFF),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      String formattedDate =
          "${pickedDate.day.toString().padLeft(2, '0')}-"
          "${pickedDate.month.toString().padLeft(2, '0')}-"
          "${pickedDate.year}";

      setState(() {
        dobController.text = formattedDate;
        _dobTouched = true;
      });
    }
  }

  // ✅ Validate all fields before registration
  bool validateAllFields() {
    // Validate Name
    String? nameError = validateName(nameController.text);
    if (nameError != null) {
      _showErrorSnackBar(nameError);
      return false;
    }

    // Validate Mobile
    String? mobileError = validateMobile(mobileController.text);
    if (mobileError != null) {
      _showErrorSnackBar(mobileError);
      return false;
    }

    // Validate Email
    String? emailError = validateEmail(emailController.text);
    if (emailError != null) {
      _showErrorSnackBar(emailError);
      return false;
    }

    // Validate Password
    String? passwordError = validateStrongPassword(passwordController.text);
    if (passwordError != null) {
      _showErrorSnackBar(passwordError);
      return false;
    }

    // Validate Confirm Password
    if (passwordController.text != confirmPasswordController.text) {
      _showErrorSnackBar("Passwords do not match");
      return false;
    }

    return true;
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.red.shade400,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> registerUser() async {
    // First validate all fields
    if (!validateAllFields()) {
      return;
    }

    setState(() => isLoading = true);

    final response = await AuthService().register(
      name: nameController.text.trim(),
      mobile: mobileController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
      confirmPassword: confirmPasswordController.text.trim(),
      dob: dobController.text.trim(),
      referral: referralController.text.trim(),
    );

    setState(() => isLoading = false);

    if (response["status"] == true) {
      final sessionId = response["data"]["session_id"];

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpRegisterPage(
            email: emailController.text.trim(),
            mobile: mobileController.text.trim(),
            sessionId: sessionId,
            name: nameController.text.trim(),
            password: passwordController.text.trim(),
            confirmPassword: confirmPasswordController.text.trim(),
            dob: dobController.text.trim(),
            referral: referralController.text.trim(),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response["message"]),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade400,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.blue.shade50.withOpacity(0.5),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Custom App Bar with Back Button
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.shade300,
                                blurRadius: 8,
                                offset: const Offset(2, 2),
                              ),
                              const BoxShadow(
                                color: Colors.white,
                                blurRadius: 8,
                                offset: Offset(-2, -2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: Color(0xFF2F6BFF),
                            ),
                            onPressed: () {
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              } else {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Main Title
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Create Account",
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0A1B44),
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Join us to start your journey",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Form Fields
                    _buildModernField(
                      hint: "Full Name",
                      controller: nameController,
                      icon: Icons.person_outline_rounded,
                      validator: validateName,
                      onChanged: () => setState(() => _nameTouched = true),
                    ),
                    const SizedBox(height: 16),

                    _buildModernField(
                      hint: "Mobile Number",
                      controller: mobileController,
                      icon: Icons.phone_android_rounded,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      validator: validateMobile,
                      onChanged: () => setState(() => _mobileTouched = true),
                    ),
                    const SizedBox(height: 16),

                    _buildModernField(
                      hint: "Email Address",
                      controller: emailController,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: validateEmail,
                      onChanged: () => setState(() => _emailTouched = true),
                    ),
                    const SizedBox(height: 16),

                    // Password Field with strength indicator
                    _buildModernPasswordField(
                      hint: "Create Password",
                      controller: passwordController,
                      obscure: obscurePassword,
                      toggle: () =>
                          setState(() => obscurePassword = !obscurePassword),
                      focusNode: _passwordFocusNode,
                      isFocused: isPasswordFocused,
                      onChanged: () => setState(() => _passwordTouched = true),
                    ),

                    // Password strength indicator
                    if (passwordController.text.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildPasswordStrengthIndicator(),
                    ],

                    const SizedBox(height: 16),

                    _buildModernPasswordField(
                      hint: "Confirm Password",
                      controller: confirmPasswordController,
                      obscure: obscureConfirmPassword,
                      toggle: () => setState(
                        () => obscureConfirmPassword = !obscureConfirmPassword,
                      ),
                      focusNode: _confirmPasswordFocusNode,
                      isFocused: isConfirmPasswordFocused,
                      onChanged: () =>
                          setState(() => _confirmPasswordTouched = true),
                    ),

                    // Password match indicator
                    if (confirmPasswordController.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildPasswordMatchIndicator(),
                    ],

                    const SizedBox(height: 16),

                    _buildModernField(
                      hint: "Referral Code (Optional)",
                      controller: referralController,
                      icon: Icons.card_giftcard_outlined,
                    ),

                    const SizedBox(height: 24),

                    // Register Button
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: width,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2F6BFF), Color(0xFF5C8EFF)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2F6BFF).withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: isLoading ? null : registerUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Create Account",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Terms and Conditions
                    Center(
                      child: Text.rich(
                        TextSpan(
                          text: "By registering, you agree to our ",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          children: [
                            TextSpan(
                              text: "Terms of Service",
                              style: TextStyle(
                                color: const Color(0xFF2F6BFF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(text: " and "),
                            TextSpan(
                              text: "Privacy Policy",
                              style: TextStyle(
                                color: const Color(0xFF2F6BFF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    int strength = 0;
    if (hasMinLength) strength++;
    if (hasUppercase) strength++;
    if (hasLowercase) strength++;
    if (hasNumber) strength++;
    if (hasSpecialChar) strength++;

    Color getColor() {
      if (strength <= 2) return Colors.red;
      if (strength <= 4) return Colors.orange;
      return Colors.green;
    }

    String getStrengthText() {
      if (strength <= 2) return "Weak";
      if (strength <= 4) return "Medium";
      return "Strong";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: strength / 5,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(getColor()),
                  minHeight: 6,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              getStrengthText(),
              style: TextStyle(
                color: getColor(),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _buildRequirementChip("8+ characters", hasMinLength),
            _buildRequirementChip("Uppercase", hasUppercase),
            _buildRequirementChip("Lowercase", hasLowercase),
            _buildRequirementChip("Number", hasNumber),
            _buildRequirementChip("Special", hasSpecialChar),
          ],
        ),
      ],
    );
  }

  Widget _buildRequirementChip(String text, bool isMet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isMet ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMet ? Colors.green.shade200 : Colors.grey.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.circle_outlined,
            size: 12,
            color: isMet ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              color: isMet ? Colors.green.shade700 : Colors.grey.shade600,
              fontWeight: isMet ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordMatchIndicator() {
    if (confirmPasswordController.text.isEmpty) return const SizedBox();

    return Row(
      children: [
        Icon(
          passwordsMatch ? Icons.check_circle : Icons.error,
          size: 16,
          color: passwordsMatch ? Colors.green : Colors.red,
        ),
        const SizedBox(width: 8),
        Text(
          passwordsMatch ? "Passwords match" : "Passwords do not match",
          style: TextStyle(
            color: passwordsMatch ? Colors.green : Colors.red,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildModernField({
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLength,
    String? Function(String?)? validator,
    VoidCallback? onChanged,
    bool touched = true,
  }) {
    String? errorText;
    if (validator != null && touched && controller.text.isNotEmpty) {
      errorText = validator(controller.text);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade200,
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLength: maxLength,
            onChanged: (value) {
              if (onChanged != null) {
                onChanged();
              }
            },
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              counterText: maxLength != null ? "" : null,
              errorText: errorText,
              errorStyle: const TextStyle(fontSize: 10),
              prefixIcon: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2F6BFF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF2F6BFF), size: 20),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Color(0xFF2F6BFF),
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernPasswordField({
    required String hint,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback toggle,
    required FocusNode focusNode,
    required bool isFocused,
    VoidCallback? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        focusNode: focusNode,
        onChanged: (value) {
          if (onChanged != null) {
            onChanged();
          }
        },
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2F6BFF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: Color(0xFF2F6BFF),
              size: 20,
            ),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: isFocused ? const Color(0xFF2F6BFF) : Colors.grey,
              size: 20,
            ),
            onPressed: toggle,
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF2F6BFF), width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
