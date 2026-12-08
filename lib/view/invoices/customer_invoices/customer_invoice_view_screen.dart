import 'package:collection/collection.dart';
import 'package:dashboard_new1/component/textStyle.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import '../../../component/color.dart';
import '../../../component/networks/api.dart';
import '../../administration/model/list_subsDiary.dart';
import '../controller/customer_invoice_controller.dart';
import '../model/update_customer_invoice_model.dart' show UpdateCustomerInvoice;

class InvoiceViewWindowWrapper extends StatefulWidget {
  @override
  _InvoiceViewWindowWrapperState createState() =>
      _InvoiceViewWindowWrapperState();
}

class _InvoiceViewWindowWrapperState
    extends State<InvoiceViewWindowWrapper> {
  bool isFullScreen = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: isFullScreen
              ? MediaQuery.of(context).size.width
              : MediaQuery.of(context).size.width * 0.9,
          height: isFullScreen
              ? MediaQuery.of(context).size.height
              : MediaQuery.of(context).size.height * 0.9,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
            isFullScreen ? BorderRadius.zero : BorderRadius.circular(10),
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 15)],
          ),
          child: Column(
            children: [
              // Header Bar
              Container(
                height: 45,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                              isFullScreen
                                  ? Icons.fullscreen_exit
                                  : Icons.crop_square,
                              color: Colors.black,
                              size: 20),
                          onPressed: () =>
                              setState(() => isFullScreen = !isFullScreen),
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.close,
                              color: Colors.black, size: 20),
                          onPressed: () => Get.back(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Main Content
              Expanded(child: CustomerInvoiceViewScreen()),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomerInvoiceViewScreen extends StatefulWidget {
  /// The invoice to show. Passed in when the screen is opened in its own
  /// window (see utils/new_window.dart), where no CustomerInvoiceController
  /// exists; otherwise read from the controller as before.
  final UpdateCustomerInvoice? invoice;
  final Subsidiaries? subsidiary;

  const CustomerInvoiceViewScreen({super.key, this.invoice, this.subsidiary});

  @override
  State<CustomerInvoiceViewScreen> createState() =>
      _CustomerInvoiceViewScreenState();
}

class _CustomerInvoiceViewScreenState extends State<CustomerInvoiceViewScreen> {
  Subsidiaries? _subsidiary;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
    _subsidiary = widget.subsidiary;
    _fetchSubsidiary();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleArrowKeys(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!_scrollController.hasClients) {
      return KeyEventResult.ignored;
    }

    final currentOffset = _scrollController.offset;
    final maxScroll = _scrollController.position.maxScrollExtent;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _scrollController.jumpTo(
        (currentOffset + _scrollStep).clamp(0.0, maxScroll),
      );
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _scrollController.jumpTo(
        (currentOffset - _scrollStep).clamp(0.0, maxScroll),
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void didUpdateWidget(covariant CustomerInvoiceViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subsidiary != null && widget.subsidiary != _subsidiary) {
      setState(() {
        _subsidiary = widget.subsidiary;
      });
    }
  }

  Future<void> _fetchSubsidiary() async {
    if (_subsidiary != null) return;

    if (Get.isRegistered<CustomerInvoiceController>()) {
      final ctrl = Get.find<CustomerInvoiceController>();
      if (ctrl.selectedSubsidiary != null) {
        if (mounted) {
          setState(() {
            _subsidiary = ctrl.selectedSubsidiary;
          });
        }
        return;
      }
    }

    try {
      final response = await Api().get('subsidiaries/get', sendCompanyId: true);
      if (response.statusCode == 200) {
        final model = SubsDiaryModel.fromJson(response.data);
        if (model.subsidiaries != null && model.subsidiaries!.isNotEmpty) {
          final matched = model.subsidiaries!.first;

          if (mounted) {
            setState(() {
              _subsidiary = matched;
            });
          }

          if (Get.isRegistered<CustomerInvoiceController>()) {
            final ctrl = Get.find<CustomerInvoiceController>();
            ctrl.selectedSubsidiary = matched;
            ctrl.subsDiaryModel = model;
          }
        }
      }
    } catch (e) {
      print("Error fetching subsidiary in CustomerInvoiceViewScreen: $e");
    }
  }

  /// calculate total charges
  String _calculateTotalCharges(dynamic booking) {
    if (booking == null) return "0.00";

    double parse(dynamic value) =>
        double.tryParse(value?.toString() ?? "0") ?? 0.0;

    final total = parse(booking.fares) +
        parse(booking.parkingCharges) +
        parse(booking.waitingCharges) +
        parse(booking.extraDropCharges) +
        parse(booking.meetAndGreet) +
        parse(booking.congestionCharges);
    return total.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final mainData = widget.invoice ??
        (Get.isRegistered<CustomerInvoiceController>()
            ? Get.find<CustomerInvoiceController>()
                .customerInvoiceByIdModel
                ?.customerInvoice
            : null);

    if (mainData == null) {
      return const Center(child: Text("NO INVOICE DATA FOUND"));
    }

    final subsidiaryData = _subsidiary ??
        (Get.isRegistered<CustomerInvoiceController>()
            ? Get.find<CustomerInvoiceController>().selectedSubsidiary
            : null);
    final List lineItems = mainData.customerInvoiceLineitems ?? [];

    // Variables for calculations
    double totalFare = 0,
        totalPC = 0,
        totalWC = 0,
        totalEDC = 0,
        totalMG = 0,
        totalCC = 0,
        grandTotal = 0;

    for (var item in lineItems) {
      final b = item.booking;
      if (b == null) continue;

      totalFare += double.tryParse(b.fares ?? '0') ?? 0.0;
      totalPC += double.tryParse(b.parkingCharges ?? '0') ?? 0.0;
      totalWC += double.tryParse(b.waitingCharges ?? '0') ?? 0.0;
      totalEDC += double.tryParse(b.extraDropCharges ?? '0') ?? 0.0;
      totalMG += double.tryParse(b.meetAndGreet ?? '0') ?? 0.0;
      totalCC += double.tryParse(b.congestionCharges ?? '0') ?? 0.0;
      // grandTotal += double.tryParse(b.totalCharges ?? '0') ?? 0.0;
      final rowTotal = double.tryParse(_calculateTotalCharges(b)) ?? 0.0;
      grandTotal += rowTotal;
    }


    return Focus(
      autofocus: true,
      focusNode: _focusNode,
      onKeyEvent: _handleArrowKeys,
      child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => _focusNode.requestFocus(),
          child: Scaffold(
            backgroundColor: Colors.white,
            body: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/cabflow_logo.png', height: 45),
                  const SizedBox(height: 8),
                  Center(
                      child: Text("CUSTOMER INVOICE",
                          style: outFitRegular(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ))
                  ),

                  const SizedBox(height: 30),

                  // Header Info Section
                  // Padding(
                  //   padding: const EdgeInsets.symmetric(horizontal: 40),
                  //   child:
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoColumn([
                          {"EMAIL": (subsidiaryData?.email ?? "").toUpperCase()},
                          {"MOBILE": subsidiaryData?.emergencyContactNumber ?? ""},
                          {"TELEPHONE": subsidiaryData?.telephoneNumber ?? ""},
                          {
                            "PERIOD":
                            "(${mainData.fromDate.toString().split(' ').first} TO ${mainData.toDate.toString().split(' ').first})"
                          },
                        ]),
                        _infoColumn([
                          {"CUSTOMER": "(${mainData.customer?.name?.toString() ?? ""})"},
                          {"DATE": mainData.invoiceDate.toString().split(' ').first},
                          {"DUE DATE": mainData.invoiceDueDate.toString().split(' ').first},
                        ], isRight: true),
                      ],
                    ),
                  // ),

                  const SizedBox(height: 15),

                  // Main Table
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade400, width: 1),
                    columnWidths: const {
                      0: FlexColumnWidth(1.2),
                      1: FlexColumnWidth(1.5),
                      4: FlexColumnWidth(2),
                      5: FlexColumnWidth(2),
                    },
                    children: [
                      // 1. HEADER ROW
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _cell("REF #", isHeader: true),
                          _cell("DATETIME", isHeader: true),
                          _cell("VEH", isHeader: true),
                          _cell("CUSTOMER", isHeader: true),
                          _cell("PICKUP", isHeader: true),
                          _cell("DROPOFF", isHeader: true),
                          _cell("FARE", isHeader: true),
                          _cell("PC", isHeader: true),
                          _cell("WC", isHeader: true),
                          _cell("EDC", isHeader: true),
                          _cell("M&G", isHeader: true),
                          _cell("CC", isHeader: true),
                          _cell("TOTAL", isHeader: true),
                        ],
                      ),

                      ...lineItems.map((item) {
                        final b = item.booking;

                        final fareVal = double.tryParse(b?.fares ?? '0') ?? 0.0;
                        final pcVal = double.tryParse(b?.parkingCharges ?? '0') ?? 0.0;
                        final wcVal = double.tryParse(b?.waitingCharges ?? '0') ?? 0.0;
                        final edcVal = double.tryParse(b?.extraDropCharges ?? '0') ?? 0.0;
                        final mgVal = double.tryParse(b?.meetAndGreet ?? '0') ?? 0.0;
                        final ccVal = double.tryParse(b?.congestionCharges ?? '0') ?? 0.0;
                        // final totalVal = double.tryParse(b?.totalCharges ?? '0') ?? 0.0;
                        final totalText = _calculateTotalCharges(b);

                        return TableRow(
                          children: [
                            _cell(b?.referenceNumber ?? ""),
                            _cell("${b?.pickupDate ?? ""}  ${b?.pickupTime ?? ""}"),
                            _cell(b?.vehicleType?.name ?? ""),
                            _cell(b?.name ?? ""),
                            _cell(b?.pickup ?? ""),
                            _cell(b?.dropoff ?? ""),
                            _cell("£${fareVal.toStringAsFixed(2)}"),
                            _cell("£${pcVal.toStringAsFixed(2)}"),
                            _cell("£${wcVal.toStringAsFixed(2)}"),
                            _cell("£${edcVal.toStringAsFixed(2)}"),
                            _cell("£${mgVal.toStringAsFixed(2)}"),
                            _cell("£${ccVal.toStringAsFixed(2)}"),
                            _cell("£$totalText", isBold: true),
                          ],
                        );
                      }).toList(),

                      // 1. TOTAL ROW
                      TableRow(
                        children: [
                          _cell(""),
                          _cell(""),
                          _cell(""),
                          _cell(""),
                          _cell(""),
                          _cell("TOTAL", isBold: true, align: TextAlign.right),
                          _cell("£${totalFare.toStringAsFixed(2)}", isBold: true),
                          _cell("£${totalPC.toStringAsFixed(2)}", isBold: true),
                          _cell("£${totalWC.toStringAsFixed(2)}", isBold: true),
                          _cell("£${totalEDC.toStringAsFixed(2)}", isBold: true),
                          _cell("£${totalMG.toStringAsFixed(2)}", isBold: true),
                          _cell("£${totalCC.toStringAsFixed(2)}", isBold: true),
                          _cell("£${grandTotal.toStringAsFixed(2)}", isBold: true),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.only(right: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _footer("PC: PARKING CHARGES"),
                          _footer("WC: WAITING CHARGES"),
                          _footer("EDC: EXTRA DROP CHARGES"),
                          _footer("M&G: MEET AND GREET"),
                          _footer("CC: CONGESTION CHARGES"),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )),
    );
  }

  Widget _infoColumn(List<Map<String, String>> data, {bool isRight = false}) {
    return Column(
      crossAxisAlignment: isRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: data.map((item) {
        final String key = item.keys.first;
        final String value = item.values.first;
        final String label = value.isEmpty ? key : "$key: ";

        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                    text: label,
                    style: outFitRegular(fontWeight: FontWeight.bold, fontSize: 16)
                ),
                if (value.isNotEmpty)
                  TextSpan(
                      text: value,
                      style: outFitRegular(fontWeight: FontWeight.normal, fontSize: 16)
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _cell(String text, {bool isHeader = false, bool isBold = false, TextAlign align = TextAlign.center}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Container(
        alignment: align == TextAlign.center
            ? Alignment.center
            : (align == TextAlign.right ? Alignment.centerRight : Alignment.centerLeft),
        child: Text(
          text.toUpperCase(),
          textAlign: align,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: outFitRegular(
            fontSize: isHeader ? 15 : 14,
            fontWeight: (isHeader || isBold) ? FontWeight.bold : FontWeight.normal,
            color: isHeader ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
  Widget _footer(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: outFitRegular(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          // letterSpacing: 0.5,
        ),
      ),
    );
  }
}