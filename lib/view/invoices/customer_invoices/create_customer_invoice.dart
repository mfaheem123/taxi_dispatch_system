import 'package:dashboard_new1/component/responsive_datatable_widget.dart';
import 'package:dashboard_new1/view/page_scroller.dart';
import 'package:flutter/services.dart';
import 'package:dashboard_new1/component/customButton.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../component/color.dart';
import '../../../component/editable_cell_widget.dart';
import '../../../component/networks/api.dart';
import '../../../component/textStyle.dart';
import '../../../component/text_field.dart';
import '../../../component/text_widget.dart';
import '../../customer/model/search_customer_by_mobile.dart';
import '../../dashboard_view/Controller/dashboard_controller.dart';
import '../../dashboard_view/widgets/time_picker_widget.dart';
import '../../dashboard_view/widgets/user_info_widget.dart';
import '../../setting/model/get_document_number_model.dart';
import '../controller/customer_invoice_controller.dart';

class CreateCustomerInvoice extends StatefulWidget {
  const CreateCustomerInvoice({super.key});

  @override
  State<CreateCustomerInvoice> createState() => _CreateCustomerInvoiceState();
}

class _CreateCustomerInvoiceState extends State<CreateCustomerInvoice> {
  int selectedRowIndex = 0;
  final int totalRows = 5;

  bool _suppressAutocompleteOnFocus = false;
  final FocusNode _mobileFocusNode = FocusNode();

  final TextEditingController _mobileTextController = TextEditingController();
  final ScrollController _autocompleteScrollController = ScrollController();

