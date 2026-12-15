import 'package:dashboard_new1/component/text_widget.dart';
import 'package:dashboard_new1/view/dashboard_view/widgets/time_picker_widget.dart';
import 'package:dashboard_new1/view/dashboard_view/widgets/user_info_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../alert/search_booking.dart';
import '../../../component/color.dart';
import '../../../component/customButton.dart';
import '../../../component/datatable_widget.dart';
import '../../../component/pagination.dart';
import '../../../component/textStyle.dart';
import '../../../component/text_field.dart';
import '../../page_scroller.dart';
import '../../setting/controller/setting_controller.dart';
import '../../setting/model/call_logs_by_status_model.dart';
import 'callHistory_pdf.dart';



/// ==========================================
/// REUSABLE WIDGETS FOR CALL LOGS SCREEN
/// ==========================================

/// Reusable Header Widget displaying "CALL LOGS (count)"
class CallLogHeaderWidget extends StatelessWidget {
  const CallLogHeaderWidget({super.key, required this.totalCount});
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: Get.width,
      padding: const EdgeInsets.all(16.0),
      color: DynamicColors.gryClr.withOpacity(0.5),
      child: Row(
        children: [
          Text(
            "CALL LOGS ",
            style: mozillaTextSemiBoldText(
                fontWeight: FontWeight.w800, fontSize: 23, color: Colors.black87),
          ),
          Text(
            "($totalCount)",
            style: mozillaTextSemiBoldText(
                fontWeight: FontWeight.w800, fontSize: 23, color: DynamicColors.primaryClr),
          ),
        ],
      ),
    );
  }
}

/// Reusable Status Badge Widget (e.g. Received / missed / Incoming with phone icon in green/red pill)
class CallLogStatusBadge extends StatelessWidget {
  const CallLogStatusBadge({super.key, this.status = "Received"});
  final String status;

