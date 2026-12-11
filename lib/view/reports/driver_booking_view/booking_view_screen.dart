import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:intl/intl.dart';

import '../../../component/color.dart';
import '../../../component/networks/api.dart';
import '../../../component/textStyle.dart';
import '../../administration/model/list_subsDiary.dart';
import '../controller/report_controller.dart';
import 'model/booking_list_model.dart';

class AllBookingReportContent extends StatefulWidget {
  final BookingDatum? bookingDatum;
  final List<BookingDatum>? bookingData;
  final Subsidiaries? subsidiary;

  const AllBookingReportContent({super.key, this.bookingDatum, this.bookingData, this.subsidiary});

  @override
  State<AllBookingReportContent> createState() => _AllBookingReportContentState();
}

class _AllBookingReportContentState extends State<AllBookingReportContent> {
  Subsidiaries? _subsidiary;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
    _subsidiary = widget.subsidiary;
    _fetchSubsidiaryDetails();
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
  void didUpdateWidget(covariant AllBookingReportContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subsidiary != null && widget.subsidiary != _subsidiary) {
      setState(() {
        _subsidiary = widget.subsidiary;
      });
    }
  }

  Future<void> _fetchSubsidiaryDetails() async {
    if (_subsidiary != null) return;

    if (Get.isRegistered<ReportController>()) {
      final ctrl = Get.find<ReportController>();
      if (ctrl.apiSelectedSubsidiary != null) {
        if (mounted) {
          setState(() {
            _subsidiary = ctrl.apiSelectedSubsidiary;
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

          if (Get.isRegistered<ReportController>()) {
            final ctrl = Get.find<ReportController>();
            ctrl.apiSelectedSubsidiary = matched;
            ctrl.subsDiaryModel = model;
          }
        }
      }
    } catch (e) {
      print("Error fetching in Booking Details: $e");
    }

  }

  @override
  Widget build(BuildContext context) {
    final controller = (Get.isRegistered<ReportController>()
        ? Get.find<ReportController>()
        : null);
    final subsidiaryData = _subsidiary ??
        (Get.isRegistered<ReportController>()
        ? Get.find<ReportController>().apiSelectedSubsidiary
        : null);

    var dataList = widget.bookingData ?? controller?.bookingStatisticsModel?.data ?? [];
    var totalsData = controller?.bookingStatisticsModel?.totals;

    String topAddress = dataList.isNotEmpty ? (subsidiaryData?.address ?? "-") : "-";
    String topMobile = dataList.isNotEmpty ? (subsidiaryData?.emergencyContactNumber ?? "-") : "-";
    String topEmail = dataList.isNotEmpty ? (subsidiaryData?.email ?? "-").toUpperCase() : "-";
    String topTelephone = dataList.isNotEmpty ? (subsidiaryData?.telephoneNumber ?? "-") : "-";

    String totalBookingsCount = totalsData?.totalBookings?.toString() ?? "${dataList.length}";
    double calculatedFares = dataList.fold(0.0, (sum, item) {
      final cleaned = (item.fares ?? "0").replaceAll(RegExp(r'[^0-9.-]'), '');
      return sum + (double.tryParse(cleaned) ?? 0.0);
    });

    String totalFaresSum = totalsData?.totalEarnings != null
        ? totalsData!.totalEarnings!.toStringAsFixed(2)
        : calculatedFares.toStringAsFixed(2);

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
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/cabflow_logo.png', height: 45),
                  const SizedBox(height: 8),
                  Center(
                      child: Text("BOOKINGS REPORT",
                          style: outFitRegular(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ))
                  ),
                  const SizedBox(height: 30),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoText("", topAddress),
                          const SizedBox(height: 10),
                          _infoText("MOBILE: ", topMobile),
                          const SizedBox(height: 10),
                          _infoText("TOTAL BOOKINGS: ", totalBookingsCount),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _infoText("EMAIL: ", topEmail),
                          const SizedBox(height: 10),
                          _infoText("TELEPHONE: ", topTelephone),
                          const SizedBox(height: 10),
                          _infoText("TOTAL FARES: ", "£ $totalFaresSum"),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Table(
                    border: TableBorder.all(color: Colors.black.withOpacity(0.2)),
                    columnWidths: const {
                      0: FlexColumnWidth(1.2), // REF #
                      1: FlexColumnWidth(1.2), // INVOICE #
                      2: FlexColumnWidth(1.5), // DATETIME
                      3: FlexColumnWidth(1), // CUSTOMER
                      4: FlexColumnWidth(2.5), // PICKUP
                      5: FlexColumnWidth(2.5), // DROPOFF
                      6: FlexColumnWidth(1),   // FARE
                      7: FlexColumnWidth(1),   // ACC FARE
                      8: FlexColumnWidth(1),   // ACC
                      9: FlexColumnWidth(1.2), // ORDER #
                      10: FlexColumnWidth(0.8),// P/T
                      11: FlexColumnWidth(0.8),// J/T
                      12: FlexColumnWidth(1),  // DRV
                      13: FlexColumnWidth(1),  // VEH
                      14: FlexColumnWidth(1),  // SUBS
                      15: FlexColumnWidth(1.2),// STATUS
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _tableCell("REF #", isHeader: true),
                          _tableCell("INV #", isHeader: true),
                          _tableCell("D/T", isHeader: true),
                          _tableCell("CUST", isHeader: true),
                          _tableCell("PICKUP", isHeader: true),
                          _tableCell("DROPOFF", isHeader: true),
                          _tableCell("FARE", isHeader: true),
                          _tableCell("ACC FARE", isHeader: true),
                          _tableCell("ACC", isHeader: true),
                          _tableCell("ORDER #", isHeader: true),
                          _tableCell("P/T", isHeader: true),
                          _tableCell("J/T", isHeader: true),
                          _tableCell("DRV", isHeader: true),
                          _tableCell("VEH", isHeader: true),
                          _tableCell("SUBS", isHeader: true),
                          _tableCell("STATUS", isHeader: true),
                        ],
                      ),
                      // Data Rows
                      ...dataList.map((item) {
                        // Date Time format handle
                        String formattedDateTime = "-";
                        if (item.pickupDate != null) {
                          String date = DateFormat('dd-MM-yyyy').format(item.pickupDate!);
                          String time = item.pickupTime ?? "";
                          formattedDateTime = "$date $time".trim();
                        }

                        // Fare String empty checks
                        String currentFare = (item.fares == null || item.fares!.trim().isEmpty)
                            ? "£0.00"
                            : "£${item.fares}";

                        return TableRow(
                          children: [
                            _tableCell((item.referenceNumber ?? "-").toUpperCase()),
                            _tableCell((item.invoiceNumber?.toString() ?? "-").toUpperCase()),
                            _tableCell(formattedDateTime),
                            _tableCell((item.name ?? "-").toUpperCase()),
                            _tableCell((item.pickup ?? "-").toUpperCase()),
                            _tableCell((item.dropoff ?? "-").toUpperCase()),
                            _tableCell(currentFare),
                            _tableCell("£ ${item.companyPrice ?? '0.00'}"),
                            _tableCell((item.account?.name ?? "-").toUpperCase()),
                            _tableCell(item.orderNumber?.toString() ?? "-"),
                            _tableCell((item.paymentType?.name ?? "-").toUpperCase()),
                            _tableCell((item.journeyType?.journeyType ?? "-").toUpperCase()),
                            _tableCell((item.driver?.name ?? "-").toUpperCase()),
                            _tableCell((item.vehicleType?.name ?? "-").toUpperCase()),
                            _tableCell((item.subsidiary?.name ?? "-").toUpperCase()),
                            _tableCell((item.bookingStatus?.bookingStatus ?? "-").toUpperCase()),
                          ],
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          )),
    );
  }

  Widget _infoText(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: isHeader ? 14 : 13,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}