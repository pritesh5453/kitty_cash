import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kitty_cash/Main/Dashboard/Dashboard.dart';
import 'package:kitty_cash/Profile_Screen/profile_Screen.dart';
import 'package:kitty_cash/Refferal_screen/ReferralScreen.dart';
import 'package:kitty_cash/order_Screen/orders_screen.dart';
import 'package:kitty_cash/portfolio/portfolio_Screen.dart';
import 'package:kitty_cash/util/enum.dart';

class MainHomeScreen extends ConsumerStatefulWidget {
  final BottomTab initialTab;

  const MainHomeScreen({super.key, required this.initialTab});

  @override
  ConsumerState<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends ConsumerState<MainHomeScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(bottomTabProvider.notifier).state = widget.initialTab;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedTab = ref.watch(bottomTabProvider);

    final Map<BottomTab, Widget> pages = {
      BottomTab.home: CryptoHomeScreen(),
      BottomTab.referrals: ReferralScreen(),
      BottomTab.orders: OrdersScreen(),
      BottomTab.portfolio: PortfolioScreen(),
      BottomTab.profile: ProfileScreen(profile: null),
    };

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          /// Prevent Page Content from going behind Bottom Nav Bar
          Padding(
            padding: const EdgeInsets.only(bottom: 100),
            child: pages[selectedTab]!,
          ),

          /// Bottom Navigation Bar
          Positioned(
            left: 16,
            right: 16,
            bottom: 5,
            child: SafeArea(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BottomNavigationBar(
                  currentIndex: BottomTab.values.indexOf(selectedTab),
                  onTap: (index) {
                    ref.read(bottomTabProvider.notifier).state =
                        BottomTab.values[index];
                  },
                  type: BottomNavigationBarType.fixed,
                  backgroundColor: Colors.white,
                  selectedItemColor: Colors.blue,
                  unselectedItemColor: Colors.black87,
                  showUnselectedLabels: true,
                  selectedLabelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelStyle: const TextStyle(fontSize: 12),
                  iconSize: 0,
                  items: [
                    _navItem(
                      Icons.people_outline,
                      "Referrals",
                      selectedTab == BottomTab.referrals,
                    ),
                    _navItem(
                      Icons.receipt_long,
                      "Transactions",
                      selectedTab == BottomTab.orders,
                    ),
                    _navItem(
                      Icons.home_outlined,
                      "Home",
                      selectedTab == BottomTab.home,
                    ),
                    _navItem(
                      Icons.show_chart,
                      "Portfolio",
                      selectedTab == BottomTab.portfolio,
                    ),

                    _navItem(
                      Icons.person_outline,
                      "Profile",
                      selectedTab == BottomTab.profile,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BottomNavigationBarItem _navItem(
    IconData icon,
    String label,
    bool isSelected,
  ) {
    return BottomNavigationBarItem(
      icon: CircleAvatar(
        radius: 18,
        backgroundColor: isSelected ? Colors.blue : Colors.transparent,
        child: Icon(
          icon,
          color: isSelected ? Colors.white : Colors.black,
          size: 18,
        ),
      ),
      label: label,
    );
  }
}
