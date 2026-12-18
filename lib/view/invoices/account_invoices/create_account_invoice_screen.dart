import 'package:dashboard_new1/component/customButton.dart';
import 'package:dashboard_new1/component/dropdown_button.dart';
import 'package:dashboard_new1/view/administration/model/list_subsDiary.dart';
import 'package:dashboard_new1/view/dashboard_view/Controller/dashboard_controller.dart';
import 'package:dashboard_new1/view/dashboard_view/widgets/time_picker_widget.dart';
import 'package:dashboard_new1/view/dashboard_view/widgets/user_info_widget.dart';
import 'package:dashboard_new1/view/page_scroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../component/color.dart';
import '../../../../component/textStyle.dart';
import '../../../../component/text_widget.dart';
import '../../../component/editable_cell_widget.dart';
import '../../../component/networks/api.dart';
import '../../../component/responsive_datatable_widget.dart';
import '../../dashboard_view/models/account_darshboard_model.dart';
import '../../setting/model/get_document_number_model.dart';
import '../controller/account_invoice_controller.dart';

class CreateAccountInvoiceScreen extends StatefulWidget {
  const CreateAccountInvoiceScreen({super.key});

  @override
  State<CreateAccountInvoiceScreen> createState() =>
      _CreateAccountInvoiceScreenState();
}

