import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../component/color.dart';
import '../../../../component/textStyle.dart';
import '../../controller/driver_controller.dart';
import '../../model/driver_audit_model.dart';

class AuditReportScreen extends StatefulWidget {
  final String? driverId;

  const AuditReportScreen({super.key, this.driverId});

  @override
  State<AuditReportScreen> createState() => _AuditReportScreenState();
}

class _AuditReportScreenState extends State<AuditReportScreen> {
  Color get _accentGreen => DynamicColors.primaryClr;
  static const Color _textGreen = Color(0xFF059669);
  static const Color _newStateBg = Color(0xFFECFDF5);
  static const Color _pillBg = Color(0xFFF0FDF4);
  static const Color _headerBg = Color(0xFFF1F5F9);
  static const Color _borderColor = Color(0xFFE2E8F0);

  late final DriverController driverController;
  String _driverId = '';

  @override
  void initState() {
    super.initState();
    driverController = Get.isRegistered<DriverController>()
        ? Get.find<DriverController>()
        : Get.put(DriverController());
    _driverId = _resolveDriverId();
    if (_driverId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          driverController.fetchAuditDriverData(_driverId);
        }
      });
    }
  }

  String _resolveDriverId() {
    final explicit = widget.driverId?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;

    final fromGet = (Get.parameters['id'] ??
            Get.parameters['driver_id'] ??
            '')
        .trim();
    if (fromGet.isNotEmpty) return fromGet;

    final fromQuery = (Uri.base.queryParameters['id'] ??
            Uri.base.queryParameters['driver_id'] ??
            '')
        .trim();
    if (fromQuery.isNotEmpty) return fromQuery;

    final fragmentUri = Uri.tryParse(Uri.base.fragment);
    final fromFragment = (fragmentUri?.queryParameters['id'] ??
            fragmentUri?.queryParameters['driver_id'] ??
            '')
        .trim();
    return fromFragment;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Obx(() {
        if (_driverId.isEmpty) {
          return const Center(
            child: Text(
              'Driver ID is missing.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          );
        }

        if (driverController.isAuditDriverLoading.value) {
          return Center(
            child: CircularProgressIndicator(color: DynamicColors.primaryClr),
          );
        }

        final error = driverController.auditDriverError.value;
        if (error.isNotEmpty && driverController.driverAuditModel == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  error,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () =>
                      driverController.fetchAuditDriverData(_driverId),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return _buildBody();
      }),
    );
  }

  Widget _buildBody() {
    final auditModel = driverController.driverAuditModel;
    final auditDriver = auditModel?.driverInfo;
    final fallbackDriver = driverController.auditDriverData;

    final String name = _pickNonEmpty(
      auditDriver?.name,
      fallbackDriver?['name']?.toString(),
      fallback: 'N/A',
    ).toUpperCase();
    final String username = _pickNonEmpty(
      auditDriver?.username,
      fallbackDriver?['username']?.toString(),
      fallback: 'N/A',
    );
    final String mobile = _pickNonEmpty(
      auditDriver?.mobile,
      fallbackDriver?['mobile']?.toString() ??
          fallbackDriver?['telephone']?.toString(),
      fallback: 'N/A',
    );

    final sub = driverController.auditSubsidiary ??
        driverController.selectedSubsidiary ??
        driverController.subsDiaryModel?.subsidiaries?.firstOrNull;
    final String subAddress = _pickNonEmpty(
      sub?.address,
      null,
      fallback: 'N/A',
    ).toUpperCase();
    final String subEmail = _pickNonEmpty(
      sub?.email,
      null,
      fallback: 'N/A',
    ).toUpperCase();
    final String subPhone = _pickNonEmpty(
      sub?.telephoneNumber,
      sub?.emergencyContactNumber,
      fallback: 'N/A',
    ).toUpperCase();

    final List<DriverAuditItem> audits = auditModel?.audits ?? const [];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildHeaderCard(
            name: name,
            username: username,
            mobile: mobile,
            address: subAddress,
            email: subEmail,
            phone: subPhone,
          ),
          const SizedBox(height: 14),
          Text(
            "AUDIT LOGS",
            style: mozillaTextSemiBoldText(
              fontSize: 13,
              color: DynamicColors.black,
            ).copyWith(letterSpacing: 0.4),
          ),
          const SizedBox(height: 10),
          _buildAuditLogsTable(audits),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  String _pickNonEmpty(String? primary, String? secondary,
      {required String fallback}) {
    if (primary != null && primary.trim().isNotEmpty) return primary.trim();
    if (secondary != null && secondary.trim().isNotEmpty) {
      return secondary.trim();
    }
    return fallback;
  }

  Widget _buildHeaderCard({
    required String name,
    required String username,
    required String mobile,
    required String address,
    required String email,
    required String phone,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: [
            Container(
              height: 3,
              width: double.infinity,
              color: _accentGreen,
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  height: 52,
                  child: Image.asset(
                    "assets/cabflow_logo.png",
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _accentGreen, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          "CABFLOW",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _accentGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // const SizedBox(height: 10),
            Text(
              "DRIVER AUDIT REPORT",
              style: mozillaTextSemiBoldText(
                fontSize: 20,
                color: DynamicColors.black,
              ).copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.6),
            ),
            const SizedBox(height: 4),
            Text(
              "$address\n$email\n$phone",
              textAlign: TextAlign.center,
              style: mozillaTextRegularText(
                fontSize: 10.5,
                color: Colors.grey.shade600,
              ).copyWith(height: 1.4),
            ),
            const SizedBox(height: 18),
            Padding(
              padding:  EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding:
                     EdgeInsets.symmetric(vertical: 10, horizontal: 22),
                decoration: BoxDecoration(
                  color: DynamicColors.secondaryClr.withValues(alpha: 0.2), // latest Flutter
                  border: Border.all(color: DynamicColors.primaryClr, width: 1.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Wrap(
                  spacing: 26,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildInfoText("DRIVER: ", name),
                    _buildInfoText("USERNAME: ", username),
                    _buildInfoText("MOBILE: ", mobile),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: _borderColor),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoText(String label, String value) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: label,
            style: mozillaTextSemiBoldText(
              fontSize: 12,
              color: DynamicColors.primaryClr,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: value,
            style: mozillaTextSemiBoldText(
              fontSize: 12.5,
              color: DynamicColors.black,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditLogsTable(List<DriverAuditItem> audits) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double tableWidth =
            constraints.maxWidth < 850 ? 850 : constraints.maxWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _borderColor),
                borderRadius: BorderRadius.circular(6),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Column(
                  children: [
                    _buildTableHeaderRow(),
                    if (audits.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        alignment: Alignment.center,
                        child: Text(
                          "No audit logs recorded",
                          style: mozillaTextRegularText(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      )
                    else
                      for (int i = 0; i < audits.length; i++)
                        _buildTableDataRow(
                          audits[i],
                          showBottomBorder: i < audits.length - 1,
                        ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTableHeaderRow() {
    return Container(
      decoration: const BoxDecoration(
        color: _headerBg,
        border: Border(bottom: BorderSide(color: _borderColor)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeaderCell("EMPLOYEE", flex: 13),
            _buildHeaderCell("OPERATION", flex: 11),
            _buildHeaderCell("PREVIOUS STATE", flex: 28),
            _buildHeaderCell("NEW STATE", flex: 28),
            _buildHeaderCell("DATE", flex: 10),
            _buildHeaderCell("TIME", flex: 10, showRightBorder: false),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCell(
    String title, {
    required int flex,
    bool showRightBorder = true,
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          border: showRightBorder
              ? const Border(right: BorderSide(color: _borderColor))
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: mozillaTextSemiBoldText(
            fontSize: 11,
            color: DynamicColors.black,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildTableDataRow(
    DriverAuditItem item, {
    required bool showBottomBorder,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: showBottomBorder
            ? const Border(bottom: BorderSide(color: _borderColor))
            : null,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // EMPLOYEE
            Expanded(
              flex: 13,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: _borderColor)),
                ),
                alignment: Alignment.center,
                child: Text(
                  item.employeeDisplay,
                  textAlign: TextAlign.center,
                  style: mozillaTextSemiBoldText(
                    fontSize: 11,
                    color: DynamicColors.black,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            // OPERATION
            Expanded(
              flex: 11,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: _borderColor)),
                ),
                alignment: Alignment.center,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.operation,
                    style: mozillaTextSemiBoldText(
                      fontSize: 10,
                      color: DynamicColors.black,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            // PREVIOUS STATE
            Expanded(
              flex: 28,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: _borderColor)),
                ),
                alignment: Alignment.centerLeft,
                child: SelectableText(
                  item.previousState,
                  style: mozillaTextRegularText(
                    fontSize: 11,
                    color: Colors.grey.shade700,
                  ).copyWith(height: 1.4),
                ),
              ),
            ),

            // NEW STATE
            Expanded(
              flex: 28,
              child: Container(
                padding:
                     EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration:  BoxDecoration(
                  color: DynamicColors.secondaryClr.withValues(alpha: 0.2),
                  border: Border(right: BorderSide(color: _borderColor)),
                ),
                alignment: Alignment.centerLeft,
                child: SelectableText(
                  item.newState,
                  style: mozillaTextRegularText(
                    fontSize: 11,
                  ).copyWith( height: 1.4),
                ),
              ),
            ),

            // DATE
            Expanded(
              flex: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: _borderColor)),
                ),
                alignment: Alignment.center,
                child: Text(
                  item.formattedDate,
                  textAlign: TextAlign.center,
                  style: mozillaTextSemiBoldText(
                    fontSize: 11,
                    color: DynamicColors.black,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            // TIME
            Expanded(
              flex: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                alignment: Alignment.center,
                child: Text(
                  item.time,
                  textAlign: TextAlign.center,
                  style: mozillaTextSemiBoldText(
                    fontSize: 11,
                    color: DynamicColors.black,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
