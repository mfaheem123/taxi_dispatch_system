import 'package:dashboard_new1/component/color.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../component/textStyle.dart';
import '../../administration/model/user_model.dart';
import 'live_calls_controller.dart';

class LiveCallsMenu extends StatelessWidget {
  const LiveCallsMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<LiveCallsController>()
        ? Get.find<LiveCallsController>()
        : Get.put(LiveCallsController());

    final MenuController menuController = MenuController();
    final screenWidth = MediaQuery.of(context).size.width;
    final menuWidth = screenWidth < 600 ? screenWidth * 0.8 : 280.0;

    return MenuAnchor(
      controller: menuController,
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.white),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
      ),
      alignmentOffset: Offset(-menuWidth + 60, -230), // Responsive alignment offset above the button
      menuChildren: [
        SizedBox(
          width: menuWidth,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: 250,
              minHeight: 100,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.phone_in_talk_rounded,
                        color: DynamicColors.primaryClr,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "LIVE CALLS",
                        style: mozillaTextRegularText(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: DynamicColors.primaryClr,
                        ),
                      ),
                      const Spacer(),
                      Obx(() => Text(
                            "(${controller.liveCalls.length})",
                            style: mozillaTextRegularText(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: DynamicColors.primaryClr,
                            ),
                          )),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.black12),
                // Body / List
                Flexible(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: DynamicColors.primaryClr,
                            ),
                          ),
                        ),
                      );
                    }
                    if (controller.liveCalls.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            "No live calls",
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: controller.liveCalls.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1, color: Colors.black12, indent: 16, endIndent: 16),
                      itemBuilder: (context, index) {
                        final call = controller.liveCalls[index];
                        final name = (call.customer != null && call.customer!.trim().isNotEmpty)
                            ? call.customer!
                            : (call.callerId ?? "UNKNOWN");
                        final number = call.dialledNumber ?? call.callerId ?? "---";
                        final timeStr = call.formattedTime ?? call.time ?? "";

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name.toUpperCase(),
                                      style: mozillaTextRegularText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF2A2A2A),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      number,
                                      style: mozillaTextRegularText(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (timeStr.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.green.withOpacity(0.4), width: 0.8),
                                  ),
                                  child: Text(
                                    timeStr,
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ],
      builder: (context, menuCtrl, _) {
        return GestureDetector(
          onTap: () {
            final ext = Employee.selectedEmployee?.extensionNumber ?? "203";
            if (menuCtrl.isOpen) {
              menuCtrl.close();
            } else {
              controller.fetchLiveCalls(ext);
              menuCtrl.open();
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Text(
                  "# ",
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                Text(
                  Employee.selectedEmployee?.extensionNumber ?? "---",
                  style: mozillaTextRegularText(
                      color: const Color(0xff424899),
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
