import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../component/color.dart';
import '../../../../component/textStyle.dart';
import '../../../component/networks/api.dart';
import '../../customer/model/restricDriver.dart';
import '../controller/report_controller.dart';
import 'models/list_driver_logs_model.dart';

class DriverLogsReportContent extends StatefulWidget {
  final DriverLogsBooking? booking;
  final List<DriverLogsBooking>? logsBooking;
  final DriverObject? driver;

  const DriverLogsReportContent({super.key, this.booking, this.logsBooking, this.driver});

  @override
  State<DriverLogsReportContent> createState() => _DriverLogsReportContentState();
}

class _DriverLogsReportContentState extends State<DriverLogsReportContent> {
  DriverObject? _driver;

  @override
  void initState() {
    super.initState();
    _driver = widget.driver;
    _fetchDriverDetails();
  }

  @override
  void didUpdateWidget(covariant DriverLogsReportContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.driver != null && widget.driver != _driver) {
      setState(() {
        _driver = widget.driver;
      });
    }
  }

  Future<void> _fetchDriverDetails() async {
    if (_driver != null) return;

    if (Get.isRegistered<ReportController>()) {
      final ctrl = Get.find<ReportController>();
      if (ctrl.selectDriverObject != null) {
        if (mounted) {
          setState(() {
            _driver = ctrl.selectDriverObject;
          });
        }
        return;
      }
    }

    try {
      final response = await Api().get('drivers/get', sendCompanyId: true);
      if (response.statusCode == 200) {
        final model = RestricDriverModel.fromJson(response.data);
        if (model.drivers != null && model.drivers!.isNotEmpty) {
          final matched = model.drivers!.first;

          if (mounted) {
            setState(() {
              _driver = matched;
            });
          }

          if (Get.isRegistered<ReportController>()) {
            final ctrl = Get.find<ReportController>();
            ctrl.selectDriverObject = matched;
            ctrl.allDriverData = model;
          }
        }
      }
    } catch (e) {
      print("Error fetching DriverDetail in DriveLogsViewScreen: $e");
    }

  }


  @override
  Widget build(BuildContext context) {
    final controller = (Get.isRegistered<ReportController>()
            ? Get.find<ReportController>()
            : null);

    final driverData = _driver ??
        (Get.isRegistered<ReportController>()
            ? Get.find<ReportController>().selectDriverObject
            : null);

    // final List lineItems = controller?.bookings ?? [];

    // final controller = Get.isRegistered<ReportController>()
    //     ? Get.find<ReportController>()
    //     : null;
    // Controller Data
    final List<DriverLogsBooking> bookings = widget.logsBooking ?? controller?.driverLogsData?.bookings ?? [];
    final String driverName = (driverData?.name)?.toUpperCase() ?? "N/A";
    final String driverEmail = (driverData?.email)?.toUpperCase() ?? "N/A";
    final String driverMobile = driverData?.mobile ?? "N/A";
    final String driverPhone = driverData?.telephone ?? "N/A";
    final int totalBookings = bookings.length;
    final double totalEarnings = bookings.fold(0.0, (sum, item) {
      return sum + (double.tryParse(item.fares.toString()) ?? 0.0);
    });

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset('assets/cabflow_logo.png', height: 45),
            const SizedBox(height: 8),
            Center(
                child: Text("DRIVER LOG",
                    style: outFitRegular(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ))
            ),

            const SizedBox(height: 40),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow("EMAIL: ", driverEmail),
                    const SizedBox(height: 8),
                    _infoRow("MOBILE: ", driverMobile),
                    const SizedBox(height: 8),
                    _infoRow("TELEPHONE: ", driverPhone),
                  ],
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "DRIVER ($driverName)",
                      style: mozillaTextSemiBoldText(fontSize: 15, color: Colors.black87),
                    ),
                    const SizedBox(height: 15),
                    _summaryRow("TOTAL BOOKINGS: ", "$totalBookings"),
                    const SizedBox(height: 8),
                    _summaryRow("TOTAL EARNINGS: ", "£${totalEarnings.toStringAsFixed(2)}"),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 30),

            Table(
              columnWidths: const {
                0: FlexColumnWidth(1.2), // Ref #
                1: FlexColumnWidth(1.8), // DateTime
                2: FlexColumnWidth(1.5), // Vehicle
                3: FlexColumnWidth(2.5), // Pickup
                4: FlexColumnWidth(2.5), // Dropoff
                5: FlexColumnWidth(1),   // Fare
              },
              border: TableBorder.all(
                color: Colors.black.withOpacity(0.2),
                width: 1,
              ),
              children: [
                // Table Header
                TableRow(
                  decoration: BoxDecoration(color: DynamicColors.primaryClr),
                  children: [
                    _buildTableCell("REF #", isHeader: true),
                    _buildTableCell("DATETIME", isHeader: true),
                    _buildTableCell("VEHICLE", isHeader: true),
                    _buildTableCell("PICKUP", isHeader: true),
                    _buildTableCell("DROPOFF", isHeader: true),
                    _buildTableCell("FARES", isHeader: true),
                  ],
                ),
                // Table Data
                ...bookings.map((booking) {
                  return TableRow(
                    children: [
                      _buildTableCell(booking.referenceNumber ?? "-"),
                      _buildTableCell("${booking.pickupDate}\n${booking.pickupTime}"),
                      _buildTableCell(booking.vehicleType?.name?.toUpperCase() ?? "-"),
                      _buildTableCell((booking.pickup ?? "-").toUpperCase(), textAlign: TextAlign.left),
                      _buildTableCell((booking.dropoff ?? "-").toUpperCase(), textAlign: TextAlign.left),
                      _buildTableCell("£${booking.fares ?? "0.00"}"),
                    ],
                  );
                }).toList(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: mozillaTextSemiBoldText(fontSize: 14)),
        Text(value, style: outFitRegular(fontSize: 14)),
      ],
    );
  }
  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: mozillaTextSemiBoldText(fontSize: 14)),
        Text(
          value,
          style: outFitRegular(
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildTableCell(String text, {bool isHeader = false, TextAlign textAlign = TextAlign.center, FontWeight? fontWeight}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
      child: Text(
        text,
        textAlign: textAlign,
        style: outFitRegular(
          fontSize: isHeader ? 14 : 12,
          fontWeight: isHeader ? FontWeight.bold : (fontWeight ?? FontWeight.normal),
          color: isHeader ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}