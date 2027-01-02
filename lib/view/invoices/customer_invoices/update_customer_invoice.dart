import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/component/customButton.dart';
import 'package:dashboard_new1/component/textStyle.dart';
import 'package:dashboard_new1/view/page_scroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:intl/intl.dart';
import '../../../alert/update_customer_invoice_email.dart';
import '../../../component/editable_cell_widget.dart';
import '../../../component/responsive_datatable_widget.dart';
import '../../../component/text_widget.dart';
import '../../../routes/app_pages.dart';
import '../../../utils/new_window.dart';
import '../../dashboard_view/Controller/dashboard_controller.dart';
import '../../dashboard_view/widgets/time_picker_widget.dart';
import '../../dashboard_view/widgets/user_info_widget.dart';
import '../controller/customer_invoice_controller.dart';

class UpdateCustomerInvoiceScreen extends StatefulWidget {
  final String? invoiceType;

  const UpdateCustomerInvoiceScreen({super.key, this.invoiceType});

  @override
  State<UpdateCustomerInvoiceScreen> createState() => _UpdateCustomerInvoiceState();
}

class _UpdateCustomerInvoiceState extends State<UpdateCustomerInvoiceScreen> {
  CustomerInvoiceController controller =
  Get.isRegistered<CustomerInvoiceController>()
      ? Get.find<CustomerInvoiceController>()
      : Get.put(CustomerInvoiceController());

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    shortCutKeyValue.value = "UpdateCustomerInvoiceScreen";
  }

  @override
  Widget build(BuildContext context) {
    return PageScrollWrapper(
      child: GetBuilder<CustomerInvoiceController>(
          initState: (state) {},
          builder: (controller) {
            final effectiveInvoiceType = widget.invoiceType ??
                controller.customerInvoiceByIdModel?.customerInvoice?.invoiceType;
            return LayoutBuilder(builder: (context, constraints) {
              final double maxWidth = constraints.maxWidth;
              final bool isMobile = maxWidth < 600;
              final bool isTablet = maxWidth >= 600 && maxWidth < 1024;

              final double totalAvailableWidth = constraints.maxWidth;
              final double fieldWidth = isMobile
                  ? maxWidth // full width
                  : isTablet
                  ? maxWidth / 2
                  : maxWidth / 4;
              return SingleChildScrollView(
                  child: Wrap(
                    runSpacing: 10,
                    spacing: 10,
                    children: [
                      Container(
                        width: Get.width,
                        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        color: DynamicColors.gryClr.withOpacity(0.5),
                        child: Row(
                          children: [
                            Text(customerInvoiceTitle(effectiveInvoiceType), style: titleDesign()),
                            Spacer(),
                            Obx(() => CustomButton(
                              verticalPadding: 0.0,
                              width: 100,
                              height: 30,
                              borderRadius: 4,
                              btnText: controller.isPaid.value ? "PAID" : "UNPAID",
                              btnColor: controller.isPaid.value ? Colors.green : DynamicColors.primaryClr,
                              style: mozillaTextRegularText(
                                  fontSize: 10, color: DynamicColors.whiteClr),
                              onTap: () {
                                controller.togglePaidStatus();
                              },
                            )),
                            SizedBox(width: 5),
                            CustomButton(
                              verticalPadding: 0.0,
                              width: 75,
                              height: 30,
                              borderRadius: 4,
                              btnText: "EMAIL",
                              style: mozillaTextRegularText(
                                  fontSize: 10, color: DynamicColors.whiteClr),
                              onTap: () {
                                EmailCustomerInvoiceAlert.show(
                                  invoiceType: effectiveInvoiceType,
                                );
                              },
                            ),
                            SizedBox(width: 5),
                            PopupMenuButton<String>(
                              tooltip: "Export Options",
                              offset: const Offset(0, 40),
                              onSelected: (value) {
                                if (value == 'pdf') {
                                  controller.downloadPdfFile();
                                } else if (value == 'excel') {
                                  controller.downloadExel();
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
                                          style:
                                          mozillaTextRegularText(
                                              fontSize: 12)),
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
                                          style:
                                          mozillaTextRegularText(
                                              fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                              child: Container(
                                width: 75,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: DynamicColors.primaryClr,
                                  borderRadius:
                                  BorderRadius.circular(4),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  "EXPORT",
                                  style: mozillaTextRegularText(
                                      fontSize: 10,
                                      color: DynamicColors.whiteClr),
                                ),
                              ),
                            ),
                            SizedBox(width: 5),
                            CustomButton(
                                verticalPadding: 0.0,
                                width: 75,
                                height: 30,
                                borderRadius: 4,
                                btnText: "VIEW",
                                style: mozillaTextRegularText(
                                    fontSize: 10, color: DynamicColors.whiteClr),
                                onTap: () {
                                  final invoice = controller.customerInvoiceByIdModel;
                                  if (invoice?.customerInvoice == null) {
                                    BotToast.showText(text: "NO INVOICE DATA FOUND");
                                    return;
                                  }
                                  openScreenInNewWindow(
                                    Routes.customerInvoiceView,
                                    data: invoice,
                                  );
                                }
                            ),
                            SizedBox(width: 5),
                            CustomButton(
                              verticalPadding: 0.0,
                              width: 75,
                              height: 30,
                              borderRadius: 4,
                              btnText: "SAVE",
                              style: mozillaTextRegularText(
                                  fontSize: 10, color: DynamicColors.whiteClr),
                              onTap: () {
                                final invoice = controller.customerInvoiceByIdModel?.customerInvoice;
                                if (invoice != null) {
                                  controller.updateBooking(invoice);
                                }
                                else {
                                  BotToast.showText(text: "NO INVOICE DATA FOUND TO SAVE");
                                }
                              },
                            ),
                            SizedBox(width: 30),
                          ],
                        ),
                      ),

                      SizedBox(height: 8),

                      Padding(padding: const EdgeInsets.all(18.0),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.invoiceDate,
                                  column: true,
                                  width: fieldWidth / 1.9,
                                  child: Container(
                                    height: 30,
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(4),
                                      color: Colors.grey.shade100,
                                    ),
                                    child: Text(
                                      (controller.customerInvoiceDateController != null &&
                                          controller.customerInvoiceDateController!.isNotEmpty)
                                          ? DateFormat("yyyy-MM-dd").format(
                                          DateFormat("yyyy-M-d").parse(controller.customerInvoiceDateController!))
                                          : "",
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                labeledField(
                                    context: context,
                                    isMobile: isMobile,
                                    label: AppText.invoiceDueDate,
                                    column: true,
                                    width: fieldWidth / 1.8,
                                    child: SizedBox(height: 30,
                                        child: KeyboardDatePicker(
                                          key: ValueKey(controller.customerInvoiceByIdModel?.customerInvoice?.invoiceDueDate),
                                          initialDate: controller.customerInvoiceByIdModel?.customerInvoice?.invoiceDueDate ?? DateTime.now(),
                                          onChanged: (date) {
                                            setState(() {
                                              controller.customerInvoiceDueDateController = "${date.year}-${date.month}-${date.day}";
                                              print(date);
                                            });
                                          },
                                          onSubmitted: (date) {
                                            setState(() {
                                              controller.customerInvoiceDueDateController = "${date.year}-${date.month}-${date.day}";
                                            });
                                            print("User pressed enter: $date");
                                          },
                                        )
                                    )),
                                const SizedBox(width: 12),
                                Padding(
                                    padding: EdgeInsets.only(top: 25),
                                    child: RichText(
                                        text: TextSpan(
                                            text: 'INVOICE #',
                                            style: mozillaTextSemiBoldText(
                                                fontWeight: FontWeight.bold),
                                            children: [
                                              TextSpan(
                                                  text: (controller.customerInvoiceByIdModel?.customerInvoice?.invoiceNumber.toString() ?? "").toUpperCase(),
                                                  style: mozillaTextSemiBoldText(color: DynamicColors.redClr)
                                              )
                                            ]))),
                              ])),

                      // SizedBox(height: 4),
                      Padding(padding: const EdgeInsets.all(18.0),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.name,
                                  column: true,
                                  width: fieldWidth / 1.1,
                                  child: Container(
                                    height: 30,
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(4),
                                      color: Colors.grey.shade100,
                                    ),
                                    child: Text((
                                        controller.updateNameController.text).toUpperCase(),
                                      style: TextStyle(color: Colors.black87),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.email,
                                  column: true,
                                  width: fieldWidth / 1.1,
                                  child: Container(
                                    height: 30,
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(4),
                                      color: Colors.grey.shade100,
                                    ),
                                    child: Text((
                                        controller.updateEmailController.text).toUpperCase(),
                                      style: TextStyle(color: Colors.black87),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.mobile,
                                  column: true,
                                  width: fieldWidth / 1.1,
                                  child: Container(
                                    height: 30,
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(4),
                                      color: Colors.grey.shade100,
                                    ),
                                    child: Text((
                                        controller.updateMobileController.text).toUpperCase(),
                                      style: TextStyle(color: Colors.black87),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.tel,
                                  column: true,
                                  width: fieldWidth / 1.1,
                                  child: Container(
                                    height: 30,
                                    alignment: Alignment.centerLeft,
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(4),
                                      color: Colors.grey.shade100,
                                    ),
                                    child: Text((
                                        controller.updateTelephoneController.text).toUpperCase(),
                                      style: TextStyle(color: Colors.black87),
                                    ),
                                  ),
                                ),
                              ])),

                      controller.isLoadingUpdate
                          ? const Center(child: CircularProgressIndicator())
                          : ResponsiveDataTableWidget(
                          totalWidth: totalAvailableWidth,
                          columnConfigs: [
                            TableColumnConfig(title: "REF#", sizeType: ColumnSizeType.medium,
                                onChanged: (v) {
                                  controller.searchUpdateRef.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "DATETIME", sizeType: ColumnSizeType.medium,
                                onChanged: (v) {
                                  controller.searchUpdateDateTime.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "PICKUP", sizeType: ColumnSizeType.large,
                                onChanged: (v) {
                                  controller.searchUpdatePickup.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "DROPOFF", sizeType: ColumnSizeType.large,
                                onChanged: (v) {
                                  controller.searchUpdateDropOff.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "VEH", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateVehicle.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "J/T", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateJourType.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "P/T", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdatePaymentType.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "FARE", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateFare.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "PC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdatePc.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "WC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateWc.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "EDC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateEdc.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "M&G", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateMg.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "CC", sizeType: ColumnSizeType.small,
                                onChanged: (v) {
                                  controller.searchUpdateCc.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "TOTAL", sizeType: ColumnSizeType.medium,
                                onChanged: (v) {
                                  controller.searchUpdateTotal.value = v;
                                  controller.onSearchUpdateInvoice();
                                }),
                            TableColumnConfig(title: "ACTIONS", sizeType: ColumnSizeType.fixed, fixedWidth: 65, removeSearching: true),
                          ],
                          items: [
                            ...(controller.customerInvoiceByIdModel?.customerInvoice?.customerInvoiceLineitems ?? []),
                            if (controller.customerInvoiceByIdModel?.customerInvoice != null)
                              "TOTAL_ROW"
                          ],
                          rowBuilder: (item, widths) {
                            if (item == "TOTAL_ROW") {
                              return [
                                "",
                                "",
                                "",
                                "",
                                "",
                                "",
                                Center(
                                  child: Text("TOTAL",
                                      style: mozillaTextSemiBoldText(
                                          fontWeight: FontWeight.w900, fontSize: 14)),
                                ),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('fare').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('pc').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('wc').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('edc').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('mg').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('cc').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                Center(child: Text("£ ${controller.getUpdateColumnTotal('total').toStringAsFixed(2)}",
                                        style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                                "",
                              ];
                            }

                            final lineItem = item;
                            final booking = lineItem.booking;
                            final rowKeyId = booking?.id ?? lineItem.id ?? lineItem.hashCode;
                            return [
                              (booking?.referenceNumber ?? "").toUpperCase(),
                              "${booking?.pickupDate != null ? DateFormat("yyyy-MM-dd").format(DateFormat("yyyy-M-d").parse(booking!.pickupDate.toString())) : "-"} ${booking?.pickupTime != null ? booking!.pickupTime.toString().split('.')[0].substring(0, 5) : ""}",
                              (booking?.pickup ?? "").toUpperCase(),
                              (booking?.dropoff ?? "").toUpperCase(),
                              (booking?.vehicleType?.name ?? "").toUpperCase(),
                              (booking?.journeyType?.journeyType ?? "").toUpperCase(),
                              (booking?.paymentType?.name ?? "").toUpperCase(),
                              EditableCellWidget(
                                key: ValueKey('fare_$rowKeyId'),
                                initialValue: (booking?.fares ?? 0).toString(),
                                onChanged: (val) {
                                  if (booking == null) return;
                                  booking.fares = double.tryParse(val) ?? 0.0;
                                  controller.recalculateTotalRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('pc_$rowKeyId'),
                                initialValue: (booking?.parkingCharges ?? 0).toString(),
                                onChanged: (val) {
                                  if (booking == null) return;
                                  booking.parkingCharges = int.tryParse(val) ?? 0;
                                  controller.recalculateTotalRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('wc_$rowKeyId'),
                                initialValue: (booking?.waitingCharges ?? 0).toString(),
                                onChanged: (val) {
                                  if (booking == null) return;
                                  booking.waitingCharges = int.tryParse(val) ?? 0;
                                  controller.recalculateTotalRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('edc_$rowKeyId'),
                                initialValue: (booking?.extraDropCharges ?? 0).toString(),
                                onChanged: (val) {
                                  if (booking == null) return;
                                  booking.extraDropCharges = int.tryParse(val) ?? 0;
                                  controller.recalculateTotalRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('mg_$rowKeyId'),
                                initialValue: (booking?.meetAndGreet ?? 0).toString(),
                                onChanged: (val) {
                                  if (booking == null) return;
                                  booking.meetAndGreet = int.tryParse(val) ?? 0;
                                  controller.recalculateTotalRow(booking);
                                },
                              ),
                              EditableCellWidget(
                                key: ValueKey('cc_$rowKeyId'),
                                initialValue: (booking?.congestionCharges ?? 0).toString(),
                                onChanged: (val) {
                                  if (booking == null) return;
                                  booking.congestionCharges = int.tryParse(val) ?? 0;
                                  controller.recalculateTotalRow(booking);
                                },
                              ),
                              Center(
                                  child: Text(booking == null
                                      ? "0.00"
                                      : controller.calculateTotalCharges(booking))),
                              Center(
                                child: CustomButton(
                                  verticalPadding: 0.0,
                                  width: 55,
                                  height: 26,
                                  borderRadius: 4,
                                  btnText: "SAVE",
                                  btnColor: DynamicColors.primaryClr,
                                  style: mozillaTextRegularText(
                                      fontSize: 10, color: DynamicColors.whiteClr),
                                  onTap: () async {
                                    if (booking != null) {
                                      await controller.updateBookingCharges(booking);
                                      controller.update();
                                    }
                                  },
                                ),
                              ),
                            ];
                          }),
                    ],
                  ));
            });
          }),
    );
  }
}