import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/customButton.dart';
import 'package:dashboard_new1/view/dashboard_view/Controller/dashboard_controller.dart';
import 'package:dashboard_new1/view/dashboard_view/widgets/time_picker_widget.dart';
import 'package:dashboard_new1/view/dashboard_view/widgets/user_info_widget.dart';
import 'package:dashboard_new1/view/page_scroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../component/color.dart';
import '../../../../component/textStyle.dart';
import '../../../../component/text_widget.dart';
import '../../../alert/stripe_payment.dart';
import '../../../alert/update_invoice_email_alt.dart';
import '../../../component/editable_cell_widget.dart';
import '../../../component/responsive_datatable_widget.dart';
import '../../../routes/app_pages.dart';
import '../../../utils/new_window.dart';
import '../controller/account_invoice_controller.dart';

class UpdateAccountInvoiceScreen extends StatefulWidget {
  final String? invoiceType;

  const UpdateAccountInvoiceScreen({super.key, this.invoiceType});

  @override
  State<UpdateAccountInvoiceScreen> createState() =>
      _UpdateAccountInvoiceScreenState();
}

class _UpdateAccountInvoiceScreenState
    extends State<UpdateAccountInvoiceScreen> {
  int selectedRowIndex = 0;
  final int totalRows = 5;

  InvoiceController controller = Get.isRegistered<InvoiceController>()
      ? Get.find<InvoiceController>()
      : Get.put(InvoiceController());

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    shortCutKeyValue.value = "UpdateAccountInvoiceScreen";
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    double width = WidgetsBinding
            .instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

    return PageScrollWrapper(
      child: GetBuilder<InvoiceController>(
          initState: (state) {
            controller.getSubsidiary();
          },

          builder: (controller) {
        final effectiveInvoiceType = widget.invoiceType ??
            controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.invoiceType;
        return LayoutBuilder(builder: (context, constraints) {

          final double maxWidth = constraints.maxWidth;
          final bool isMobile = maxWidth < 600;
          final bool isTablet = maxWidth >= 600 && maxWidth < 1024;

          // Instead of fixed width, we calculate flexible field widths
          final double fieldWidth = isMobile
              ? maxWidth // full width
              : isTablet
                  ? maxWidth / 2
                  : maxWidth / 4;

          return Wrap(
            runSpacing: 10,
            spacing: 10,
            children: [
              Container(
                width: Get.width,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                color: DynamicColors.gryClr.withOpacity(0.5),
                child: Row(
                  children: [
                    Text(accountInvoiceTitle(effectiveInvoiceType), style: titleDesign()),
                    Spacer(),
                    CustomButton(
                      verticalPadding: 0.0,
                      width: 65,
                      height: 30,
                      borderRadius: 4,
                      btnText: "STRIPE PAY",
                      style: mozillaTextRegularText(
                          fontSize: 10, color: DynamicColors.whiteClr),
                      onTap: () {
                        StripePayment.show();
                      },
                    ),
                    SizedBox(width: 5),
                    Obx(() {
                      final invoice = controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice;
                      return CustomButton(
                        verticalPadding: 0.0,
                        width: 100,
                        height: 30,
                        borderRadius: 4,
                        btnText: controller.isPaid.value ? "MARK AS PAID" : "MARK AS UNPAID",
                        btnColor: controller.isPaid.value ? Colors.green : DynamicColors.primaryClr,
                        style: mozillaTextRegularText(fontSize: 10, color: DynamicColors.whiteClr),
                        onTap: () {
                          if (invoice != null) {
                            controller.togglePaidStatus(invoice);
                          } else {
                            BotToast.showText(text: "Invoice data not loaded yet");
                          }
                        },
                      );
                    }),
                    SizedBox(width: 5),
                    CustomButton(
                      verticalPadding: 0.0,
                      width: 45,
                      height: 30,
                      borderRadius: 4,
                      btnText: "EMAIL",
                      style: mozillaTextRegularText(
                          fontSize: 10, color: DynamicColors.whiteClr),
                      onTap: () {
                        EmailInvoiceAlert.show(invoiceType: effectiveInvoiceType);
                      },
                    ),
                    SizedBox(width: 5),
                    // EXPORT
                    PopupMenuButton<String>(
                      tooltip: "Export Options",
                      offset: const Offset(0, 40),
                      onSelected: (value) {
                        if (value == 'pdf') {
                          controller.downloadApiContentAsFile(); // PDF function
                        } else if (value == 'excel') {
                          controller.downloadApiContentAsExcel(); // Excel function
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        // --- PDF Option ---
                        PopupMenuItem<String>(
                          value: 'pdf',
                          child: Row(
                            children: [
                              const Icon(Icons.picture_as_pdf, color: Colors.red, size: 20),
                              const SizedBox(width: 10),
                              Text("Download PDF", style: mozillaTextRegularText(fontSize: 12)),
                            ],
                          ),
                        ),
                        // --- Excel Option ---
                        PopupMenuItem<String>(
                          value: 'excel',
                          child: Row(
                            children: [
                              const Icon(Icons.table_view, color: Colors.green, size: 20), // Excel icon
                              const SizedBox(width: 10),
                              Text("Download Excel", style: mozillaTextRegularText(fontSize: 12)),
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
                        child: Text(
                          "EXPORT",
                          style: mozillaTextRegularText(fontSize: 10, color: DynamicColors.whiteClr),
                        ),
                      ),
                    ),
                    SizedBox(width: 5),
                    CustomButton(
                      verticalPadding: 0.0,
                      width: 45,
                      height: 30,
                      borderRadius: 4,
                      btnText: "VIEW",
                      style: mozillaTextRegularText(
                          fontSize: 10, color: DynamicColors.whiteClr),
                      onTap: () {
                        final invoice = controller.updateInvoiceByIdModel;
                        if (invoice?.accountInvoice?.accountInvoice == null) {
                          BotToast.showText(text: "NO INVOICE DATA FOUND");
                          return;
                        }
                        openScreenInNewWindow(
                          Routes.accountInvoiceView,
                          data: invoice,
                        );
                      },
                    ),
                    SizedBox(width: 5),

                    CustomButton(
                      verticalPadding: 0.0,
                      width: 45,
                      height: 30,
                      borderRadius: 4,
                      btnText: "SAVE",
                      style: mozillaTextRegularText(
                          fontSize: 10, color: DynamicColors.whiteClr),
                      onTap: () {
                        final invoice = controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice;
                        if (invoice != null) {
                          controller.updateBookingAmount(invoice);
                        } else {
                          BotToast.showText(text: "No invoice data found to save");
                        }
                      },
                    ),
                    SizedBox(width: 30),
                  ],
                ),

              ),
              SizedBox(
                height: 8,
              ),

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
                  child: Text((controller.invoiceDateController ?? "").split('-').map((e) => e.padLeft(2, '0')).join('-')),
                ),
              ),
              labeledField(
                context: context,
                isMobile: isMobile,
                label: AppText.invoiceDueDate,
                column: true,
                width: fieldWidth / 1.8,
                child: SizedBox(height: 30,
                    child: KeyboardDatePicker(
                      key: ValueKey(controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.invoiceDueDate),
                      initialDate: controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.invoiceDueDate ?? DateTime.now(),
                      onChanged: (date) {
                    setState(() {
                      controller.invoiceDueDateController = "${date.year}-${date.month}-${date.day}";
                      print(date);
                    });
                  },
                  onSubmitted: (date) {
                    setState(() {
                      controller.invoiceDueDateController = "${date.year}-${date.month}-${date.day}";
                    });
                    print("User pressed enter: $date");
                  },

                )
                )),
              Padding(
                  padding: EdgeInsets.only(top: 15),
                  child: RichText(
                      text: TextSpan(
                          text: 'INVOICE #',
                          style: mozillaTextSemiBoldText(
                              fontWeight: FontWeight.bold),
                          children: [
                        TextSpan(
                            text: (controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.invoiceNumber.toString() ?? "").toUpperCase(),
                            style: mozillaTextRegularText(
                                color: DynamicColors.redClr)
                        )
                      ]))),

              labeledField(
                context: context,
                isMobile: isMobile,
                label: "SUBSIDIARY",
                column: true,
                width: fieldWidth / 1.5,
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
                    controller.subsidiaries?.name ?? "").toUpperCase(),
                    style: TextStyle(color: Colors.black87),
                  ),
                ),
              ),

              labeledField(
                context: context,
                isMobile: isMobile,
                label: "DEPARTMENT",
                column: true,
                width: fieldWidth / 1.5,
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
                    controller.selectDepartmentData?.name ?? "").toUpperCase(),
                    style: TextStyle(color: Colors.black87),
                  ),
                ),
              ),

              labeledField(
                context: context,
                isMobile: isMobile,
                label: "ACCOUNT",
                column: true,
                width: fieldWidth / 1.5,
                child: Container(
                  height: 30,
                  alignment: Alignment.centerLeft,
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.grey.shade100,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text((controller.selectAccountValue?.name ?? "").toUpperCase())),
                      Icon(Icons.arrow_drop_down, size: 20, color: Colors.grey),
                    ],
                  ),
                ),
              ),

              Padding(padding: EdgeInsetsGeometry.only(left: 10),
              child: labeledField(
                context: context,
                isMobile: isMobile,
                label: AppText.order,
                column: true,
                width: fieldWidth,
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
                    controller.orderNumber.text).toUpperCase(),
                    style: TextStyle(color: Colors.black87),
                  ),
                ),
              ),
          ),

              SizedBox(height: 8),

              controller.isLoadingUpdate
                  ? const Center(child: CircularProgressIndicator())
                  : ResponsiveDataTableWidget(
                  totalWidth: Get.width,
                  columnConfigs: [
                    TableColumnConfig(title: "REF #", sizeType: ColumnSizeType.medium,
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
                    TableColumnConfig(title: "CUST", sizeType: ColumnSizeType.medium,
                        onChanged: (v) {
                          controller.searchUpdateCustomer.value = v;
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
                    TableColumnConfig(title: "FARE", sizeType: ColumnSizeType.fixed, fixedWidth: 80,
                        onChanged: (v) {
                          controller.searchUpdateFare.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "PC", sizeType: ColumnSizeType.fixed, fixedWidth: 80,
                        onChanged: (v) {
                          controller.searchUpdatePc.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "WC", sizeType: ColumnSizeType.fixed, fixedWidth: 80,
                        onChanged: (v) {
                          controller.searchUpdateWc.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "EDC", sizeType: ColumnSizeType.fixed, fixedWidth: 80,
                        onChanged: (v) {
                          controller.searchUpdateEdc.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "M&G", sizeType: ColumnSizeType.fixed, fixedWidth: 80,
                        onChanged: (v) {
                          controller.searchUpdateMg.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "CC", sizeType: ColumnSizeType.fixed, fixedWidth: 80,
                        onChanged: (v) {
                          controller.searchUpdateCc.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "TOTAL", sizeType: ColumnSizeType.medium,
                        onChanged: (v) {
                          controller.searchUpdateTotal.value = v;
                          controller.onSearchUpdateInvoice();
                        }),
                    TableColumnConfig(title: "ACTIONS", sizeType: ColumnSizeType.fixed, fixedWidth: 70, removeSearching: true),
                  ],
                  items: [
                    ...(controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.accountInvoiceLineitems ?? []),
                    if (controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice != null) ...[
                      {'type': 'TOTAL'},
                      {'type': 'ADMIN_FEES'},
                      {'type': 'GRAND_TOTAL'},
                    ]
                  ],
                  rowBuilder: (item, widths) {

                    if (item is Map && item['type'] == 'TOTAL') {
                      return [
                        "", "", "", "", "", "", "",
                        Center(child: Text("TOTAL", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 18))),
                        Center(child: Text("£${controller.totalFare.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontSize: 18))),
                        Center(child: Text("£${controller.totalPC.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontSize: 18))),
                        Center(child: Text("£${controller.totalWC.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontSize: 18))),
                        Center(child: Text("£${controller.totalEDC.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontSize: 18))),
                        Center(child: Text("£${controller.totalMG.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontSize: 18))),
                        Center(child: Text("£${controller.totalCC.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontSize: 18))),
                        Center(child: Text("£${controller.subTotal.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 18))),
                        "",
                      ];
                    }

                    if (item is Map && item['type'] == 'ADMIN_FEES') {
                      return [
                        "", "", "", "", "", "", "",
                        Center(child: Text("ADMIN FEES", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 18))),
                        "", "", "", "", "", "",
                        Center(child: Text("£${controller.adminFees.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 18))),
                        "",
                      ];
                    }

                    if (item is Map && item['type'] == 'GRAND_TOTAL') {
                      final rawAmount = double.tryParse(controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.amount?.toString() ?? "0") ?? 0.0;
                      return [
                        "", "", "", "", "", "", "",
                        Center(child: Text("GRAND TOTAL", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 18))),
                        "", "", "", "", "", "",
                        Center(child: Text("£${rawAmount.toStringAsFixed(2)}", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 18))),
                        "",
                      ];
                    }

                    final lineItem = item;
                    final booking = lineItem.booking;
                    final rowKeyId = booking?.id ?? lineItem.id ?? lineItem.hashCode;

                    return [
                      (booking?.referenceNumber ?? "").toUpperCase(),
                      // "${booking?.pickupDate ?? ""} ${booking?.pickupTime ?? ""}",
                      "${(booking?.pickupDate ?? '').split('-').map((e) => e.padLeft(2, '0')).join('-')} ${booking?.pickupTime ?? ""}",
                      (booking?.pickup ?? "").toUpperCase(),
                      (booking?.dropoff ?? "").toUpperCase(),
                      (booking?.name ?? "").toUpperCase(),
                      (booking?.vehicleType?.name ?? "").toUpperCase(),
                      (booking?.journeyType?.journeyType ?? "").toUpperCase(),
                      (booking?.paymentType?.name ?? "").toUpperCase(),

                      EditableCellWidget(
                        key: ValueKey('fare_$rowKeyId'),
                        initialValue: booking?.fares?.toString() ?? "0.0",
                        onChanged: (val) {
                          if (booking == null) return;
                          booking.fares = double.tryParse(val) ?? 0.0;
                          controller.recalculateRowTotal(booking);
                        },
                      ),
                      EditableCellWidget(
                        key: ValueKey('pc_$rowKeyId'),
                        initialValue: booking?.parkingCharges?.toString() ?? "0.0",
                        onChanged: (val) {
                          if (booking == null) return;
                          booking.parkingCharges = double.tryParse(val) ?? 0.0;
                          controller.recalculateRowTotal(booking);
                        },
                      ),
                      EditableCellWidget(
                        key: ValueKey('wc_$rowKeyId'),
                        initialValue: booking?.waitingCharges?.toString() ?? "0.0",
                        onChanged: (val) {
                          if (booking == null) return;
                          booking.waitingCharges = double.tryParse(val) ?? 0.0;
                          controller.recalculateRowTotal(booking);
                        },
                      ),
                      EditableCellWidget(
                        key: ValueKey('edc_$rowKeyId'),
                        initialValue: booking?.extraDropCharges?.toString() ?? "0.0",
                        onChanged: (val) {
                          if (booking == null) return;
                          booking.extraDropCharges = double.tryParse(val) ?? 0.0;
                          controller.recalculateRowTotal(booking);
                        },
                      ),
                      EditableCellWidget(
                        key: ValueKey('mg_$rowKeyId'),
                        initialValue: booking?.meetAndGreet?.toString() ?? "0.0",
                        onChanged: (val) {
                          if (booking == null) return;
                          booking.meetAndGreet = double.tryParse(val) ?? 0.0;
                          controller.recalculateRowTotal(booking);
                        },
                      ),
                      EditableCellWidget(
                        key: ValueKey('cc_$rowKeyId'),
                        initialValue: booking?.congestionCharges?.toString() ?? "0.0",
                        onChanged: (val) {
                          if (booking == null) return;
                          booking.congestionCharges = double.tryParse(val) ?? 0.0;
                          controller.recalculateRowTotal(booking);
                        },
                      ),

                      Center(
                        child: Text(
                          "£${(booking?.totalCharges ?? 0.0).toStringAsFixed(2)}",
                          style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold),
                        ),
                      ),

                      Center(
                        child: CustomButton(
                          verticalPadding: 0.0,
                          width: 45,
                          height: 28,
                          borderRadius: 4,
                          btnText: "SAVE",
                          style: mozillaTextRegularText(fontSize: 9, color: DynamicColors.whiteClr),
                          onTap: () {
                            if (booking != null) {
                              controller.updateBookingCharges(booking);
                              print("Updating Booking ID: ${booking.id}");
                            }
                          },
                        ),
                      ),
                    ];
                  },
                ),
              SizedBox(height: 25,)
            ],
          );
        });
      }),
    );
  }
}