  @override
  Widget build(BuildContext context) {
    final bool isMissed = status.toLowerCase() == 'missed';
    final Color color = isMissed ? Colors.red : Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.call_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable Action Button Widget (e.g. PICK button with phone icon)
class CallLogActionButton extends StatelessWidget {
  const CallLogActionButton({
    super.key,
    required this.onPressed,
    this.label = "PICK",
    this.icon = Icons.call_rounded,
    this.color = Colors.green,
  });

  final VoidCallback onPressed;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        minimumSize: const Size(60, 30),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// Reusable Filter Toolbar Widget
class CallLogFilterToolbar extends StatelessWidget {
  const CallLogFilterToolbar({
    super.key,
    required this.controller,
    required this.isMobile,
    required this.fieldWidth,
    required this.onSearch,
    required this.onClear,
    required this.onStatusFilter,
    required this.onViewPdf,
  });

  final SettingController controller;
  final bool isMobile;
  final double fieldWidth;
  final VoidCallback onSearch;
  final VoidCallback onClear;
  final Function(String status) onStatusFilter;
  final VoidCallback onViewPdf;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // From Date
        labeledField(
          context: context,
          isMobile: isMobile,
          label: "FROM:",
          column: false,
          width: 180,
          child: SizedBox(
            height: 30,
            child: KeyboardDatePicker(
              key: ValueKey("from_date_${controller.datePickerKey}"),
              initialDate: controller.callFromDate.value,
              onChanged: (date) {
                controller.callFromDate.value = date;
                controller.isDateSelected = true;
              },
            ),
          ),
        ),
        // From Time
        labeledField(
          context: context,
          isMobile: isMobile,
          label: "",
          column: false,
          width: 110,
          child: CustomTimePicker(
            controller: controller.callStartTimeController,
            onTimeSelected: (time) {},
          ),
        ),
        // To Date
        labeledField(
          context: context,
          isMobile: isMobile,
          label: "TO:",
          column: false,
          width: 180,
          child: SizedBox(
            height: 30,
            child: KeyboardDatePicker(
              key: ValueKey("to_date_${controller.datePickerKey}"),
              initialDate: controller.callToDate.value,
              onChanged: (date) {
                controller.callToDate.value = date;
                controller.isDateSelected = true;
              },
            ),
          ),
        ),
        // To Time
        labeledField(
          context: context,
          isMobile: isMobile,
          label: "",
          column: false,
          width: 110,
          child: CustomTimePicker(
            controller: controller.callEndTimeController,
            onTimeSelected: (time) {},
          ),
        ),
        // Mobile Field
        CustomTextField(
          borderRadius: 4,
          controller: controller.callMobileController,
          width: fieldWidth > 200 ? 180 : fieldWidth,
          hintText: "MOBILE",
        ),
        // Search Button
        CustomButton(
          height: 35,
          width: 80,
          verticalPadding: 0.0,
          borderRadius: 4,
          btnText: AppText.search,
          fontSize: 14,
          onTap: onSearch,
        ),
        // Clear Button
        CustomButton(
          height: 35,
          width: 80,
          verticalPadding: 0.0,
          borderRadius: 4,
          btnText: AppText.clear,
          fontSize: 14,
          onTap: onClear,
        ),
        // Status Toggle Buttons (ALL, RECEIVED, MISSED)
        Obx(() {
          final currentStatus = controller.selectedCallStatus.value;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _statusButton(
                title: "ALL",
                isSelected: currentStatus.isEmpty,
                onTap: () => onStatusFilter(''),
                color: DynamicColors.primaryClr,
              ),
              const SizedBox(width: 6),
              _statusButton(
                title: "RECEIVED",
                isSelected: currentStatus.toLowerCase() == 'received',
                onTap: () => onStatusFilter('Received'),
                color: Colors.green,
              ),
              const SizedBox(width: 6),
              _statusButton(
                title: "MISSED",
                isSelected: currentStatus.toLowerCase() == 'missed',
                onTap: () => onStatusFilter('missed'),
                color: Colors.red,
              ),
            ],
          );
        }),
        // View Button -> Opens Call History PDF View
        CustomButton(
          height: 35,
          width: 70,
          verticalPadding: 0.0,
          borderRadius: 4,
          btnText: "VIEW",
          fontSize: 14,
          onTap: onViewPdf,
        ),
      ],
    );
  }

  Widget _statusButton({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
    required Color color,
  }) {
    return isSelected
        ? ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: onTap,
            child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: onTap,
            child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          );
  }
}

/// ==========================================
/// MAIN SCREEN: CallHistoryExtensionScreen
/// ==========================================

class CallHistoryExtensionScreen extends StatefulWidget {
  const CallHistoryExtensionScreen({super.key});

  @override
  State<CallHistoryExtensionScreen> createState() => _CallHistoryExtensionScreenState();
}

class _CallHistoryExtensionScreenState extends State<CallHistoryExtensionScreen> {
  final SettingController controller = Get.isRegistered<SettingController>()
      ? Get.find<SettingController>()
      : Get.put(SettingController());

