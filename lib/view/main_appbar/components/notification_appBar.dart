import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../component/color.dart';
import 'appBar_notifications_controller.dart';

/// The notification bell icon: tapping it fetches notifications from "notifications/get"
/// and opens a popover dropdown matching the screenshot style.
class NotificationIconMenu extends StatelessWidget {
  const NotificationIconMenu({super.key, required this.badgeCount});

  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<AppbarNotificationsController>()
        ? Get.find<AppbarNotificationsController>()
        : Get.put(AppbarNotificationsController());

    final MenuController menuController = MenuController();

    return MenuAnchor(
      controller: menuController,
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: WidgetStatePropertyAll(Colors.white),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
      ),
      alignmentOffset: const Offset(-300, 6),
      menuChildren: [
        SizedBox(
          width: 340,
          height: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Color(0xff424899).withOpacity(0.08),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "NOTIFICATIONS",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: DynamicColors.primaryClr ,
                      ),
                    ),
                    InkWell(
                      onTap: () => controller.markAllRead(),
                      child:  Text(
                        "MARK ALL READ",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: DynamicColors.primaryClr,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Colors.black12),
              // Body / List
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return  Center(
                      child: CircularProgressIndicator(
                        color: DynamicColors.primaryClr,
                      ),
                    );
                  }
                  if (controller.notifications.isEmpty) {
                    return const Center(
                      child: Text(
                        "No notifications found",
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: controller.notifications.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, color: Colors.black12, indent: 56),
                    itemBuilder: (context, index) {
                      final item = controller.notifications[index];
                      final titleText = (item.title != null && item.title!.isNotEmpty)
                          ? item.title!.toUpperCase()
                          : (item.data ?? "NOTIFICATION");
                      return InkWell(
                        onTap: () => controller.markAsRead(item),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          color: (item.read == false)
                              ? Color(0xff424899).withOpacity(0.08)
                              : Colors.transparent,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child:  Icon(
                                  Icons.notifications,
                                  color: DynamicColors.primaryClr,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      titleText,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: item.read == false
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if (item.datetime != null && item.datetime!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        item.datetime!,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ],
      builder: (context, menuCtrl, _) {
        return Obx(() {
          final effectiveBadge = controller.unreadCount.value > 0
              ? controller.unreadCount.value
              : badgeCount;

          return Tooltip(
            message: 'Notifications',
            child: InkWell(
              onTap: () {
                if (menuCtrl.isOpen) {
                  menuCtrl.close();
                } else {
                  controller.fetchNotifications();
                  menuCtrl.open();
                }
              },
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_outlined, size: 22, color: Colors.white),
                    if (effectiveBadge > 0)
                      Positioned(
                        right: -5,
                        top: -5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                          decoration: BoxDecoration(
                            color: DynamicColors.redClr,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            effectiveBadge > 99 ? '99+' : '$effectiveBadge',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        });
      },
    );
  }
}
