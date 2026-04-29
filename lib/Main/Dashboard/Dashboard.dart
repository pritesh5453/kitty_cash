import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:kitty_cash/Main/Buy/buy.dart';
import 'package:kitty_cash/Main/Dashboard/Notification_screen.dart';
import 'package:kitty_cash/Main/Dashboard/dashboard_model.dart';
import 'package:kitty_cash/Main/Dashboard/dashboard_services.dart';
import 'package:kitty_cash/Notification/Notification_Screen.dart';
import 'package:kitty_cash/portfolio/wallet_screen.dart';

class CryptoHomeScreen extends StatefulWidget {
  const CryptoHomeScreen({super.key});

  @override
  State<CryptoHomeScreen> createState() => _CryptoHomeScreenState();
}

class _CryptoHomeScreenState extends State<CryptoHomeScreen> {
  UserModel? user;
  List<CoinModel> coins = [];
  List<BannerModel> banners = [];
  bool loading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    try {
      setState(() {
        loading = true;
        errorMessage = null;
      });

      final results = await Future.wait([
        DashboardService().getOverview(),
        BannerService().getBanners(),
      ]);

      final dashboard = results[0] as DashboardModel;
      final fetchedBanners = results[1] as List<BannerModel>;

      print("BANNERS: $fetchedBanners"); // 🔥 add this
      print("User loaded: ${dashboard.user}");
      print("Coins loaded: ${dashboard.coins.length}");

      // Debug first coin
      if (dashboard.coins.isNotEmpty) {
        final firstCoin = dashboard.coins.first;
        print(
          "First coin - Name: ${firstCoin.name}, Price: ${firstCoin.price}, Percent: ${firstCoin.percentage_change}",
        );
      }

      setState(() {
        user = dashboard.user;
        coins = dashboard.coins;
        banners = fetchedBanners;
        loading = false;
      });
    } catch (e) {
      print("Dashboard Error: $e");
      setState(() {
        loading = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      // Optional: replace with a shimmer loading effect for better UX
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 50, color: Colors.red),
              const SizedBox(height: 16),
              Text("Error: $errorMessage"),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: loadDashboard,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    // Handle empty coins list
    if (coins.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.monetization_on, size: 50, color: Colors.grey),
              const SizedBox(height: 16),
              const Text("No coins available"),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: loadDashboard,
                child: const Text("Refresh"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: ListView(
        children: [
          HomeHeader(user: user),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                BannerCard(banners: banners),
                const SizedBox(height: 20),
                TopCoinsSection(coins: coins),
                const SizedBox(height: 20),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// HEADER
//////////////////////////////////////////////////////////////
class HomeHeader extends StatelessWidget {
  final UserModel? user;
  const HomeHeader({super.key, this.user});

  @override
  Widget build(BuildContext context) {
    final name = user?.name ?? "Investor";

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TOP ROW (Logo + Icons)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              /// Logo + App Name
              Row(
                children: [
                  Image.asset("assets/images/GCC.png", height: 30),

                  const SizedBox(width: 1),
                  const Text(
                    "GCC",
                    style: TextStyle(
                      color: Color(0xFF2F6BFF),
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              /// Right Icons
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WalletScreen()),
                      );
                    },
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 28,
                    ),
                  ),

                  const SizedBox(width: 10),

                  /// Wallet Icon
                  // IconButton(
                  //   icon: const Icon
                  //     Icons.account_balance_wallet_outlined,
                  //     size: 25,
                  //   ),
                  //   onPressed: () {
                  //     Navigator.push(
                  //       context,
                  //       MaterialPageRoute(builder: (context) => WalletScreen()),
                  //     );
                  //   },
                  // ),

                  /// Notification Icon
                  IconButton(
                    icon: const Icon(Icons.notifications_none, size: 28),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NotificationScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 19),

          /// Welcome Text
          const Text(
            "Welcome back,",
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              const Text("👋", style: TextStyle(fontSize: 22)),
            ],
          ),
        ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// BANNER CARD with CachedNetworkImage
//////////////////////////////////////////////////////////////
class BannerCard extends StatefulWidget {
  final List<BannerModel> banners;
  const BannerCard({super.key, required this.banners});

  @override
  State<BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<BannerCard> {
  int currentIndex = 0;

  // Add this controller
  final PageController _pageController = PageController();

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) {
      return _buildPlaceholder();
    }

    return Column(
      children: [
        SizedBox(
          height: 150,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.banners.length,
            onPageChanged: (index) {
              setState(() => currentIndex = index);
            },
            itemBuilder: (context, index) {
              return _buildBannerItem(index);
            },
          ),
        ),
        const SizedBox(height: 8),
        _buildPageIndicator(),
      ],
    );
  }

  Widget _buildBannerItem(int index) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.network(
          Uri.encodeFull(widget.banners[index].image),
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: Colors.grey[300],
              child: Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            print("Image error for index $index: $error");
            return Container(
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      height: 150,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7F5AF0), Color(0xFF5D3FD3)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Refer & Earn \$50",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              "Invite friends and get bonus",
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            Spacer(),
            Text(
              "Learn More →",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        widget.banners.length,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          height: 6,
          width: currentIndex == index ? 18 : 6,
          decoration: BoxDecoration(
            color: currentIndex == index ? Colors.blue : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// COIN TILE with CachedNetworkImageProvider
class CoinTile extends StatelessWidget {
  final CoinModel coin;
  const CoinTile({super.key, required this.coin});

  @override
  Widget build(BuildContext context) {
    final bool isUp = coin.percentage_change >= 0;
    final String percentageText = coin.percentage_change.abs().toStringAsFixed(
      2,
    );
    final String valueChangeText = coin.valueChange.abs().toStringAsFixed(2);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BuyCoinScreen(
              coinId: coin.id,
              coinName: coin.name,
              serviceCharge: coin.serviceCharge,
              gstCharges: coin.gstCharges,
              coinPrice: coin.price,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            /// IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CachedNetworkImage(
                imageUrl: coin.image,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                placeholder: (_, __) => const SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                errorWidget: (_, __, ___) =>
                    const Icon(Icons.image_not_supported),
              ),
            ),

            const SizedBox(width: 12),

            /// NAME
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coin.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    coin.symbol.toUpperCase(),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),

            /// PRICE + CHANGE
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${coin.price.toStringAsFixed(2)}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 3),

                /// % WITH ARROW 🔥
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isUp ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 12,
                      color: isUp ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      "${isUp ? '+' : '-'}$percentageText%",
                      style: TextStyle(
                        color: isUp ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 2),

                /// VALUE CHANGE 🔥
                // Text(
                //   "${isUp ? '+' : '-'}₹$valueChangeText",
                //   style: TextStyle(
                //     color: isUp ? Colors.green : Colors.red,
                //     fontSize: 11,
                //   ),
                // ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// TOP COINS SECTION with ListView.separated
//////////////////////////////////////////////////////////////
class TopCoinsSection extends StatelessWidget {
  final List<CoinModel> coins;

  const TopCoinsSection({super.key, required this.coins});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// Header
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Top Coins",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            // Optionally add "See All" button
          ],
        ),

        const SizedBox(height: 10),

        /// Coins List - using ListView.separated for performance
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: coins.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, index) => CoinTile(coin: coins[index]),
        ),
      ],
    );
  }
}
