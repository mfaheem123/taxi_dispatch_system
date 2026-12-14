import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../component/alert_close_button.dart';
import '../component/color.dart';
import '../component/customButton.dart';
import '../component/textStyle.dart';
import '../component/text_field.dart';
import '../view/drivers_view/controller/driver_controller.dart';

class EmailDriverCommissionAlt {
  static void show({int? commissionId, String? recipientEmail}) {
    final controller = Get.isRegistered<DriverController>()
        ? Get.find<DriverController>()
        : Get.put(DriverController());
    final loaded = controller.updateDriverCommissionByIdModel?.driverCommission;
    final directEmail = recipientEmail?.trim() ?? "";
    final cachedEmail = (commissionId == null || loaded?.id == commissionId)
        ? (loaded?.driver?.email?.trim() ?? "")
        : "";
    final driverEmail = directEmail.isNotEmpty ? directEmail : cachedEmail;
    final emailCtrl = TextEditingController(
      text: driverEmail.isNotEmpty ? driverEmail.toUpperCase() : "ABC@ABC.COM",
    );

    if (driverEmail.isEmpty && commissionId != null) {
      controller
          .getDriverEmailById(id: commissionId, isCommission: true)
          .then((fetchedEmail) {
        if (fetchedEmail.isNotEmpty &&
            (emailCtrl.text.isEmpty || emailCtrl.text == "ABC@ABC.COM")) {
          emailCtrl.text = fetchedEmail.toUpperCase();
        }
      });
    }

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Container(
          width: 400,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: DynamicColors.gryClr.withOpacity(0.5),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                ),
                child: Row(
                  children: [
                    Text(
                      "EMAIL DRIVER COMMISSION",
                      style: titleDesign()
                    ),
                    const Spacer(),
                    FocusTraversalOrder(
                      order: const NumericFocusOrder(999),
                      child: const AlertCloseButton(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1),
              SizedBox(height: 15),
              // Label
              Padding(
                  padding: EdgeInsets.symmetric(horizontal: 26),
                  child: Text("RECIPIENT",
                    style: outFitRegular(fontSize: 14, fontWeight: FontWeight.w600, color: DynamicColors.black),
                  )),
              const SizedBox(height: 8),
              Padding(
                  padding: EdgeInsets.symmetric(horizontal: 26),
                  child: CustomTextField(
                    hintText: "ENTER EMAIL...",
                    hintStyle: outFitRegular(fontSize: 11),
                    controller: emailCtrl,
                    borderRadius: 6,
                    inputFormatters: [UpperCaseTextFormatter()],
                  ),
              ),

              const SizedBox(height: 20),
              const Divider(),

              // Action Buttons Row
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    CustomButton(
                      width: 80,
                      height: 28,
                      verticalPadding: 0.0,
                      btnText: "CANCEL",
                      btnColor: Colors.red,
                      borderRadius: 4,
                      style: mozillaTextSemiBoldText(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.bold),
                      onTap: () => Get.back(),
                    ),
                    const SizedBox(width: 12),

                    // SEND Button
                    CustomButton(
                        width: 80,
                        height: 28,
                        verticalPadding: 0.0,
                        btnText: "SEND",
                        btnColor: DynamicColors.primaryClr,
                        borderRadius: 4,
                        style: mozillaTextSemiBoldText(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
                        onTap: () async {
                          if (controller.isLoadingEmail) return;
                          final sent = await controller.sendDriverEmail(
                            recipientEmail: emailCtrl.text,
                            isCommission: true,
                            id: commissionId,
                          );
                          if (sent) {
                            Get.back();
                          }
                        }),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
