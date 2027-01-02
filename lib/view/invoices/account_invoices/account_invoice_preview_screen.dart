import 'package:dashboard_new1/component/textStyle.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import '../../../component/color.dart';
import '../controller/account_invoice_controller.dart';
import '../model/update_account_invoice_model.dart'
    show AccountInvoiceAccountInvoice;

class AccountInvoiceViewScreen extends StatefulWidget {
  /// The invoice to show. Passed in when the screen is opened in its own
  /// window (see utils/new_window.dart), where no InvoiceController exists;
  /// otherwise read from the controller as before.
  final AccountInvoiceAccountInvoice? invoice;

  const AccountInvoiceViewScreen({super.key, this.invoice});
  @override
  State<AccountInvoiceViewScreen> createState() => _AccountInvoiceViewScreenState();
}

class _AccountInvoiceViewScreenState extends State<AccountInvoiceViewScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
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
  Widget build(BuildContext context) {
    final mainData = widget.invoice ??
        (Get.isRegistered<InvoiceController>()
            ? Get.find<InvoiceController>()
                .updateInvoiceByIdModel?.accountInvoice?.accountInvoice
            : null);

    if (mainData == null) {
      return const Center(child: Text("NO INVOICE DATA FOUND"));
    }

    final accountData = mainData.account;
    final subsidiaryData = accountData?.subsidiary;
    final List lineItems = mainData.accountInvoiceLineitems ?? [];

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
      totalFare += (b.fares ?? 0).toDouble();
      totalPC += (b.parkingCharges ?? 0).toDouble();
      totalWC += (b.waitingCharges ?? 0).toDouble();
      totalEDC += (b.extraDropCharges ?? 0).toDouble();
      totalMG += (b.meetAndGreet ?? 0).toDouble();
      totalCC += (b.congestionCharges ?? 0).toDouble();
      grandTotal += (b.totalCharges ?? 0).toDouble();
    }

    // Admin Fees Calculation
    double adminFees = double.tryParse(accountData?.adminFees?.toString() ?? "0") ?? 0.0;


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
                  // mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset('assets/cabflow_logo.png', height: 45),
                    const SizedBox(height: 8),
                    Center(
                        child: Text(accountInvoiceTitle(mainData.invoiceType),
                            style: outFitRegular(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ))
                    ),
                    const SizedBox(height: 30),

                    // Header Info Section
                    // Padding(
                    //   padding: const EdgeInsets.symmetric(horizontal: 25),
                    //   child:
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoColumn([
                            {"EMAIL": (subsidiaryData?.email ?? "").toUpperCase()},
                            {"MOBILE": accountData?.mobile ?? ""},
                            {"TELEPHONE": subsidiaryData?.telephoneNumber ?? ""},
                            { "PERIOD": "(${mainData.fromDate.toString().split(' ').first} TO ${mainData.toDate.toString().split(' ').first})"},
                          ]),
                          _infoColumn([
                            {"ACCOUNT": (accountData?.name ?? "").toUpperCase()},
                            {"ORDER #": (mainData.orderNumber ?? "-").toUpperCase()},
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
                          return TableRow(
                            children: [
                              _cell(b?.referenceNumber ?? ""),
                              _cell("${b?.pickupDate ?? ""}  ${b?.pickupTime ?? ""}"),
                              _cell(b?.vehicleType?.name ?? ""),
                              _cell(b?.name ?? ""),
                              _cell(b?.pickup ?? ""),
                              _cell(b?.dropoff ?? ""),
                              _cell("£${(b?.fares ?? 0).toStringAsFixed(2)}"),
                              _cell("£${(b?.parkingCharges ?? 0).toStringAsFixed(2)}"),
                              _cell("£${(b?.waitingCharges ?? 0).toStringAsFixed(2)}"),
                              _cell("£${(b?.extraDropCharges ?? 0).toStringAsFixed(2)}"),
                              _cell("£${(b?.meetAndGreet ?? 0).toStringAsFixed(2)}"),
                              _cell("£${(b?.congestionCharges ?? 0).toStringAsFixed(2)}"),
                              _cell("£${(b?.totalCharges ?? 0).toStringAsFixed(2)}", isBold: true),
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

                        // 2. ADMIN FEES ROW
                        TableRow(
                          children: [
                            _cell(""), _cell(""), _cell(""), _cell(""), _cell(""),
                            _cell("ADMIN FEES",
                                isBold: true, align: TextAlign.right),
                            _cell(""), _cell(""), _cell(""), _cell(""), _cell(""),
                            _cell(""),
                            _cell("£${adminFees.toStringAsFixed(2)}", isBold: true),
                          ],
                        ),

                        // 3. GRAND TOTAL ROW
                        TableRow(
                          children: [
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell("GRAND TOTAL", isBold: true, align: TextAlign.right),
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell(""),
                            _cell("£${mainData.amount}", isBold: true),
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
      children: data.map((item) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                  text: "${item.keys.first}: ",
                  style: outFitRegular(fontWeight: FontWeight.bold, fontSize: 16)
              ),
              TextSpan(
                  text: item.values.first,
                  style: outFitRegular(fontWeight: FontWeight.normal, fontSize: 16)
              ),
            ],
          ),
        ),
      )).toList(),
    );
  }

  Widget _cell(String text,
      {bool isHeader = false,
      bool isBold = false,
      TextAlign align = TextAlign.center}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Text(text.toUpperCase(),
          textAlign: align,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: outFitRegular(
            fontSize: isHeader ? 15 : 14,
            fontWeight:
                (isHeader || isBold) ? FontWeight.bold : FontWeight.normal, color: isHeader ? Colors.white : Colors.black
          )),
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
