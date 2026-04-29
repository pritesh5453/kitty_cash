import 'package:flutter/material.dart';
import 'package:kitty_cash/services/notification_model.dart';
import '../services/notification_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<NotificationModel> notifications = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);

    loadNotifications();
  }

  Future<void> loadNotifications() async {
    try {
      final data = await NotificationService.getNotifications(1);

      setState(() {
        notifications = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage =
            "Failed to load notifications. Please check your connection and try again.";
      });
    }
  }

  Future<void> refreshNotifications() async {
    try {
      final data = await NotificationService.getNotifications(1);

      setState(() {
        notifications = data;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to refresh notifications: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Build error widget with retry button
  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              errorMessage ?? "Something went wrong",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  errorMessage = null;
                });
                loadNotifications();
              },
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff3A7BD5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build empty state widget
  Widget _buildEmptyWidget() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              "No notifications yet",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget notificationTile(NotificationModel n) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: n.isRead ? Colors.white : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: Colors.orange,
            child: Icon(Icons.notifications, color: Colors.white),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  n.message,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),

                const SizedBox(height: 6),

                Text(
                  _formatDate(n.createdAt),
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),

          if (!n.isRead) const Icon(Icons.circle, color: Colors.blue, size: 10),
        ],
      ),
    );
  }

  String _formatDate(String createdAt) {
    try {
      final date = DateTime.parse(createdAt);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return "Just now";
      } else if (difference.inMinutes < 60) {
        return "${difference.inMinutes} min ago";
      } else if (difference.inHours < 24) {
        return "${difference.inHours} hr ago";
      } else if (difference.inDays < 7) {
        return "${difference.inDays} days ago";
      } else {
        return "${date.day}/${date.month}/${date.year}";
      }
    } catch (e) {
      return "Invalid date";
    }
  }

  @override
  Widget build(BuildContext context) {
    final readNotifications = notifications.where((n) => n.isRead).toList();

    final unreadNotifications = notifications.where((n) => !n.isRead).toList();

    return Scaffold(
      backgroundColor: const Color(0xfff4f6fb),

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: AppBar(
          elevation: 0,
          automaticallyImplyLeading: true,
          centerTitle: true,
          backgroundColor: const Color(0xff3A7BD5),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            "Notifications",
            style: TextStyle(color: Colors.white),
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(35),
              bottomRight: Radius.circular(35),
            ),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: "All"),
              //   Tab(text: "Read"),
              //  Tab(text: "Unread"),
            ],
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? _buildErrorWidget()
          : notifications.isEmpty
          ? _buildEmptyWidget()
          : RefreshIndicator(
              onRefresh: refreshNotifications,
              child: TabBarView(
                controller: _tabController,
                children: [
                  /// ALL
                  ListView.builder(
                    padding: const EdgeInsets.only(top: 10),
                    itemCount: notifications.length,

                    itemBuilder: (context, index) {
                      return _buildNotificationItem(notifications[index]);
                    },
                  ),

                  /// READ
                  ListView.builder(
                    padding: const EdgeInsets.only(top: 10),
                    itemCount: readNotifications.length,

                    itemBuilder: (context, index) {
                      return _buildNotificationItem(readNotifications[index]);
                    },
                  ),

                  /// UNREAD
                  ListView.builder(
                    padding: const EdgeInsets.only(top: 10),
                    itemCount: unreadNotifications.length,

                    itemBuilder: (context, index) {
                      return _buildNotificationItem(unreadNotifications[index]);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildNotificationItem(NotificationModel notification) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) async {
        try {
          await NotificationService.deleteNotification(notification.id);
          setState(() {
            notifications.remove(notification);
          });
        } catch (e) {
          // Show error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Failed to delete notification: ${e.toString()}"),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: notificationTile(notification),
    );
  }
}
