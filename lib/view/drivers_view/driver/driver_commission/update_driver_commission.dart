import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/component/customButton.dart';
import 'package:dashboard_new1/component/textStyle.dart';
import 'package:dashboard_new1/component/text_widget.dart';
import 'package:dashboard_new1/view/page_scroller.dart' show PageScrollWrapper;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:get_storage/get_storage.dart';

import '../../../../alert/pay_driver_commission.dart';
import '../../../../alert/update_driver_commission_email.dart';
import '../../../../component/datatable_widget.dart';
import '../../../../component/editable_cell_widget.dart';
import '../../../../component/responsive_datatable_widget.dart';
import '../../../../component/text_field.dart';
import '../../../../routes/app_pages.dart';
import '../../../../utils/new_window.dart';
import '../../../dashboard_view/Controller/dashboard_controller.dart';
import '../../../dashboard_view/booking_table.dart';
import '../../../dashboard_view/widgets/time_picker_widget.dart';
import '../../controller/driver_controller.dart';
import '../../model/list_driver_commission_model.dart';
import 'driver_commission_preview_screen.dart';

class UpdateDriverCommissionScreen extends StatefulWidget {
  const UpdateDriverCommissionScreen({super.key});

  @override
  State<UpdateDriverCommissionScreen> createState() =>
      _UpdateDriverCommissionScreenState();
}