class _CreateAccountInvoiceScreenState
    extends State<CreateAccountInvoiceScreen> {
  int selectedRowIndex = 0;
  final int totalRows = 5;

  InvoiceController Controller = Get.isRegistered<InvoiceController>()
      ? Get.find<InvoiceController>()
      : Get.put(InvoiceController());
  List permissions = [];
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    permissions = Api().sp.read('all_permissions') ?? [];
    shortCutKeyValue.value = "CreateAccountInvoiceScreen";
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    double width = WidgetsBinding
            .instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

    return PageScrollWrapper(
      child: GetBuilder<InvoiceController>(initState: (state) {
        Controller.clearInvoiceData();
        Controller.getSubsidiary();
        Controller.getAccInvoiceNumber();
        Controller.subsidiaries = null;
        Controller.selectAccountValue = null;
        Controller.selectDepartmentData = null;
        Controller.orderNumber.clear();
        // Controller.fromDate = DateTime.now();
        // Controller.toDate = DateTime.now();
      }, builder: (controller) {
        return LayoutBuilder(builder: (context, constraints) {
          final double maxWidth = constraints.maxWidth;
          final bool isMobile = maxWidth < 600;
          final bool isTablet = maxWidth >= 600 && maxWidth < 1024;

          final double totalAvailableWidth = constraints.maxWidth;
          // Instead of fixed width, we calculate flexible field widths
          final double fieldWidth = isMobile
              ? maxWidth // full width
              : isTablet
                  ? maxWidth / 2
                  : maxWidth / 4;

          final preInvoice = controller.documentNumberModel?.documentNumbers?.firstWhere(
                (doc) => doc.documentTable == 'account_invoice',
            orElse: () => DocumentNumber(),
          );
          final String invoiceNo =
          "${preInvoice?.prefix ?? ''}${preInvoice?.endNumber ?? ''}".trim().toUpperCase();
          final bool hasInvoiceNo =
              preInvoice?.endNumber != null && preInvoice!.endNumber.toString().trim().isNotEmpty;
          final bool isInvoiceBlocked = !controller.isDocumentNumber && !hasInvoiceNo;


          return controller.isSubsidiary == true
              ? Center(child: CircularProgressIndicator())
              : Wrap(
                  runSpacing: 10,
                  spacing: 10,
                  children: [
                    Container(
                      width: Get.width,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 12),
                      color: DynamicColors.gryClr.withOpacity(0.5),
                      child: Text(AppText.accountInvoice, style: titleDesign()),
                    ),
                    if (isInvoiceBlocked)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 4.0),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            border: Border.all(color: Colors.red.shade300),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded,
                                  color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  "INVOICE NUMBER NOT FOUND, PLEASE CHECK THE DOCUMENT NUMBER",
                                  style: mozillaTextSemiBoldText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: DynamicColors.redClr,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              CustomButton(
                                verticalPadding: 0.0,
                                width: 75,
                                height: 28,
                                borderRadius: 4,
                                btnText: "RETRY",
                                style: mozillaTextRegularText(
                                    fontSize: 10, color: DynamicColors.whiteClr),
                                onTap: () => controller.getAccInvoiceNumber(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    IgnorePointer(
                      ignoring: controller.isDocumentNumber || isInvoiceBlocked,
                      child: Opacity(
                        opacity: isInvoiceBlocked ? 0.5 : 1.0,
                        child: Wrap(
                          runSpacing: 10,
                          spacing: 10,
                          children: [
                    const SizedBox(height: 8),
                    labeledField(
                      context: context,
                      isMobile: isMobile,
                      label: AppText.invoiceDate,
                      column: true,
                      width: fieldWidth / 1.8,
                      child: SizedBox(
                          height: 35,
                          child: KeyboardDatePicker(
                            key: ValueKey("invoice_date_${controller.datePickerKey}"),
                            initialDate: DateTime.now(),
                            onChanged: (date) {
                              setState(() {
                                controller.invoiceDateController =
                                    "${date.year}-${date.month}-${date.day}";
                                print(date);
                              });
                            },
                            onSubmitted: (date) {
                              setState(() {
                                controller.invoiceDateController =
                                    "${date.year}-${date.month}-${date.day}";
                              });
                              print("User pressed enter: $date");
                            },
                          )),
                    ),
                    labeledField(
                      context: context,
                      isMobile: isMobile,
                      label: AppText.invoiceDueDate,
                      column: true,
                      width: fieldWidth / 1.8,
                      child: SizedBox(
                          height: 35,
                          child: KeyboardDatePicker(
                            key: ValueKey("invoice_due_date_${controller.datePickerKey}"),
                            initialDate:
                                DateTime.now().add(Duration(days: 7)),
                            onChanged: (date) {
                              setState(() {
                                controller.invoiceDueDateController =
                                    "${date.year}-${date.month}-${date.day}";
                                print(date);
                              });
                            },
                            onSubmitted: (date) {
                              setState(() {
                                controller.invoiceDueDateController =
                                    "${date.year}-${date.month}-${date.day}";
                              });
                              print("User pressed enter: $date");
                            },
                          )),
                    ),
                    Padding(
                        padding: EdgeInsets.only(top: 25),
                        child: RichText(
                            text: TextSpan(
                                text: 'INVOICE #',
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold),
                                children: [
                                  TextSpan(
                                    text: controller.isDocumentNumber
                                        ? " LOADING..."
                                        : (hasInvoiceNo ? " $invoiceNo" : " NOT FOUND"),
                                    style: mozillaTextSemiBoldText(color: DynamicColors.redClr, fontWeight: FontWeight.bold),
                                  ),
                                ])
                        )
                    ),
                    CustomDropdownField<Subsidiaries>(
                      height: 35,
                      text: AppText.subsidiary,
                      width: fieldWidth / 1.5,
                      label: AppText.subsidiary,
                      items: controller.subsDiaryModel?.subsidiaries ?? [],
                      value: controller.subsidiaries,
                      itemLabel: (item) => item.name ?? "",
                      onChanged: (val) {
                        controller.subsidiaries = val;
                        controller.selectAccountValue = null;
                        controller.selectDepartmentData = null;
                        controller.dashboardAccountData = null;
                        controller.getAccountData(subsidiariesId: val!.id);
                      },
                    ),
                    CustomDropdownField<DashboardAccountObject>(
                      height: 35,
                      text: "ACCOUNT",
                      width: fieldWidth / 1.5,
                      label: "ACCOUNT",
                      items: controller.dashboardAccountData?.accounts ?? [],
                      value: (controller.dashboardAccountData?.accounts?.contains(controller.selectAccountValue) ?? false)
                          ? controller.selectAccountValue
                          : null,
                      itemLabel: (item) => item.name ?? "",
                      onChanged: (val) {
                        controller.selectAccountValue = val;
                        controller.selectDepartmentData = null;
                        controller.update();
                      },
                    ),
                    CustomDropdownField<DepartmentObject>(
                      height: 35,
                      text: "DEPARTMENT",
                      width: fieldWidth / 1.5,
                      label: "DEPARTMENT",
                      items: controller.selectAccountValue?.departments ?? [],
                      value: (controller.selectAccountValue?.departments?.contains(controller.selectDepartmentData) ?? false)
                          ? controller.selectDepartmentData
                          : null,
                      itemLabel: (item) => item.name ?? "",
                      onChanged: (val) {
                        controller.selectDepartmentData = val;
                        controller.update();
                      },
                    ),


                    // Column(
                    //   crossAxisAlignment: CrossAxisAlignment.start,
                    //   children: [
                    //     Text("ACCOUNT",
                    //         style: mozillaTextSemiBoldText(
                    //           context: context,
                    //           fontSize: 13,
                    //         )),
                    //     SizedBox(
                    //       height: 35,
                    //       width: fieldWidth / 1.5,
                    //       child: DropdownButtonFormField<DashboardAccountObject>(
                    //         decoration: const InputDecoration(
                    //           border: OutlineInputBorder(),
                    //           isDense: true,
                    //         ),
                    //         value: (controller.dashboardAccountData?.accounts?.contains(controller.selectAccountValue) ?? false)
                    //             ? controller.selectAccountValue
                    //             : null,
                    //         items: controller.dashboardAccountData == null
                    //             ? []
                    //             : controller.dashboardAccountData!.accounts!
                    //                 .map((account) =>
                    //                     DropdownMenuItem<DashboardAccountObject>(
                    //                       value: account,
                    //                       child: Text(
                    //                         account.name ?? "",
                    //                         style: mozillaTextRegularText(
                    //                           fontSize: 12,
                    //                           color: DynamicColors.textClr,
                    //                         ),
                    //                       ),
                    //                     ))
                    //                 .toList(),
                    //         onChanged: (v) {
                    //           controller.selectAccountValue = v;
                    //           controller.selectDepartmentData = null;
                    //           controller.update();
                    //         },
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    // Column(
                    //   crossAxisAlignment: CrossAxisAlignment.start,
                    //   children: [
                    //     Text("DEPARTMENT",
                    //         style: mozillaTextSemiBoldText(
                    //           context: context,
                    //           fontSize: 13,
                    //         )),
                    //     SizedBox(
                    //       height: 35,
                    //       width: fieldWidth / 1.5,
                    //       child: DropdownButtonFormField<DepartmentObject>(
                    //         decoration: const InputDecoration(
                    //           border: OutlineInputBorder(),
                    //           isDense: true,
                    //         ),
                    //         value: (controller.selectAccountValue?.departments?.contains(controller.selectDepartmentData) ?? false)
                    //             ? controller.selectDepartmentData
                    //             : null,
                    //         items: controller.selectAccountValue == null
                    //             ? []
                    //             : controller.selectAccountValue!.departments!
                    //                 .map((department) =>
                    //                     DropdownMenuItem<DepartmentObject>(
                    //                       value: department,
                    //                       child: Text(
                    //                         department.name ?? "",
                    //                         style: mozillaTextRegularText(
                    //                           fontSize: 12,
                    //                           color: DynamicColors.textClr,
                    //                         ),
                    //                       ),
                    //                     ))
                    //                 .toList(),
                    //         onChanged: (v) {
                    //           controller.selectDepartmentData = v;
                    //           controller.update();
                    //         },
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    Padding(padding: EdgeInsetsGeometry.only(left: 10),
                    child: CustomDropdownField<String>(
                      height: 35,
                      text: AppText.order,
                      width: fieldWidth / 1.5,
                      label: AppText.order,
                      items: (controller.selectAccountValue?.orderNumbers ?? [])
                          .map((e) => e["order_number"]?.toString() ?? "")
                          .toList(),
                      value: controller.selectOrderNumber,
                      itemLabel: (item) => item,
                      onChanged: (val) {
                        controller.selectOrderNumber = val;
                        controller.orderNumber.text = val ?? "";
                        controller.update();
                      },
                    ),
                    ),
                    labeledField(
                      column: true,
                      context: context,
                      isMobile: isMobile,
                      label: AppText.from,
                      width: fieldWidth / 1.8,
                      child: SizedBox(
                          height: 35,
                          child: KeyboardDatePicker(
                            key: ValueKey("from_date_${controller.datePickerKey}"),
                            initialDate: controller.fromDate.isNotEmpty
                                ? DateTime.parse(controller.fromDate)
                                : DateTime.now().subtract(Duration(days: 7)),
                            onChanged: (date) {
                              controller.fromDate = date.toIso8601String().split("T").first;
                              controller.update();
                            },
                            onSubmitted: (date) {
                              controller.fromDate = date.toIso8601String().split("T").first;
                              controller.update();
                            },
                          ),
                      )),
                    SizedBox(
                      width: 15,
                    ),
                    labeledField(
                      column: true,
                      context: context,
                      isMobile: isMobile,
                      label: AppText.to,
                      width: fieldWidth / 1.8,
                      child: SizedBox(
                          height: 35,
                          child:  KeyboardDatePicker(
                            key: ValueKey("to_date_${controller.datePickerKey}"),
                            initialDate: controller.toDate.isNotEmpty
                                ? DateTime.parse(controller.toDate)
                                : DateTime.now(),
                            onChanged: (date) {
                              controller.toDate = date.toIso8601String().split("T").first;
                              controller.update();
                              },
                            onSubmitted: (date) {
                              controller.toDate = date.toIso8601String().split("T").first;
                              controller.update();
                              },
                          )
                      ),
                    ),
                    SizedBox(width: 50),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: CustomButton(
                        verticalPadding: 0.0,
                        width: 80,
                        height: 30,
                        borderRadius: 4,
                        btnText: AppText.filter,
                        style: mozillaTextSemiBoldText(
                            fontSize: 10, color: DynamicColors.whiteClr),
                        onTap: () {
                          controller.getAccInvoiceNumber();
                          controller.getAccountInvoiceByFilter();
                          },
                      ),
                    ),
                    SizedBox(
                      width: 15,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: CustomButton(
                        verticalPadding: 0.0,
                        width: 80,
                        height: 30,
                        borderRadius: 4,
                        btnText: AppText.save,
                        style: mozillaTextSemiBoldText(
                            fontSize: 10, color: DynamicColors.whiteClr),
                        onTap: () {
                          Controller.addAccountInvoice(documentTableType: 'account_invoice');
                          },
                      ),
                    ),

                     controller.isLoadingInvoice
                         ? const Center(child: CircularProgressIndicator())
                         : ResponsiveDataTableWidget(
                        totalWidth: totalAvailableWidth,
                        columnConfigs: [
                          TableColumnConfig(
                            title: "SELECT",
                            sizeType: ColumnSizeType.fixed,
                            fixedWidth: 35,
                            removeSearching: true,
                            customHeader: Checkbox(
                              value: controller.isAllSelected,
                              onChanged: (val) {
                                controller.isAllSelected = val ?? false;
                                controller.selectedCreateBookingIds.clear();
                                if (controller.isAllSelected) {
                                  controller.selectedCreateBookingIds.addAll(
                                      controller.accountInvoiceBookingModel!.bookings!.map((e) => e.id!));
                                }
                                controller.recalculateCreateInvoiceTotal(null);
                                controller.update();
                              },
                            ),
                          ),
                          TableColumnConfig(title: "REF #", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvRef.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "DATETIME", sizeType: ColumnSizeType.medium,
                              onChanged: (v) {
                                controller.searchInvDateTime.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "PICKUP", sizeType: ColumnSizeType.large,
                              onChanged: (v) {
                                controller.searchInvPickup.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "DROPOFF", sizeType: ColumnSizeType.large,
                              onChanged: (v) {
                                controller.searchInvDropOff.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "CUST", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvCustomer.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "VEH", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvVehicle.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "J/T", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvJourType.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "P/T", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvPaymentType.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "FARE", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvFare.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "PC", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvPc.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "WC", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvWc.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "EDC", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvEdc.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "M&G", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvMg.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "CC", sizeType: ColumnSizeType.small,
                              onChanged: (v) {
                                controller.searchInvCc.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "TOTAL", sizeType: ColumnSizeType.medium,
                              onChanged: (v) {
                                controller.searchInvTotal.value = v;
                                controller.onSearchInvoice();
                              }),
                          TableColumnConfig(title: "ACTIONS", sizeType: ColumnSizeType.fixed, fixedWidth: 70, removeSearching: true),
                        ],
                        items: (controller.accountInvoiceBookingModel?.bookings?.isEmpty ?? true)
                            ? []
                            : [
                          ...(controller.accountInvoiceBookingModel?.bookings ?? []),
                          ...(controller.accountInvoiceBookingModel?.total ?? []).map((t) => {'type': 'TOTAL', 'data': t}),
                          ...(controller.accountInvoiceBookingModel?.total ?? []).map((t) => {'type': 'GRAND_TOTAL', 'data': t}),
                        ],
                        rowBuilder: (item, widths) {

                          if (item is Map && item['type'] == 'TOTAL') {
                            final totalData = item['data'];
                            return [
                              "", "", "", "", "", "", "", "",
                              Center(child: Text("TOTAL", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 14))),
                              Center(child: Text("£${totalData.fareTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontSize: 14, fontWeight: FontWeight.bold))),
                              Center(child: Text("£${totalData.parkingChargesTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontSize: 14, fontWeight: FontWeight.bold))),
                              Center(child: Text("£${totalData.waitingChargesTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontSize: 14, fontWeight: FontWeight.bold))),
                              Center(child: Text("£${totalData.extraDropChargesTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontSize: 14, fontWeight: FontWeight.bold))),
                              Center(child: Text("£${totalData.meetAndGreetTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontSize: 14, fontWeight: FontWeight.bold))),
                              Center(child:Text("£${totalData.congestionChargesTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontSize: 14, fontWeight: FontWeight.bold))),
                              Center(child: Text("£${totalData.total ?? "0.00"}", style: mozillaTextSemiBoldText(color: Colors.blue, fontSize: 14))),
                              "",
                            ];
                          }

                          if (item is Map && item['type'] == 'GRAND_TOTAL') {
                            final totalData = item['data'];
                            return [
                              "", "", "", "", "", "", "", "",
                              Center(child: Text("GRAND\nTOTAL", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 14))),
                              "", "", "", "", "", "",
                              Center(child: Text("£${totalData.grandTotal ?? "0.00"}", style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 14))),
                              "",
                            ];
                          }
                          final booking = item;
                          final rowKeyId = booking.id ?? booking.hashCode;
                          return [
                            Center(
                              child:
                            Checkbox(
                              value: controller.selectedCreateBookingIds.contains(booking.id),
                              onChanged: (val) {
                                if (val == true) {
                                  controller.selectedCreateBookingIds.add(booking.id!);
                                } else {
                                  controller.selectedCreateBookingIds.remove(booking.id);
                                }
                                controller.isAllSelected = controller.selectedCreateBookingIds.length ==
                                    controller.accountInvoiceBookingModel!.bookings!.length;
                                controller.recalculateCreateInvoiceTotal(null);
                                controller.update();
                              },
                            ),
                            ),
                            (booking.referenceNumber ?? "").toUpperCase(),
                            // "${booking.pickupDate ?? ""} ${booking.pickupTime ?? ""}",
                            "${(booking.pickupDate ?? "").split('-').length == 3 ? "${(booking.pickupDate ?? "").split('-')[0]}-${(booking.pickupDate ?? "").split('-')[1].padLeft(2, '0')}-${(booking.pickupDate ?? "").split('-')[2].padLeft(2, '0')}" : booking.pickupDate ?? ""} ${booking.pickupTime ?? ""}",
                            (booking.pickup ?? "").toUpperCase(),
                            (booking.dropoff ?? "").toUpperCase(),
                            (booking.name ?? "").toUpperCase(),
                            (booking.vehicleType?.name ?? "").toUpperCase(),
                            (booking.journeyType?.journeyType ?? "").toUpperCase(),
                            (booking.paymentType?.name ?? "").toUpperCase(),

                            EditableCellWidget(
                              key: ValueKey('fare_$rowKeyId'),
                              initialValue: booking.fares,
                              onChanged: (val) {
                                booking.fares = (double.tryParse(val) ?? 0.0).toString();
                                controller.recalculateCreateInvoiceTotal(booking);
                              },
                            ),
                            EditableCellWidget(
                              key: ValueKey('pc_$rowKeyId'),
                              initialValue: booking.parkingCharges,
                              onChanged: (val) {
                                booking.parkingCharges = (double.tryParse(val) ?? 0.0).toString();
                                controller.recalculateCreateInvoiceTotal(booking);
                              },
                            ),
                            EditableCellWidget(
                              key: ValueKey('wc_$rowKeyId'),
                              initialValue: booking.waitingCharges,
                              onChanged: (val) {
                                booking.waitingCharges = (double.tryParse(val) ?? 0.0).toString();
                                controller.recalculateCreateInvoiceTotal(booking);
                              },
                            ),
                            EditableCellWidget(
                              key: ValueKey('edc_$rowKeyId'),
                              initialValue: booking.extraDropCharges,
                              onChanged: (val) {
                                booking.extraDropCharges = (double.tryParse(val) ?? 0.0).toString();
                                controller.recalculateCreateInvoiceTotal(booking);
                              },
                            ),
                            EditableCellWidget(
                              key: ValueKey('mg_$rowKeyId'),
                              initialValue: booking.meetAndGreet,
                              onChanged: (val) {
                                booking.meetAndGreet = (double.tryParse(val) ?? 0.0).toString();
                                controller.recalculateCreateInvoiceTotal(booking);
                              },
                            ),
                            EditableCellWidget(
                              key: ValueKey('cc_$rowKeyId'),
                              initialValue: booking.congestionCharges,
                              onChanged: (val) {
                                booking.congestionCharges = (double.tryParse(val) ?? 0.0).toString();
                                controller.recalculateCreateInvoiceTotal(booking);
                              },
                            ),

                            Center(
                              child: Text(
                                "£${booking.totalCharges ?? '0.0'}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),

                            Center(
                              child: CustomButton(
                                verticalPadding: 0.0,
                                width: 50,
                                height: 26,
                                borderRadius: 4,
                                btnText: "SAVE",
                                style: mozillaTextSemiBoldText(fontSize: 9, color: DynamicColors.whiteClr),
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
                          ],
                        ),
                      ),
                    ),
                  ],
                );
        });
      }),
    );
  }
}
