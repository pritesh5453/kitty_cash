class NotificationModel {
  final String id;
  final String title;
  final String message;
  final bool isRead;
  final String createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};

    return NotificationModel(
      id: json['id'].toString(),
      title: data['title'] ?? "",
      message: data['message'] ?? "",
      isRead: json['read_at'] != null,
      createdAt: json['created_at'] ?? "",
    );
  }
}
