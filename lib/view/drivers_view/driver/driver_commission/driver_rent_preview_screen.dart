import 'package:collection/collection.dart';
import 'package:dashboard_new1/view/drivers_view/controller/driver_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../../../component/color.dart';
import '../../../../component/networks/api.dart';
import '../../../../component/textStyle.dart';
import '../../../administration/model/list_subsDiary.dart';
import '../../model/update_driver_rent_model.dart' show UpdateDriverRent;

class DriverRentViewScreen extends StatefulWidget {
  final UpdateDriverRent? rent;
  final Subsidiaries? subsidiary;
  const DriverRentViewScreen({super.key, this.rent, this.subsidiary});

  @override
  State<DriverRentViewScreen> createState() => _DriverRentViewScreenState();
}

class _DriverRentViewScreenState extends State<DriverRentViewScreen> {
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
  void didUpdateWidget(covariant DriverRentViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subsidiary != null && widget.subsidiary != _subsidiary) {
      setState(() {
        _subsidiary = widget.subsidiary;
      });
    }
  }

  Future<void> _fetchSubsidiary() async {
    if (_subsidiary != null) return;

    final controller = Get.isRegistered<DriverController>()
        ? Get.find<DriverController>()
        : null;

    final data = widget.rent ??
        controller?.updateDriverRentByIdModel?.driverRent;
    final subId = data?.driver?.subsidiaryId;

    if (controller != null) {
      if (controller.subsDiaryModel?.subsidiaries != null &&
          controller.subsDiaryModel!.subsidiaries!.isNotEmpty) {
        Subsidiaries? matched;
        if (subId != null) {
          matched = controller.subsDiaryModel!.subsidiaries!
              .firstWhereOrNull((s) => s.id == subId);
        }
        matched ??= controller.selectedSubsidiary ??
            controller.subsDiaryModel!.subsidiaries!.first;

        if (mounted) {
          setState(() {
            _subsidiary = matched;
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
          Subsidiaries? matched;
          if (subId != null) {
            matched = model.subsidiaries!
                .firstWhereOrNull((s) => s.id == subId);
          }
          matched ??= model.subsidiaries!.first;

          if (mounted) {
            setState(() {
              _subsidiary = matched;
            });
          }

          if (controller != null) {
            controller.subsDiaryModel = model;
          }
        }
      }
    } catch (e) {
      print("Error fetching subsidiary in DriverRentViewScreen: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<DriverController>()
        ? Get.find<DriverController>()
        : null;

    final data = widget.rent ?? controller?.updateDriverRentByIdModel?.driverRent;
    final items = data?.driverRentLineitems ?? [];

    final subsidiaryData = _subsidiary ??
        (controller != null
            ? (controller.selectedSubsidiary ??
                (data?.driver?.subsidiaryId != null
                    ? controller.subsDiaryModel?.subsidiaries
                        ?.firstWhereOrNull((s) => s.id == data!.driver!.subsidiaryId)
                    : null) ??
                controller.subsDiaryModel?.subsidiaries?.firstOrNull)
            : null);

    final currentDriverId = data?.driver?.id;

    final storage = GetStorage();

    String mobileNumber = storage.read<String>('temp_driver_rent_mobile') ??
        storage.read<String>('temp_driver_mobile') ??
        "";
    String telephoneNumber = storage.read<String>('temp_driver_rent_telephone') ??
        storage.read<String>('temp_driver_telephone') ??
        "";

    if (controller != null && controller.driverRentModel?.drivers != null) {
      try {
        final selectedDriverData = controller.driverRentModel!.drivers!.firstWhere(
              (d) => d.id == currentDriverId,
        );
        if (mobileNumber.isEmpty && (selectedDriverData.mobile ?? "").isNotEmpty) {
          mobileNumber = selectedDriverData.mobile!;
        }
        if (telephoneNumber.isEmpty && (selectedDriverData.telephone ?? "").isNotEmpty) {
          telephoneNumber = selectedDriverData.telephone!;
        }
      } catch (_) {}
    }

    final fromDate = data?.fromDate != null
        ? data!.fromDate.toString().split(' ').first
        : (controller?.updateRentFilterFromDate ?? '');

    final toDate = data?.toDate != null
        ? data!.toDate.toString().split(' ').first
        : (controller?.updateRentFilterToDate ?? '');

    final transactionDate = data?.transactionDate != null
        ? data!.transactionDate.toString().split('T').first.split(' ').first
        : (controller?.rentTransactionDateController.toString().split("T").first.split(" ").first ?? '');

    double calculatedParkingCongestion = 0.0;
    for (var item in items) {
      final b = item.booking;
      if (b != null) {
        final pc = double.tryParse(b.parkingCharges ?? '0') ?? 0.0;
        final cc = double.tryParse(b.congestionCharges ?? '0') ?? 0.0;
        calculatedParkingCongestion += (pc + cc);
      }
    }

    const tableBorder = TableBorder(
      verticalInside: BorderSide(color: Colors.black, width: 0.5),
      horizontalInside: BorderSide(color: Colors.black, width: 0.5),
      top: BorderSide(color: Colors.black, width: 0.5),
      left: BorderSide(color: Colors.black, width: 0.5),
      right: BorderSide(color: Colors.black, width: 0.5),
      bottom: BorderSide(color: Colors.black, width: 0.5),
    );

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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/cabflow_logo.png', height: 45),
                  const SizedBox(height: 8),
                  Center(
                    child: Text("DRIVER RENT",
                        style: mozillaTextSemiBoldText(
                            fontSize: 30, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 30),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildUIInfoColumn([
                        "EMAIL: ${(subsidiaryData?.email ?? "").toUpperCase()}",
                        "MOBILE: ${subsidiaryData?.emergencyContactNumber ?? ""}",
                        "TELEPHONE: ${subsidiaryData?.telephoneNumber ?? ""}",
                        "PERIOD: ($fromDate - $toDate)",
                      ]),
                      _buildUIInfoColumn([
                        "DRIVER: (${data?.driver?.username ?? ""})",
                        "NAME: ${(data?.driver?.name ?? "").toUpperCase()}",
                        "COMMISSION: ${data?.driver?.driverCommission ?? ""}%",
                        "DATE: $transactionDate",
                      ]),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Table(
                    border: tableBorder,
                    columnWidths: const {
                      0: FlexColumnWidth(1.2),
                      1: FlexColumnWidth(1.2),
                      2: FlexColumnWidth(3),
                      3: FlexColumnWidth(3),
                      13: FlexColumnWidth(1),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _buildTableCell("REF#", isHeader: true),
                          _buildTableCell("D/T", isHeader: true),
                          _buildTableCell("PICKUP", isHeader: true),
                          _buildTableCell("DROPOFF", isHeader: true),
                          _buildTableCell("VEH", isHeader: true),
                          _buildTableCell("ACC", isHeader: true),
                          _buildTableCell("J/T", isHeader: true),
                          _buildTableCell("P/T", isHeader: true),
                          _buildTableCell("FARE", isHeader: true),
                          _buildTableCell("PC", isHeader: true),
                          _buildTableCell("WC", isHeader: true),
                          _buildTableCell("EDC", isHeader: true),
                          _buildTableCell("CC", isHeader: true),
                          _buildTableCell("TOTAL", isHeader: true),
                        ],
                      ),
                      ...items.map((item) {
                        final b = item.booking;
                        return TableRow(
                          children: [
                            _buildTableCell(b?.referenceNumber ?? "",
                                hasEllipsis: true),
                            _buildTableCell(
                                "${b?.pickupDate ?? ''}\n${b?.pickupTime ?? ''}"),
                            _buildTableCell((b?.pickup ?? "").toUpperCase(),
                                hasEllipsis: true),
                            _buildTableCell((b?.dropoff ?? "").toUpperCase(),
                                hasEllipsis: true),
                            _buildTableCell(
                                (b?.vehicleType?.name ?? "").toUpperCase(),
                                hasEllipsis: true),
                            _buildTableCell((b?.account?.name ?? "").toUpperCase(),
                                hasEllipsis: true),
                            _buildTableCell(
                                (b?.journeyType?.journeyType ?? "").toUpperCase(),
                                hasEllipsis: true),
                            _buildTableCell(
                                (b?.paymentType?.name ?? "").toUpperCase(),
                                hasEllipsis: true),
                            _buildTableCell("£${b?.fares ?? '0'}"),
                            _buildTableCell("£${b?.parkingCharges ?? '0'}"),
                            _buildTableCell("£${b?.waitingCharges ?? '0'}"),
                            _buildTableCell("£${b?.extraDropCharges ?? '0'}"),
                            _buildTableCell("£${b?.congestionCharges ?? '0'}"),
                            _buildTableCell(
                                controller != null
                                    ? "£${controller.calculateBookingTotalCharges(b)}"
                                    : "£${(double.tryParse(b?.fares ?? '0') ?? 0) + (double.tryParse(b?.parkingCharges ?? '0') ?? 0) + (double.tryParse(b?.waitingCharges ?? '0') ?? 0) +
                                    (double.tryParse(b?.extraDropCharges ?? '0') ?? 0) + (double.tryParse(b?.congestionCharges ?? '0') ?? 0)}", isBold: true
                            ),
                            // _buildTableCell("£${b?.totalCharges ?? '0'}", isBold: true),
                          ],
                        );
                      }).toList(),
                    ],
                  ),

                  // FOOTER
                  Table(
                    border: null,
                    columnWidths: const {
                      0: FlexColumnWidth(1),
                      1: FixedColumnWidth(98), // Matching TOTAL column
                    },
                    children: [
                      _buildFooterRow(context, "CASH TOTAL:", double.tryParse(data?.cashJobsTotal ?? '0') ?? controller?.updateCashTotal ?? 0.0),
                      _buildFooterRow(context, "TOTAL:", double.tryParse(data?.jobsTotal ?? '0') ?? controller?.updateGrandTotal ?? 0.0),
                      _buildFooterRow(context, "ACCOUNT TOTAL:", double.tryParse(data?.accountJobsTotal ?? '0') ?? controller?.updateAccountTotal ?? 0.0),
                      _buildFooterRow(context, "PARKING/CONGESTION TOTAL:", controller?.updateParkingCongestion ?? calculatedParkingCongestion),
                      _buildFooterRow(context, "RENT TOTAL:", double.tryParse(data?.rentTotal ?? '0') ?? controller?.rTotal ?? 0.0),
                      _buildFooterRow(context, "OWED:", double.tryParse(data?.owed ?? '0') ?? controller?.updateOwed ?? 0.0),
                    ],
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          )),
    );
  }

  Widget _buildTableCell(String text,
      {bool isHeader = false, bool isBold = false, bool hasEllipsis = false}) {
    return Builder(builder: (context) {
      bool isLaptop = MediaQuery.of(context).size.width <= 1400;

      double finalFontSize =
      isHeader ? (isLaptop ? 11.0 : 14.0) : (isLaptop ? 10.0 : 12.0);
      double vPadding = isLaptop ? 4.0 : 8.0;
      double hPadding = isLaptop ? 2.0 : 4.0;

      return Padding(
        padding: EdgeInsets.symmetric(vertical: vPadding, horizontal: hPadding),
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: isHeader ? 2 : (hasEllipsis ? 1 : 3),
          overflow: hasEllipsis ? TextOverflow.ellipsis : TextOverflow.clip,
          style: TextStyle(
              fontSize: finalFontSize,
              fontWeight:
              (isHeader || isBold) ? FontWeight.bold : FontWeight.normal,
              color: isHeader ? Colors.white : Colors.black),
        ),
      );
    });
  }


  TableRow _buildFooterRow(BuildContext context, String label, double value,
      {bool isBold = false, bool isRed = false}) {
    bool isLaptop = MediaQuery.of(context).size.width <= 1400;
    double finalFontSize = isLaptop ? 11.0 : 14.0;
    double vPadding = isLaptop ? 4.0 : 6.0;

    return TableRow(
      children: [
        Container(
            alignment: Alignment.centerRight,
            padding:
            EdgeInsets.only(right: 15, top: vPadding, bottom: vPadding),
            child: SizedBox(
                width: isLaptop ? 220 : 260,
                child: Text(label,
                    textAlign: TextAlign.left,
                    style: TextStyle(
                        fontSize: finalFontSize,
                        fontWeight:
                        isBold ? FontWeight.bold : FontWeight.w500)))),
        Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: vPadding),
            child: Text("£${value.toStringAsFixed(2)}",
                style: TextStyle(
                    fontSize: finalFontSize,
                    fontWeight: FontWeight.bold,
                    color: isRed ? Colors.red : Colors.black))),
      ],
    );
  }

  Widget _buildUIInfoColumn(List<String> lines) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        final colonIndex = line.indexOf(':');
        final hasLabel = colonIndex != -1;
        final label = hasLabel ? line.substring(0, colonIndex + 1) : '';
        final value = hasLabel ? line.substring(colonIndex + 1) : line;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text.rich(
            TextSpan(
              children: [
                if (hasLabel)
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
      }).toList(),
    );
  }
}
