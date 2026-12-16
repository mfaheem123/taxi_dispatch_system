import 'dart:convert';
import 'package:bot_toast/bot_toast.dart';
import 'package:get/get.dart';

import '../../../Model/notification_model.dart';
import '../../../component/networks/api.dart';

class AppbarNotificationsController extends GetxController {
  var isLoading = false.obs;
  var notifications = <AppNotificationItem>[].obs;
  var unreadCount = 0.obs;

  Future<void> fetchNotifications() async {
    isLoading.value = true;
    try {
      final response = await Api().get("notifications/get", sendCompanyId: true);
      if (response != null && response.statusCode == 200) {
        final data = response.data;
        NotificationResponseModel model;
        if (data is String) {
          model = notificationResponseModelFromJson(data);
        } else if (data is Map<String, dynamic>) {
          model = NotificationResponseModel.fromJson(data);
        } else {
          model = NotificationResponseModel.fromJson(jsonDecode(jsonEncode(data)));
        }
        notifications.value = model.notifications ?? [];
        unreadCount.value = notifications.where((n) => n.read == false).length;
      }
    } catch (e) {
      print("Error fetching notifications: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void markAllRead() {
    for (var n in notifications) {
      n.read = true;
    }
    notifications.refresh();
    unreadCount.value = 0;
    BotToast.showText(text: "All notifications marked as read");
  }

  void markAsRead(AppNotificationItem item) {
    item.read = true;
    notifications.refresh();
    unreadCount.value = notifications.where((n) => n.read == false).length;
    if (item.data != null && item.data!.isNotEmpty) {
      BotToast.showText(text: item.data!);
    }
  }
}
