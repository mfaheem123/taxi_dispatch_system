import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../component/alert_close_button.dart';
import '../component/color.dart';
import '../component/customButton.dart';
import '../component/dropdown_button.dart';
import '../component/keyboard_checkBox_widget.dart';
import '../component/textStyle.dart';
import '../controller/fob_controller.dart';
import '../view/customer/model/restricDriver.dart';

class AllocateDriverAlert extends StatefulWidget {
  final dynamic bookingItem;
  final dynamic bookingId;
  const AllocateDriverAlert({super.key, this.bookingItem, this.bookingId});

  @override
  State<AllocateDriverAlert> createState() => _AllocateDriverAlertState();
}

class _AllocateDriverAlertState extends State<AllocateDriverAlert> {
  final controller = Get.put(FobController());

  @override
  void initState() {
    super.initState();
    controller.selectDriverObject = null;
    controller.getAllDrivers();
  }

  @override
  Widget build(BuildContext context) {

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 420,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: DynamicColors.gryClr.withOpacity(0.5),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              ),
              child: Row(
                children: [
                  Icon(Icons.person_add_alt, color: DynamicColors.primaryClr),
                  const SizedBox(width: 10),
                  RichText(
                    text: TextSpan(
                      style: mozillaTextSemiBoldText(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                      children: [
                        const TextSpan(text: "ALLOCATE DRIVER ("),
                        TextSpan(
                          text: widget.bookingItem?.referenceNumber ?? "N/A",
                          style: outFitRegular(color: DynamicColors.primaryClr, fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: ")"),
                      ],
                    ),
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

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "SELECT DRIVER TO ASSIGN",
                    style: mozillaTextSemiBoldText(
                        fontSize: 14,
                        fontWeight: FontWeight.bold
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: GetBuilder<FobController>(
                        builder: (ctrl) {
                          return CustomDropdownField<DriverObject>(
                            label: "SELECT DRIVER",
                            width: 420,
                            height: 35,
                            items: controller.allDriverData?.drivers ?? [],
                            value: controller.selectDriverObject,
                            itemLabel: (driver) =>
                                "${driver.username} ${driver.name}".toUpperCase(),
                            onChanged: (val) {
                              controller.selectDriverObject = val;
                              controller.update();
                            },
                          );
                        }),
                  ),
                ],
              ),
            ),

            SizedBox(height: 15),
            Padding(padding: EdgeInsets.symmetric(horizontal: 26.0),
              child: KeyboardCheckbox(
                onChanged: (v) {},
                label: "DISPATCH REMINDER",
                value: false,
                focusNode: FocusNode(),
                width: double.infinity,
              ),
            ),

            SizedBox(height: 15),
            const Divider(height: 1),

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
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.bold
                    ),
                    onTap: () => Get.back(),
                  ),
                  const SizedBox(width: 12),

                  ElevatedButton.icon(onPressed: () {},
                    icon: const Icon(Icons.how_to_reg_outlined, size: 16),
                    label: Text("ALLOCATE",
                      style: mozillaTextSemiBoldText(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DynamicColors.primaryClr,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(140, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}