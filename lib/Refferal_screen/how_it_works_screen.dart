import 'package:flutter/material.dart';
import 'package:kitty_cash/util/commanappbar.dart';

class HowItWorksScreen extends StatelessWidget {
  final double level1Percentage;
  final double level2Percentage;

  const HowItWorksScreen({
    super.key,
    required this.level1Percentage,
    required this.level2Percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const CommonAppBar(title: "How it works"),
            const SizedBox(height: 20),
            _level1Card(),
            const SizedBox(height: 20),
            _level2Card(),
            const SizedBox(height: 20),
            _earningSummary(),
            const SizedBox(height: 20), // Add some bottom padding
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // LEVEL 1 CARD
  Widget _level1Card() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB9DCF5), Color(0xFFD8ECFA)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.person_add,
            color: Colors.blue,
            level: "Level 1",
            title: "Direct Referral",
          ),
          const SizedBox(height: 20),
          _tickText("You refer a friend using your referral code"),
          _tickText("Your friend invests in the app"),
          _tickText(
            "You earn ${level1Percentage.toStringAsFixed(0)}% of the service charge paid by your friend",
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // LEVEL 2 CARD
  Widget _level2Card() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCFEAD3), Color(0xFFE6F6EA)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.groups,
            color: const Color(0xFF34A853),
            level: "Level 2",
            title: "Indirect Referral",
          ),
          const SizedBox(height: 20),
          _tickText("Your friend refers another friend"),
          _tickText("That second friend invests in the app"),
          _tickText(
            "Your direct friend earns ${level1Percentage.toStringAsFixed(0)}% from the service charge",
          ),
          _tickText(
            "You earn ${level2Percentage.toStringAsFixed(0)}% from the second friend’s service charge",
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  Widget _cardHeader({
    required IconData icon,
    required Color color,
    required String level,
    required String title,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: color,
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              level,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ],
    );
  }

  // --------------------------------------------------
  // TICK TEXT
  Widget _tickText(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF34A853), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SUMMARY
  Widget _earningSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBFDFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Earning Summary",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.blueAccent,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "• Earn ${level1Percentage.toStringAsFixed(0)}% from your direct referrals\n"
            "• Earn ${level2Percentage.toStringAsFixed(0)}% from indirect (Level 2) referrals\n"
            "• Your network keeps earning as it grows",
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
