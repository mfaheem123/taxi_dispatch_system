import 'package:dashboard_new1/component/color.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../component/textStyle.dart';
import '../../administration/model/user_model.dart';
import '../../auth/Controller/auth_controller.dart';
import 'live_calls_controller.dart';

class LiveCallsMenu extends StatefulWidget {
  const LiveCallsMenu({super.key});

  @override
  State<LiveCallsMenu> createState() => _LiveCallsMenuState();
}

class _LiveCallsMenuState extends State<LiveCallsMenu> {
  late final MenuController _menuController;

  @override
  void initState() {
    super.initState();
    _menuController = MenuController();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<LiveCallsController>()
        ? Get.find<LiveCallsController>()
        : Get.put(LiveCallsController());

    final screenWidth = MediaQuery.sizeOf(context).width;
    final menuWidth =
        screenWidth < 600 ? (screenWidth * 0.45).clamp(140.0, 180.0) : 150.0;

    return MenuAnchor(
      controller: _menuController,
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.white),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.only(topLeft: Radius.circular(8),topRight: Radius.circular(8),)


            // all(Radius.circular(8)
        // ),
          ),
        ),
      ),
      alignmentOffset: const Offset(0, 6),
      menuChildren: [
        SizedBox(
          width: menuWidth,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: 125,
              minHeight: 60,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: DynamicColors.secondaryClr.withValues(alpha: 0.1),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(8)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.phone_in_talk_rounded,
                        color: DynamicColors.primaryClr,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "LIVE CALLS",
                        style: mozillaTextRegularText(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: DynamicColors.primaryClr,
                        ),
                      ),
                      const Spacer(),
                      Obx(() => Text(
                            "(${controller.liveCalls.length})",
                            style: mozillaTextRegularText(
                              fontSize: 9,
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
                        padding: const EdgeInsets.all(10.0),
                        child: Center(
                          child: SizedBox(
                            width: 14,
                            height: 14,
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
                        padding: EdgeInsets.all(10.0),
                        child: Center(
                          child: Text(
                            "No live calls",
                            style: TextStyle(color: Colors.grey, fontSize: 10),
                          ),
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int index = 0;
                              index < controller.liveCalls.length;
                              index++) ...[
                            if (index > 0)
                              const Divider(
                                  height: 1,
                                  color: Colors.black12,
                                  indent: 4,
                                  endIndent: 4),
                            Builder(
                              builder: (context) {
                                final call = controller.liveCalls[index];
                                final name = (call.customer != null &&
                                        call.customer!.trim().isNotEmpty)
                                    ? call.customer!
                                    : "UNKNOWN";
                                final number = call.callerId ?? "---";
                                final timeStr =
                                    call.formattedTime ?? call.time ?? "";

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name.toUpperCase(),
                                              style: mozillaTextRegularText(
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF2A2A2A),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                            ),
                                            Text(
                                              number,
                                              style: mozillaTextRegularText(
                                                fontSize: 8,
                                                color: DynamicColors.primaryClr
                                                    .withValues(alpha: 0.7),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (timeStr.isNotEmpty) ...[
                                        const SizedBox(width: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: DynamicColors.primaryClr
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(3),
                                            border: Border.all(
                                                color: DynamicColors.primaryClr
                                                    .withValues(alpha: 0.4),
                                                width: 0.5),
                                          ),
                                          child: Text(
                                            timeStr,
                                            style: TextStyle(
                                              color: DynamicColors.primaryClr,
                                              fontSize: 7.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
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
            final ext =
                Employee.selectedEmployee?.extensionNumber?.trim() ?? "";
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
                GetBuilder<AuthController>(
                  builder: (_) => Text(
                    // Employee.selectedEmployee?.extensionsDisplay ??
                        "---",
                    style: mozillaTextRegularText(
                        color: const Color(0xff424899),
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