class _UpdateDriverCommissionScreenState
    extends State<UpdateDriverCommissionScreen> {
  DriverController controller = Get.isRegistered<DriverController>()
      ? Get.find<DriverController>()
      : Get.put(DriverController());

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    shortCutKeyValue.value = "UpdateDriverCommissionScreen";
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    double width = WidgetsBinding
            .instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

    return PageScrollWrapper(
      child: GetBuilder<DriverController>(initState: (state) {
        if (Get.arguments != null && Get.arguments['id'] != null) {
          controller.getDriverCommissionData(selectedId: Get.arguments['id']);
        }
      }, builder: (controller) {
        return LayoutBuilder(builder: (context, constraints) {
          final double maxWidth = constraints.maxWidth;

          final bool isMobile = maxWidth < 600;
          final bool isTablet = maxWidth >= 600 && maxWidth < 1024;
          final bool isLaptop = maxWidth >= 1024 && maxWidth < 1440;
          final bool isLargeScreen = maxWidth >= 1440;
          final double totalAvailableWidth = constraints.maxWidth;
          final bool isHighScale = MediaQuery.of(context).devicePixelRatio >= 1.25;

          // Responsive field width calculation according to screen and scale
          double fieldWidth;
          if (isMobile) {
            fieldWidth = maxWidth * 0.9;
          } else if (isTablet) {
            fieldWidth = isHighScale ? maxWidth / 2.3 : 200;
          } else if (isLaptop) {
            fieldWidth = isHighScale ? maxWidth / 4.9 : 220;
          } else {
            fieldWidth = isHighScale ? maxWidth / 4.6 : 330;
          }

          print(fieldWidth);
          return Column(
            children: [
              Container(
                width: Get.width,
                alignment: Alignment.centerLeft,
                // decoration: BoxDecoration(
                //     border: Border.all(color: DynamicColors.gryClr)
                // ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsetsGeometry.symmetric(
                            vertical: 20, horizontal: 15),
                        child: Text(AppText.driverCommission,
                          style: titleDesign(),
                        ),
                      ),
                      Divider(),
                      Padding(
                        padding: EdgeInsetsGeometry.symmetric(horizontal: 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              runSpacing: 16,
                              spacing: isHighScale ? 16 : 24,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                SizedBox(
                                  width: fieldWidth,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(AppText.driver,
                                        style: mozillaTextSemiBoldText(context: context, fontSize: 13)),
                                      SizedBox(height: 5),
                                      Container(
                                        height: 30,
                                        padding: EdgeInsetsGeometry.symmetric(horizontal: 10),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          border: Border.all(color: Colors.grey),
                                          borderRadius: BorderRadius.circular(6)),
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          controller.updateDriverSelectionController.text.isEmpty
                                              ? "NO DRIVER"
                                              : controller.updateDriverSelectionController.text.toUpperCase(),
                                          style: TextStyle(fontSize: 13, color: Colors.black),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(AppText.transactionDate,
                                        style: mozillaTextSemiBoldText(context: context, fontSize: 13)),
                                    SizedBox(
                                      width: fieldWidth,
                                      height: 30,
                                      child: KeyboardDatePicker(
                                        key: ValueKey(controller.updateDriverCommissionByIdModel?.driverCommission?.transactionDate),
                                        initialDate: controller.updateDriverCommissionByIdModel?.driverCommission?.transactionDate ?? DateTime.now(),
                                        onChanged: (date) {
                                          controller.updateTransactionDateController = date.toIso8601String().split("T").first;
                                          controller.update();
                                        },
                                        onSubmitted: (date) {
                                          controller.updateTransactionDateController = date.toIso8601String().split("T").first;
                                          controller.update();
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                CustomTextField(
                                  borderRadius: 4,
                                  controller: controller.UpdateCommissionController,
                                  width: fieldWidth,
                                  hintText: AppText.commission,
                                  columnText: true,
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                                  ],
                                ),
                                CustomTextField(
                                  borderRadius: 4,
                                  controller: controller.UpdatePdaRentController,
                                  width: fieldWidth,
                                  hintText: AppText.pdaRent,
                                  columnText: true,
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: 20),
                            Wrap(
                              runSpacing: 20,
                              spacing: 50,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(AppText.from,
                                            style: mozillaTextSemiBoldText(context: context, fontSize: 13)),
                                        const SizedBox(height: 5),
                                        SizedBox(
                                          width: fieldWidth / 1.2,
                                          height: 30,
                                          child: TextField(
                                            readOnly: true,
                                            controller: TextEditingController(text: controller.updateFilterFromDate),
                                            style: const TextStyle(fontSize: 13),
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor: Colors.grey.shade100,
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(6),
                                                borderSide: BorderSide(color: Colors.grey),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(width: 20),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(AppText.to,
                                            style: mozillaTextSemiBoldText(context: context, fontSize: 13)),
                                        const SizedBox(height: 5),
                                        SizedBox(
                                          width: fieldWidth / 1.2,
                                          height: 30,
                                          child: TextField(
                                            readOnly: true,
                                            controller: TextEditingController(text: controller.updateFilterToDate),
                                            style: const TextStyle(fontSize: 13),
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor: Colors.grey.shade100,
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(6),
                                                borderSide: BorderSide(color: Colors.grey),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Spacer(),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CustomButton(
                                          height: 30,
                                          borderRadius: 6,
                                          width: 50,
                                          verticalPadding: 0.0,
                                          btnText: AppText.pay,
                                          btnColor: DynamicColors.primaryClr,
                                          style: mozillaTextSemiBoldText(
                                              fontSize: 13, color: DynamicColors.whiteClr),
                                          onTap: () {
                                            PayDriverCommission.show();
                                          },
                                        ),
                                        SizedBox(width: 5),
                                        CustomButton(
                                          height: 30,
                                          borderRadius: 6,
                                          width: 50,
                                          verticalPadding: 0.0,
                                          btnText: AppText.email,
                                          btnColor: DynamicColors.primaryClr,
                                          style: mozillaTextSemiBoldText(
                                              fontSize: 13, color: DynamicColors.whiteClr),
                                          onTap: () {
                                            EmailDriverCommissionAlt.show();
                                          },
                                        ),
                                        SizedBox(width: 5),
                                        PopupMenuButton<String>(
                                          tooltip: "Export Options",
                                          offset: const Offset(0, 40),
                                          onSelected: (value) {
                                            if (value == 'pdf') {
                                              controller.exportToPdf();
                                            } else if (value == 'excel') {
                                              controller.exportToExcel();
                                            }
                                          },
                                          itemBuilder: (BuildContext context) => [
                                            // --- PDF Option ---
                                            PopupMenuItem<String>(
                                              value: 'pdf',
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.picture_as_pdf,
                                                      color: Colors.red,
                                                      size: 20),
                                                  const SizedBox(width: 10),
                                                  Text("Download PDF",
                                                      style: mozillaTextRegularText(fontSize: 12)),
                                                ],
                                              ),
                                            ),
                                            // --- Excel Option ---
                                            PopupMenuItem<String>(
                                              value: 'excel',
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.table_view,
                                                      color: Colors.green,
                                                      size: 20),
                                                  const SizedBox(width: 10),
                                                  Text("Download Excel",
                                                      style: mozillaTextRegularText(fontSize: 12)),
                                                ],
                                              ),
                                            ),
                                          ],
                                          child: Container(
                                            width: 60,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color: DynamicColors.primaryClr,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text("EXPORT",
                                              style: mozillaTextSemiBoldText(fontSize: 13, color: DynamicColors.whiteClr),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 5),
                                        CustomButton(
                                          height: 30,
                                          borderRadius: 6,
                                          width: 50,
                                          verticalPadding: 0.0,
                                          btnText: AppText.view,
                                          btnColor: DynamicColors.primaryClr,
                                          style: mozillaTextSemiBoldText(
                                              fontSize: 13, color: DynamicColors.whiteClr),
                                          onTap: () async {
                                            final commission = controller.updateDriverCommissionByIdModel;
                                            if (commission?.driverCommission == null) {
                                              BotToast.showText(text: "NO COMMISSION DATA FOUND");
                                              return;
                                            }

                                            if (controller.listDriverCommission == null) {
                                              await controller.getCreateDriverCommission();
                                            }

                                            final currentDriverId = commission?.driverCommission?.driver?.id;
                                            final driverList = controller.listDriverCommission?.drivers ?? [];

                                            CreateDriverCommission? matchedDriver;
                                            if (driverList.isNotEmpty) {
                                              try {
                                                matchedDriver = driverList.firstWhere((d) => d.id == currentDriverId);
                                              } catch (_) {
                                                matchedDriver = null;
                                              }
                                            }

                                            final box = GetStorage();
                                            if (matchedDriver != null) {
                                              box.write('temp_driver_commission_mobile', matchedDriver.mobile ?? '');
                                              box.write('temp_driver_commission_telephone', matchedDriver.telephone ?? '');
                                              box.write('temp_driver_mobile', matchedDriver.mobile ?? '');
                                              box.write('temp_driver_telephone', matchedDriver.telephone ?? '');
                                            }

                                            openScreenInNewWindow(
                                              Routes.driverCommissionView,
                                              data: commission,
                                            );
                                          },
                                        ),
                                        SizedBox(width: 5),
                                        CustomButton(
                                          height: 30,
                                          borderRadius: 6,
                                          width: 80,
                                          verticalPadding: 0.0,
                                          btnText: AppText.save,
                                          btnColor: DynamicColors.primaryClr,
                                          style: mozillaTextSemiBoldText(
                                              fontSize: 13, color: DynamicColors.whiteClr),
                                          onTap: () {
                                            final cId = controller.updateDriverCommissionByIdModel?.driverCommission?.id ?? 0;
                                            controller.saveUpdatedCommission(cId);
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 25),
                      controller.isLoadingUpdate
                          ? const Center(child: CircularProgressIndicator())
                          : ResponsiveDataTableWidget(
                          totalWidth: totalAvailableWidth,
                          columnConfigs: [
                            TableColumnConfig(title: "COMM", sizeType: ColumnSizeType.small, removeSearching: true),
                            TableColumnConfig(title: "REF#", sizeType: ColumnSizeType.medium,
                                onChanged: (v) {
                                  controller.searchUpdateRef.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "DATETIME", sizeType: ColumnSizeType.medium,
                                onChanged: (v) {
                                  controller.searchUpdateDateTime.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "PICKUP", sizeType: ColumnSizeType.large,
                                onChanged: (v) {
                                  controller.searchUpdatePickup.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "DROPOFF", sizeType: ColumnSizeType.large,
                                onChanged: (v) {
                                  controller.searchUpdateDropOff.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "VEH", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateVehicle.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "ACC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateAccount.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "J/T", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateJourType.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "P/T", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdatePaymentType.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "FARE", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateFare.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "PC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdatePc.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "WC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateWc.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "EDC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateEdc.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "CC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateCc.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "W/COMM", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateWComm.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "COMM", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateCommission.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "TOTAL", sizeType: ColumnSizeType.medium,
                                onChanged: (v) {
                                  controller.searchUpdateTotal.value = v;
                                  controller.onSearchUpdate();
                                }),
                            TableColumnConfig(title: "ACTION", sizeType: ColumnSizeType.fixed, fixedWidth: 65, removeSearching: true),
                          ],
                          items: [
                            ...(controller.updateDriverCommissionByIdModel?.driverCommission?.driverCommissionLineitems ?? []),
                            if (controller.updateDriverCommissionByIdModel?.driverCommission?.driverCommissionLineitems != null) "TOTAL_ROW"
                          ],
                          rowBuilder: (item, widths) {
                            if (item == "TOTAL_ROW") {
                              final totalKeys = [
                                'fare',
                                'pc',
                                'wc',
                                'edc',
                                'cc',
                                'wcomm',
                                'finalcomm',
                                'total'
                              ];

                              return [
                                "", "", "", "", "", "", "", "",
                                const Center(
                                  child: Text("TOTAL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                ),
                                ...totalKeys.map((key) {

                                  return Center(
                                    child: Text("£ ${controller.getUpdateColumnTotal(key).toStringAsFixed(2)}",
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  );
                                }),
                                "",
                              ];
                            }

                            // DATA ROWS
                            final lineItem = item;
                            final booking = lineItem.booking;
                            final rowKeyId = booking?.id ?? lineItem.id ?? lineItem.hashCode;

                            if (booking == null) {
                              return List.generate(18, (_) => "");
                            }

                            return [
                              Center(
                                child: Checkbox(
                                  value: booking.commission ?? false,
                                  activeColor: DynamicColors.primaryClr,
                                  onChanged: (bool? newValue) {
                                    booking.commission = newValue;
                                    controller.updateCommissionOnToggle();
                                    controller.update();
                                  },
                                ),
                              ),
                              booking.referenceNumber ?? "",
                              // "${booking.pickupDate ?? ""} ${booking.pickupTime ?? ""}",
                              "${(booking.pickupDate ?? "").toString().split(' ')[0]} ${(booking.pickupTime ?? "").toString().split('.')[0].substring(0, 5)}",
                              (booking.pickup ?? "").toUpperCase(),
                              (booking.dropoff ?? "").toUpperCase(),
                              (booking.vehicleType?.name ?? "").toUpperCase(),
                              (booking.account?.name ?? "").toUpperCase(),
                              (booking.journeyType?.journeyType ?? "").toUpperCase(),
                              (booking.paymentType?.name ?? "").toUpperCase(),
                              EditableCellWidget(
                                key: ValueKey('fare_$rowKeyId'),
                                initialValue: booking.fares,
                                onChanged: (val) {
                                  booking.fares = (double.tryParse(val) ?? 0.0).toString();
                                  controller.recalculateDriverCommissionRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('pc_$rowKeyId'),
                                initialValue: booking.parkingCharges,
                                onChanged: (val) {
                                  booking.parkingCharges = (double.tryParse(val) ?? 0.0).toString();
                                  controller.recalculateDriverCommissionRow(booking);
                                },
                              ),

                              EditableCellWidget(
                                key: ValueKey('wc_$rowKeyId'),
                                initialValue: booking.waitingCharges,
                                onChanged: (val) {
                                  booking.waitingCharges = (double.tryParse(val) ?? 0.0).toString();
                                  controller.recalculateDriverCommissionRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('edc_$rowKeyId'),
                                initialValue: booking.extraDropCharges,
                                onChanged: (val) {
                                  booking.extraDropCharges = (double.tryParse(val) ?? 0.0).toString();
                                  controller.recalculateDriverCommissionRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('cc_$rowKeyId'),
                                initialValue: booking.congestionCharges,
                                onChanged: (val) {
                                  booking.congestionCharges = (double.tryParse(val) ?? 0.0).toString();
                                  controller.recalculateDriverCommissionRow(booking);
                                },
                              ),
                              Center(child: Text(controller.calculateWithoutCommission(booking))),
                              Center(child: Text(controller.calculateFinalDriverComm(booking))),
                              Center(child: Text(controller.calculateBookingTotalCharges(booking))),
                              // Center(child: Text("${booking.totalCharges ?? "0"}")),
                              Center(
                                child: CustomButton(
                                  verticalPadding: 0.0,
                                  width: 55,
                                  height: 26,
                                  borderRadius: 4,
                                  btnText: "SAVE",
                                  btnColor: DynamicColors.primaryClr,
                                  style: mozillaTextRegularText(fontSize: 10, color: DynamicColors.whiteClr),
                                  onTap: () async {
                                    if (booking != null) {
                                      await controller.updateBookingCharges(booking);
                                      controller.calculateUpdateTotals();
                                      controller.update();
                                    }
                                  },
                                ),
                              ),
                            ];
                          },
                        ),
                      SizedBox(
                        height: 30,
                      ),
                      Padding(
                          padding: const EdgeInsets.only(right: 400.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  customWidget(title: AppText.cashTotal, value: "£ ${controller.updateCashTotalValue.toStringAsFixed(2)}"),
                                  customWidget(title: AppText.totalCommission, value: "£ ${controller.updateTotalCommissionVar.toStringAsFixed(2)}"),
                                  customWidget(title: AppText.owed, value: "£ ${controller.updateOwedVar.toStringAsFixed(2)}"),
                                  customWidget(title: AppText.total + ":", value: "£ ${controller.updateGrandTotalVar.toStringAsFixed(2)}"),
                                ],
                              ),
                              SizedBox(
                                width: 80,
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  customWidget(title: AppText.accountWCmm, value: "£ ${controller.updateAccountFareTotalVar.toStringAsFixed(2)}"),
                                  customWidget(title: AppText.accountWOCmm, value: "£ ${controller.updateAccountWOCmmVar.toStringAsFixed(2)}"),
                                  customWidget(title: AppText.parkingCongestion, value: "£ ${controller.updateParkingCongestionVar.toStringAsFixed(2)}"),
                                ],
                              ),
                            ],
                          ))
                    ]),
              ),
            ],
          );
        });
      }),
    );
  }

  Widget customWidget({title, value}) {
    if (title == null && value == null) return SizedBox(height: 30);
    return Row(
      children: [
        Padding(
          padding: EdgeInsets.only(left: 20.0),
          child: Text(
            // title ?? AppText.cashTotal,
            title ?? "",
            style: mozillaTextSemiBoldText(fontSize: 17, color: DynamicColors.textClr.withOpacity(0.8), fontWeight: FontWeight.w800),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: 5.0),
          child: Text(
            value ?? "0",
            style: mozillaTextSemiBoldText(fontSize: 17, color: DynamicColors.textClr.withOpacity(0.8), fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
