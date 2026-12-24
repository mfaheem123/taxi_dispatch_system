import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/textStyle.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../component/alert_close_button.dart';
import '../component/color.dart';
import '../component/networks/api.dart';
import '../view/administration/model/user_model.dart';
import '../view/auth/Controller/auth_controller.dart';

class ExtensionAlert {
  static void show() {
    final TextEditingController extensionCtrl = TextEditingController(
      text: Employee.selectedEmployee?.extensionNumber ?? "",
    );
    final authController = Get.find<AuthController>();
    bool isPermanentSave = true;
    final RxBool postExtensionLoad = false.obs;
    final RxBool isActiveToggle = false.obs;

    Future<void> postExtension(String extensionNumber, bool isPermanent) async {
      if (Employee.selectedEmployee == null) {
        BotToast.showText(text: "User not found. Please re-login.");
        return;
      }
      postExtensionLoad(true);
      try {
        final formData = {
          "extension_number": extensionNumber,
          "permanent_flag": isPermanent,
          "employee_id": Employee.selectedEmployee!.id,
        };
        final response = await Api().post(
          formData,
          'employeeextension/add',
          sendCompanyId: true,
          auth: true,
        );
        if (response != null && response.statusCode == 200) {
          Employee.selectedEmployee!.extensionNumber = extensionNumber;
          authController.update();
          BotToast.showText(text: 'Extension Added Successfully');
          Get.back();
          await authController.refreshEmployeeExtensions();
        }
      } finally {
        postExtensionLoad(false);
      }
    }

    Get.dialog(
      Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = MediaQuery.sizeOf(context).width;
            final double dialogWidth = screenWidth < 600
                ? screenWidth * 0.92
                : screenWidth < 1100
                    ? screenWidth * 0.55
                    : (screenWidth * 0.28).clamp(360.0, 520.0);

            return StatefulBuilder(
              builder: (context, setState) {
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: dialogWidth,
                    maxHeight: MediaQuery.sizeOf(context).height * 0.85,
                  ),
                  child: Material(
                    color: const Color(0xFFF4F9F8),
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: DynamicColors.gryClr.withValues(alpha: 0.5),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(10),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    "EXTENSIONS",
                                    style: titleDesign(),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const FocusTraversalOrder(
                                  order: NumericFocusOrder(999),
                                  child: AlertCloseButton(),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, color: Colors.black12),

                          // Body
                          Padding(
                            padding: EdgeInsets.all(screenWidth < 600 ? 14 : 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: extensionCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    hintText: "ENTER EXTENSION NUMBER",
                                    hintStyle: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF43489A),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF43489A),
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Transform.scale(
                                      scale: 0.8,
                                      child: Switch(
                                        value: isPermanentSave,
                                        activeThumbColor: Colors.white,
                                        activeTrackColor: const Color(0xFF43489A),
                                        onChanged: (value) {
                                          setState(() => isPermanentSave = value);
                                        },
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        "PERMANENT SAVE",
                                        style: outFitRegular(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, color: Colors.black12),

                          // Footer (wraps cleanly on narrow screens)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              runAlignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Transform.scale(
                                      scale: 0.8,
                                      child: Obx(
                                        () => Switch(
                                          value: isActiveToggle.value,
                                          activeThumbColor: Colors.white,
                                          activeTrackColor: const Color(0xFF43489A),
                                          onChanged: (value) {
                                            isActiveToggle.value = value;
                                          },
                                        ),
                                      ),
                                    ),
                                    Text(
                                      "DISABLE CALL ALERTS",
                                      style: outFitRegular(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Obx(
                                  () => ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF43489A),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 12,
                                      ),
                                    ),
                                    onPressed: postExtensionLoad.value
                                        ? null
                                        : () {
                                            final ext = extensionCtrl.text.trim();
                                            if (ext.isEmpty) {
                                              BotToast.showText(
                                                text: "Please enter extension number",
                                              );
                                              return;
                                            }
                                            if (Employee.selectedEmployee == null) {
                                              BotToast.showText(
                                                text: "Session expired! Please login again.",
                                              );
                                              return;
                                            }
                                            postExtension(ext, isPermanentSave);
                                          },
                                    child: postExtensionLoad.value
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            "SAVE",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      barrierDismissible: true,
    );
  }
}
