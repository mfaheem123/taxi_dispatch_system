import 'dart:async';
import 'dart:convert';
import 'package:bot_toast/bot_toast.dart';
import 'package:get/get.dart';

import '../../../Model/notification_model.dart';
import '../../../component/networks/api.dart';

class AppbarNotificationsController extends GetxController {
  var isLoading = false.obs;
  var notifications = <AppNotificationItem>[].obs;
  var unreadCount = 0.obs;

  // Track read notification IDs locally so they don't revert to unread on refresh
  final Set<int> _readNotificationIds = {};
  Timer? _pollingTimer;

  @override
  void onInit() {
    super.onInit();
    fetchNotifications();
    // Poll for new notifications every 10 seconds in the background
    // _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
    //   fetchNotifications(silent: true);
    // });
  }

  @override
  void onClose() {
    _pollingTimer?.cancel();
    super.onClose();
  }

  Future<void> fetchNotifications({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
    }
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

        final fetchedList = model.notifications ?? [];

        // Restore local read status
        for (var item in fetchedList) {
          if (item.id != null && _readNotificationIds.contains(item.id)) {
            item.read = true;
          }
        }

        notifications.value = fetchedList;
        unreadCount.value = notifications.where((n) => n.read != true).length;
      }
    } catch (e) {
      print("Error fetching notifications: $e");
    } finally {
      if (!silent) {
        isLoading.value = false;
      }
    }
  }

  Future<void> markAllRead() async {
    final idsToMark = notifications.where((n) => n.id != null).map((n) => n.id!).toList();
    if (idsToMark.isNotEmpty) {
      try {
        await Api().post({"ids": idsToMark}, "notifications/read", sendCompanyId: true,);
      } catch (e) {
        print("Error marking all notifications as read: $e");
      }
    }
    for (var n in notifications) {
      n.read = true;
      if (n.id != null) {
        _readNotificationIds.add(n.id!);
      }
    }
    notifications.refresh();
    unreadCount.value = 0;
    // BotToast.showText(text: "All notifications marked as read");
    print("All notifications marked as read");
  }

  Future<void> markAsRead(AppNotificationItem item) async {
    if (item.id != null) {
      try {
        await Api().post({"ids": [item.id]}, "notifications/read", sendCompanyId: true);
      } catch (e) {
        print("Error marking notification as read: $e");
      }
      _readNotificationIds.add(item.id!);
    }
    item.read = true;
    notifications.refresh();
    unreadCount.value = notifications.where((n) => n.read != true).length;
    if (item.data != null && item.data!.isNotEmpty) {
      // BotToast.showText(text: item.data!);
      print("Notification data: ${item.data!}");
    }
  }
}