  @override
  Widget build(BuildContext context) {
    return PageScrollWrapper(
      child: GetBuilder<SettingController>(
        initState: (state) {
          controller.getCallLogsByStatus();
        },
        builder: (controller) {
          return LayoutBuilder(builder: (context, constraints) {
            final double maxWidth = constraints.maxWidth;
            final bool isMobile = maxWidth < 600;
            final bool isTablet = maxWidth >= 600 && maxWidth < 1024;
            final double fieldWidth = isMobile ? maxWidth : (isTablet ? maxWidth / 2 : maxWidth / 4);

            final callLogs = controller.callLogsByStatusModel?.callLogs ?? [];
            final totalCount = controller.callLogsByStatusModel?.count ?? callLogs.length;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 15),
                  // Reusable Header
                  CallLogHeaderWidget(totalCount: totalCount),
                  const SizedBox(height: 25),

                  // Reusable Filters Toolbar
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0, right: 8.0),
                    child: CallLogFilterToolbar(
                      controller: controller,
                      isMobile: isMobile,
                      fieldWidth: fieldWidth,
                      onSearch: () => controller.getCallLogsByStatus(),
                      onClear: () {
                        controller.clearCallFilters();
                        controller.selectedCallStatus.value = '';
                        controller.getCallLogsByStatus();
                        setState(() {});
                      },
                      onStatusFilter: (status) {
                        controller.selectedCallStatus.value = status;
                        controller.getCallLogsByStatus();
                      },
                      onViewPdf: () {
                        if (callLogs.isEmpty) {
                          Get.snackbar("Call History PDF", "No call logs available to export.",
                              backgroundColor: Colors.orange, colorText: Colors.white);
                          return;
                        }
                        exportCallHistoryPdf(callLogs);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Datatable Section
                  SizedBox(
                    width: MediaQuery.of(context).size.width,
                    child: controller.isCallLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(40.0),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : SingleChildScrollView(
                            child: DatatableWidget(
                              columns: [
                                buildHeaderWithSearch(title: "NAME", removeSearching: true),
                                buildHeaderWithSearch(title: "MOBILE", removeSearching: true),
                                buildHeaderWithSearch(title: "DATE", removeSearching: true),
                                buildHeaderWithSearch(title: "TIME", removeSearching: true),
                                buildHeaderWithSearch(title: "EXTENSION", removeSearching: true),
                                buildHeaderWithSearch(title: "STATUS", removeSearching: true),
                                buildHeaderWithSearch(title: "ACTIONS", removeSearching: true),
                              ],
                              totalRow: callLogs.length,
                              rows: callLogs.map((log) {
                                // Parse date & time from datetime string if available
                                String rawDt = log.datetime ?? '';
                                String dateStr = '';
                                String timeStr = '';
                                if (rawDt.isNotEmpty) {
                                  try {
                                    final parsed = DateTime.parse(rawDt);
                                    dateStr = "${parsed.day.toString().padLeft(2, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.year.toString().substring(2)}";
                                    timeStr = "${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}";
                                  } catch (_) {
                                    if (rawDt.length >= 16) {
                                      dateStr = rawDt.substring(0, 10);
                                      timeStr = rawDt.substring(11, 16);
                                    } else {
                                      dateStr = rawDt;
                                    }
                                  }
                                }

                                return DataRow(cells: [
                                  DataCell(Center(child: Text(log.customer?.isNotEmpty == true ? log.customer! : '-'))),
                                  DataCell(Center(child: Text(log.callerId ?? log.dialedNumber ?? '-'))),
                                  DataCell(Center(child: Text(dateStr))),
                                  DataCell(Center(child: Text(timeStr))),
                                  DataCell(Center(child: Text(log.extensionNumber ?? '-'))),
                                  DataCell(
                                    Center(
                                      child: CallLogStatusBadge(status: log.status ?? 'Received'),
                                    ),
                                  ),
                                  DataCell(
                                    Center(
                                      child: CallLogActionButton(
                                      label: "PICK",
                                      icon: Icons.call_rounded,
                                      color: DynamicColors.primaryClr,
                                      onPressed: () {
                                        Get.snackbar(
                                          "Pick Call",
                                          "Picking call for number: ${log.callerId ?? log.dialedNumber ?? ''} on extension ${log.extensionNumber ?? ''}",
                                          snackPosition: SnackPosition.BOTTOM,
                                          backgroundColor: Colors.green,
                                          colorText: Colors.white,
                                        );
                                      },
                                    ),
                                  )),
                                ]);
                              }).toList(),
                            ),
                          ),
                  ),
                  const SizedBox(height: 15),

                ],
              ),
            );
          });
        },
      ),
    );
  }
}
