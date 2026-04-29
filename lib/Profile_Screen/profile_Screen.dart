import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:kitty_cash/Auth/Login/forget_password/create_password.dart';
import 'package:kitty_cash/Auth/Login/forget_password/password_reset.dart';
import 'package:kitty_cash/Auth/Login/login_screen.dart';
import 'package:kitty_cash/Profile_Screen/edit_profile_screen.dart';
import 'package:kitty_cash/Profile_Screen/kyc_screen.dart';
import 'package:kitty_cash/Profile_Screen/terms_n_cond.dart';
import 'package:kitty_cash/Refferal_screen/ReferralScreen.dart';
import '../util/globalDio.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, Object? profile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? profile;
  bool loading = true;

  final Dio dio = ApiService.dio;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final response = await dio.get(
        "https://kittycash.co.in/api/dashboard/profile",
      );

      if (response.statusCode == 200 && response.data["success"] == true) {
        setState(() {
          profile = response.data["data"];
          loading = false;
        });
      } else {
        setState(() => loading = false);
      }
    } on DioException catch (e) {
      setState(() => loading = false);
    } catch (e) {
      setState(() => loading = false);
    }
  }

  Future<void> logoutUser() async {
    try {
      final response = await dio.post("https://kittycash.co.in/api/logout");
      if (response.statusCode == 200 && response.data["status"] == true) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } on DioException catch (e) {
      // handled by interceptor
    } catch (e) {
      print("Logout Error: $e");
    }
  }

  void showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await logoutUser();
            },
            child: const Text("Logout"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildProfileHeader(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _buildMenuCard(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileHeader() {
    Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: const Icon(
        Icons.person_rounded,
        size: 60,
        color: Color(0xFF2962FF),
      ),
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E88FF), Color(0xFF2962FF)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.person,
                size: 90,
                color: Color.fromARGB(255, 247, 247, 248),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              profile?["name"] ?? "User Name",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              profile?["email"] ?? "email@example.com",
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              "Customer Code: ${profile?["id"] ?? ""}",
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        EditProfileScreen(name: profile?["name"]),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white),
                foregroundColor: Colors.white,
              ),
              child: const Text("Edit Profile"),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            _menuItem(
              icon: Icons.verified_user,
              title: "KYC Verification",
              color: Colors.blue,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KycScreen()),
              ),
            ),
            _menuItem(
              icon: Icons.campaign,
              title: "Refer & Earn",
              color: Colors.purple,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReferralScreen()),
              ),
            ),
            _menuItem(
              icon: Icons.lock,
              title: "Change Password",
              color: Colors.orange,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PasswordResetScreen(),
                ),
              ),
            ),
            _menuItem(
              icon: Icons.description,
              title: "Terms and Conditions",
              color: Colors.teal,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TermsScreen()),
                );
              },
            ),
            const Divider(thickness: 1, height: 20, indent: 60),
            _menuItem(
              icon: Icons.logout,
              title: "Logout",
              color: Colors.red,
              onTap: showLogoutDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