  CustomerInvoiceController controller = Get.isRegistered<CustomerInvoiceController>()
      ? Get.find<CustomerInvoiceController>()
      : Get.put(CustomerInvoiceController());

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    shortCutKeyValue.value = "CreateCustomerInvoice";
    // controller.setDefaultDates();
  }

  @override
  void dispose() {
    _autocompleteScrollController.dispose();
    _mobileFocusNode.dispose();
    _mobileTextController.dispose();
    super.dispose();
  }

  List permissions = [];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    double width = WidgetsBinding
        .instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

    return PageScrollWrapper( 
      child: GetBuilder<CustomerInvoiceController>(initState: (v) {
        controller.clearCustomerInvoice();
        controller.getPaymentTypes();
        controller.getInvoiceNumber();
        permissions = Api().sp.read('all_permissions') ?? [];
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
                (doc) => doc.documentTable == 'customer_invoice',
            orElse: () => DocumentNumber(),
          );
          final String invoiceNo =
          "${preInvoice?.prefix ?? ''}${preInvoice?.endNumber ?? ''}".trim().toUpperCase();
          final bool hasInvoiceNo =
              preInvoice?.endNumber != null && preInvoice!.endNumber.toString().trim().isNotEmpty;
          final bool isInvoiceBlocked = !controller.isDocumentNumber && !hasInvoiceNo;


          return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Container(
                      width: Get.width,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      color: DynamicColors.gryClr.withOpacity(0.5),
                      child: Text(AppText.customerInvoice, style: titleDesign()),
                    ),
                  ),
                  if (isInvoiceBlocked)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          border: Border.all(color: Colors.red.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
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
                              style: mozillaTextRegularText(fontSize: 10, color: DynamicColors.whiteClr),
                              onTap: () => controller.getInvoiceNumber(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  IgnorePointer(
                    ignoring: controller.isDocumentNumber || isInvoiceBlocked,
                    child: Opacity(
                      opacity: isInvoiceBlocked ? 0.5 : 1.0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                            child: Wrap(
                              runSpacing: 10,
                              spacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.invoiceDate,
                                  column: true,
                                  width: fieldWidth / 1.8,
                                  child: SizedBox(
                                      height: 30,
                                      child: KeyboardDatePicker(
                                        key: ValueKey("invoice_date_${controller.datePickerKey}"),
                                        initialDate: DateTime.now(),
                                        onChanged: (date) {
                                          setState(() {
                                            controller.customerInvoiceDateController =
                                            "${date.year}-${date.month}-${date.day}";
                                            print(date);
                                          });
                                        },
                                        onSubmitted: (date) {
                                          setState(() {
                                            controller.customerInvoiceDateController =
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
                                      height: 30,
                                      child: KeyboardDatePicker(
                                        key: ValueKey("invoice_due_date_${controller.datePickerKey}"),
                                        initialDate: DateTime.now().add(Duration(days: 7)),
                                        onChanged: (date) {
                                          setState(() {
                                            controller.customerInvoiceDueDateController =
                                            "${date.year}-${date.month}-${date.day}";
                                            print(date);
                                          });
                                        },
                                        onSubmitted: (date) {
                                          setState(() {
                                            controller.customerInvoiceDueDateController =
                                            "${date.year}-${date.month}-${date.day}";
                                          });
                                          print("User pressed enter: $date");
                                        },
                                      )),
                                ),
                                SizedBox(width: 20),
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
                                            ]
                                        )
                                    )
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 15),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: CustomTextField(
                                    borderRadius: 4,
                                    controller: controller.customerNameController,
                                    width: double.infinity,
                                    hintText: AppText.name,
                                    columnText: true,
                                    height: 30,
                                    inputFormatters: [UpperCaseTextFormatter()],
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: CustomTextField(
                                    borderRadius: 4,
                                    controller: controller.customerEmailController,
                                    width: double.infinity,
                                    hintText: AppText.email,
                                    columnText: true,
                                    height: 30,
                                    inputFormatters: [UpperCaseTextFormatter()],
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: LayoutBuilder(builder: (context, constraints) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(AppText.mobile,
                                            style: mozillaTextSemiBoldText(
                                                fontSize: 12, fontWeight: FontWeight.w800, color: Colors.black)),
                                        const SizedBox(height: 4),
                                        SizedBox(
                                          height: 30,
                                          child: RawAutocomplete<SearchCustomer>(
                                            focusNode: _mobileFocusNode,
                                            textEditingController: _mobileTextController,
                                            optionsBuilder: (TextEditingValue textEditingValue) async {
                                              if (_suppressAutocompleteOnFocus) {
                                                return const Iterable<SearchCustomer>.empty();
                                              }
                                              if (textEditingValue.text.length < 2) {
                                                return const Iterable<SearchCustomer>.empty();
                                              }
                                              await controller.getCustomer(textEditingValue.text);
                                              return controller.searchCustomerByMobileModel?.customer ??
                                                  const Iterable<SearchCustomer>.empty();
                                            },
                                            displayStringForOption: (SearchCustomer option) => option.mobile ?? '',

                                            //  INPUT FIELD VIEW
                                            fieldViewBuilder: (context,
                                                textEditingController,
                                                focusNode,
                                                onFieldSubmitted) {
                                              if (controller.customerMobileController.text.isEmpty) {
                                                _mobileTextController.clear();
                                              } else if (_mobileTextController.text.isEmpty &&
                                                  controller.customerMobileController.text.isNotEmpty) {
                                                _mobileTextController.text = controller.customerMobileController.text;
                                              }

                                              return TextField(
                                                controller: _mobileTextController,
                                                focusNode: _mobileFocusNode,
                                                onSubmitted: (value) => onFieldSubmitted(),
                                                keyboardType: TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter.digitsOnly,
                                                ],
                                                decoration: InputDecoration(
                                                  // isDense: true,
                                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                                  hintText: AppText.mobile,
                                                  hintStyle: mozillaTextSemiBoldText(
                                                      fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black),
                                                  border: OutlineInputBorder(
                                                      borderRadius: BorderRadius.circular(4)),
                                                  enabledBorder: OutlineInputBorder(
                                                    borderRadius: BorderRadius.circular(4),
                                                    borderSide: BorderSide(color: DynamicColors.primaryClr),
                                                  ),
                                                  focusedBorder: OutlineInputBorder(
                                                    borderRadius: BorderRadius.circular(4),
                                                    borderSide: BorderSide(color: DynamicColors.primaryClr),
                                                  ),
                                                  suffixIcon: controller.isSearchingCustomer
                                                      ? const Padding(
                                                    padding: EdgeInsets.all(6.0),
                                                    child: SizedBox(
                                                        width: 12, height: 12,
                                                        child: CircularProgressIndicator(strokeWidth: 1.5)),
                                                  )
                                                      : null,
                                                ),
                                                style: mozillaTextSemiBoldText(
                                                    fontSize: 10, fontWeight: FontWeight.w800),
                                                onChanged: (val) {
                                                  _suppressAutocompleteOnFocus = false;
                                                  controller.customerMobileController.text = val;
                                                },
                                              );
                                            },

                                            optionsViewBuilder: (context, onSelected, options) {
                                              if (_suppressAutocompleteOnFocus) {
                                                return const SizedBox.shrink();
                                              }
                                              return Align(
                                                alignment: Alignment.topLeft,
                                                child: Material(
                                                  elevation: 4.0,
                                                  borderRadius: BorderRadius.circular(8),
                                                  color: Colors.white,
                                                  child: Container(
                                                    width: constraints.maxWidth,
                                                    height: 250,
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius: BorderRadius.circular(8),
                                                      border: Border.all(color: Colors.grey.shade200),
                                                    ),
                                                    child: Builder(
                                                      builder: (context) {
                                                        final int highlightedIndex = AutocompleteHighlightedOption.of(context);
                                                        WidgetsBinding.instance.addPostFrameCallback((_) {
                                                          if (_autocompleteScrollController.hasClients && highlightedIndex >= 0) {
                                                            final double itemHeight = 35.0;
                                                            final double targetOffset = highlightedIndex * itemHeight;

                                                            final double currentScroll = _autocompleteScrollController.position.pixels;
                                                            final double viewportHeight = 250.0;
                                                            if (targetOffset + itemHeight > currentScroll + viewportHeight) {
                                                              _autocompleteScrollController.animateTo(
                                                                (targetOffset + itemHeight - viewportHeight).clamp(0.0, _autocompleteScrollController.position.maxScrollExtent),
                                                                duration: const Duration(milliseconds: 80),
                                                                curve: Curves.easeOut,
                                                              );
                                                            }
                                                            else if (targetOffset < currentScroll) {
                                                              _autocompleteScrollController.animateTo(
                                                                targetOffset.clamp(0.0, _autocompleteScrollController.position.maxScrollExtent),
                                                                duration: const Duration(milliseconds: 80),
                                                                curve: Curves.easeOut,
                                                              );
                                                            }
                                                          }
                                                        });

                                                        return ListView.builder(
                                                          controller: _autocompleteScrollController,
                                                          padding: EdgeInsets.zero,
                                                          shrinkWrap: true,
                                                          itemCount: options.length,
                                                          itemBuilder: (BuildContext context, int index) {
                                                            final SearchCustomer option = options.elementAt(index);
                                                            final bool highlight = highlightedIndex == index;

                                                            return InkWell(
                                                              onTap: () => onSelected(option),
                                                              child: Container(
                                                                color: highlight ? const Color(0xFFE1F2FE) : null,
                                                                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
                                                                child: Row(
                                                                  mainAxisSize: MainAxisSize.min,
                                                                  children: [
                                                                    Text(
                                                                      (option.name ?? '').toUpperCase(),
                                                                      style: const TextStyle(
                                                                          fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black),
                                                                    ),
                                                                    const SizedBox(width: 10),
                                                                    Text(
                                                                      "${option.mobile ?? ''}",
                                                                      style: const TextStyle(color: Colors.black, fontSize: 13),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            );
                                                          },
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },

                                            // ACTION ON SELECTION
                                            onSelected: (SearchCustomer selection) {
                                              _suppressAutocompleteOnFocus = true;
                                              controller.selectedCustomerId = selection.id;
                                              controller.customerMobileController.text =
                                                  selection.mobile ?? '';
                                              controller.customerNameController.text =
                                                  (selection.name ?? '').toUpperCase();
                                              controller.customerEmailController.text =
                                                  (selection.email ?? '').toUpperCase();
                                              controller.customerTelephoneController.text =
                                                  selection.telephone ?? '';
                                              controller.update();

                                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                                if (mounted) {
                                                  _mobileFocusNode.requestFocus();
                                                }
                                              });
                                            },
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: CustomTextField(
                                    borderRadius: 4,
                                    controller: controller.customerTelephoneController,
                                    width: double.infinity,
                                    hintText: AppText.tel,
                                    columnText: true,
                                    height: 30,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                            child: Wrap(
                              runSpacing: 10,
                              spacing: maxWidth < 1366 ? 6 : 10,
                              children: [
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.from,
                                  width: maxWidth < 1366 ? fieldWidth / 2.2 : fieldWidth / 1.8,
                                  child: SizedBox(
                                    height: 30,
                                    child: KeyboardDatePicker(
                                      key: ValueKey("from_date_${controller.datePickerKey}"),
                                      initialDate: controller.filterFromDate.isNotEmpty
                                          ? DateTime.parse(controller.filterFromDate)
                                          : DateTime.now().subtract(Duration(days: 7)),
                                      allowFutureDates: false,
                                      onChanged: (date) {
                                        controller.filterFromDate = date.toIso8601String().split("T").first;
                                        controller.update();
                                      },
                                      onSubmitted: (date) {
                                        controller.filterFromDate = date.toIso8601String().split("T").first;
                                        controller.update();
                                      },
                                    ),
                                  ),
                                ),
                                labeledField(
                                  context: context,
                                  isMobile: isMobile,
                                  label: AppText.to,
                                  width: maxWidth < 1366 ? fieldWidth / 2.2 : fieldWidth / 1.8,
                                  child: SizedBox(
                                    height: 30,
                                    child: KeyboardDatePicker(
                                      key: ValueKey("to_date_${controller.datePickerKey}"),
                                      initialDate: controller.filterToDate.isNotEmpty
                                          ? DateTime.parse(controller.filterToDate)
                                          : DateTime.now(),
                                      onChanged: (date) {
                                        controller.filterToDate = date.toIso8601String().split("T").first;
                                        controller.update();
                                      },
                                      onSubmitted: (date) {
                                        controller.filterToDate = date.toIso8601String().split("T").first;
                                        controller.update();
                                      },
                                    ),
                                  ),
                                ),
                                SizedBox(width: maxWidth < 1366 ? 4 : 10),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: maxWidth < 1366 ? 4.0 : 10.0),
                                  child: Transform.translate(
                                      offset: const Offset(0, 6),
                                      child: Text(AppText.pt,
                                          style: mozillaTextSemiBoldText(
                                              context: context,
                                              fontSize: 15, fontWeight: FontWeight.bold, color: DynamicColors.primaryClr)
                                      )
                                  ),
                                ),
                                if (controller.isLoadingPayments)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 20),
                                    child: SizedBox(
                                        width: 20, height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2)),
                                  )
                                else
                                  ...?controller.paymentTypeModel?.paymentTypes
                                      ?.map((payment) {
                                    return InkWell(
                                      canRequestFocus: false,
                                      onTap: () {
                                        if (controller.selectedPaymentTypeIds.contains(payment.id)) {
                                          controller.selectedPaymentTypeIds.remove(payment.id);
                                        } else {
                                          controller.selectedPaymentTypeIds.add(payment.id!);
                                        }
                                        controller.update();
                                      },
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: maxWidth < 1366 ? 6 : 16),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Checkbox(
                                              visualDensity: VisualDensity.compact,
                                              value: controller.selectedPaymentTypeIds.contains(payment.id),
                                              onChanged: (v) {
                                                if (v == true) {
                                                  controller.selectedPaymentTypeIds.add(payment.id!);
                                                } else {
                                                  controller.selectedPaymentTypeIds.remove(payment.id);
                                                }
                                                controller.update();
                                              },
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.only(left: 5.0),
                                              child: Text(
                                                payment.name?.toUpperCase() ?? "",
                                                style: mozillaTextSemiBoldText(
                                                  context: context,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: DynamicColors.primaryClr,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                SizedBox(width: maxWidth < 1366 ? 10 : 40),
                                CustomButton(
                                  verticalPadding: 0.0,
                                  width: 70,
                                  height: 30,
                                  borderRadius: 4,
                                  btnText: AppText.filter,
                                  style: mozillaTextRegularText(
                                      fontSize: 10, color: DynamicColors.whiteClr),
                                  onTap: () {
                                    controller.getInvoiceNumber();
                                    controller.getCustomerInvoiceByFilter();
                                  },
                                ),
                                CustomButton(
                                  verticalPadding: 0.0,
                                  width: 70,
                                  height: 30,
                                  borderRadius: 4,
                                  btnText: AppText.save,
                                  style: mozillaTextRegularText(
                                      fontSize: 10, color: DynamicColors.whiteClr),
                                  onTap: () {
                                    controller.saveCustomerInvoice(documentTableType: 'customer_invoice');
                                  },
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 8),

                  controller.isFilteredLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ResponsiveDataTableWidget(
                      totalWidth: totalAvailableWidth,
                      columnConfigs: [
                        TableColumnConfig(
                            title: "CHECKBOX",
                            sizeType: ColumnSizeType.fixed, fixedWidth: 40,
                            customHeader: Checkbox(
                              value: controller.selectedIds.isNotEmpty &&
                                  controller.selectedIds.length ==
                                      controller.customerInvoiceFilterModel?.bookings?.length,
                              onChanged: (bool? val) {
                                if (val == true) {
                                  controller.selectedIds = controller
                                      .customerInvoiceFilterModel!.bookings!
                                      .map((booking) => booking.id.toString())
                                      .toSet();
                                } else {
                                  controller.selectedIds.clear();
                                }
                                controller.update();
                              },
                            )),
                        TableColumnConfig(title: "REF#", sizeType: ColumnSizeType.medium,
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
                        TableColumnConfig(title: "ACTIONS", sizeType: ColumnSizeType.fixed,
                            fixedWidth: 70, removeSearching: true),
                      ],
                      items: [
                        ...(controller.customerInvoiceFilterModel?.bookings ?? []),
                        if (controller.customerInvoiceFilterModel?.bookings != null)
                          "TOTAL_ROW"
                      ],
                      rowBuilder: (item, widths) {
                        if (item == "TOTAL_ROW") {
                          return [
                            "", "", "", "", "", "", "",
                            Center(
                              child: Text("TOTAL", style: mozillaTextSemiBoldText(fontWeight: FontWeight.w900, fontSize: 12)),
                            ),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('fare').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('pc').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('wc').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('edc').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('mg').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('cc').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            Center(child: Text("£ ${controller.getInvoiceTableColumnTotal('total').toStringAsFixed(2)}",
                                style: mozillaTextSemiBoldText(fontWeight: FontWeight.bold, fontSize: 12))),
                            "",
                          ];
                        }

                        final booking = item;
                        final rowKeyId = booking.id ?? booking.hashCode;
                        final isRowSelected = controller.selectedIds.contains(booking.id.toString());

                        return [
                          Center(
                            child: Checkbox(
                              value: isRowSelected,
                              onChanged: (bool? val) {
                                if (val == true) {
                                  controller.selectedIds.add(booking.id.toString());
                                } else {
                                  controller.selectedIds.remove(booking.id.toString());
                                }
                                controller.update();
                              },
                            ),
                          ),
                          (booking.referenceNumber ?? "").toUpperCase(),
                          "${(booking.pickupDate ?? "").toString().split(' ')[0]} ${(booking.pickupTime ?? "").toString().split('.')[0].substring(0, 5)}",
                          (booking.pickup ?? "").toUpperCase(),
                          (booking.dropoff ?? "").toUpperCase(),
                          (booking.vehicleType?.name ?? "").toUpperCase(),
                          (booking.journeyType?.journeyType ?? "").toUpperCase(),
                          (booking.paymentType?.name ?? "").toUpperCase(),
                          EditableCellWidget(
                            key: ValueKey('fare_$rowKeyId'),
                            initialValue: booking.fares,
                            onChanged: (val) {
                              booking.fares = val;
                              controller.recalculateTotalRow(booking);
                            },
                          ),
                          EditableCellWidget(
                            key: ValueKey('pc_$rowKeyId'),
                            initialValue: booking.parkingCharges,
                            onChanged: (val) {
                              booking.parkingCharges = val;
                              controller.recalculateTotalRow(booking);
                            },
                          ),
                          EditableCellWidget(
                            key: ValueKey('wc_$rowKeyId'),
                            initialValue: booking.waitingCharges,
                            onChanged: (val) {
                              booking.waitingCharges = val;
                              controller.recalculateTotalRow(booking);
                            },
                          ),
                          EditableCellWidget(
                            key: ValueKey('edc_$rowKeyId'),
                            initialValue: booking.extraDropCharges,
                            onChanged: (val) {
                              booking.extraDropCharges = val;
                              controller.recalculateTotalRow(booking);
                            },
                          ),
                          EditableCellWidget(
                            key: ValueKey('mg_$rowKeyId'),
                            initialValue: booking.meetAndGreet,
                            onChanged: (val) {
                              booking.meetAndGreet = val;
                              controller.recalculateTotalRow(booking);
                            },
                          ),
                          EditableCellWidget(
                            key: ValueKey('cc_$rowKeyId'),
                            initialValue: booking.congestionCharges,
                            onChanged: (val) {
                              booking.congestionCharges = val;
                              controller.recalculateTotalRow(booking);
                            },
                          ),
                          Center(child: Text(controller.calculateTotalCharges(booking))),
                          // Center(child: Text("£ ${booking.totalCharges ?? "0"}")),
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
                      ),
                    ),
                  ),
                ],
              ));
        });
      }),
    );
  }
}