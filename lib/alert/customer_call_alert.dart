import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../component/alert_close_button.dart';
import '../component/networks/api.dart';
import '../component/textStyle.dart';
import '../view/administration/model/user_model.dart';
import '../view/dashboard_view/models/jobs_details_model.dart';
import '../view/setting/model/getManageExtrntionModel.dart' hide Employee;

void showCustomerCallExtensionDialog(
    BuildContext context, {required dynamic bookingItem,
    }) {
  Get.dialog(
    CallCustomerExtensionDialog(bookingItem: bookingItem),
  );
}

class CallCustomerExtensionDialog extends StatefulWidget {
  const CallCustomerExtensionDialog({super.key, required this.bookingItem});

  final dynamic bookingItem;

  @override
  State<CallCustomerExtensionDialog> createState() => _CallCustomerExtensionDialogState();
}

class _CallCustomerExtensionDialogState extends State<CallCustomerExtensionDialog> {
  final FocusNode _dialogFocusNode = FocusNode();

  String _customerPhone = "";
  bool _isFetchingPhone = false;
  bool _isFetchingExtensions = true;
  List<String> _availableExtensions = [];
  int _focusedIndex = 0;

  static const List<LogicalKeyboardKey> _digitKeys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  static const List<LogicalKeyboardKey> _numpadKeys = [
    LogicalKeyboardKey.numpad1,
    LogicalKeyboardKey.numpad2,
    LogicalKeyboardKey.numpad3,
    LogicalKeyboardKey.numpad4,
    LogicalKeyboardKey.numpad5,
    LogicalKeyboardKey.numpad6,
    LogicalKeyboardKey.numpad7,
    LogicalKeyboardKey.numpad8,
    LogicalKeyboardKey.numpad9,
  ];

  @override
  void initState() {
    super.initState();
    _customerPhone = _extractPhoneFromBooking(widget.bookingItem);
    final cachedExtensions = Employee.selectedEmployee?.extensionNumbers ?? const <String>[];
    if (cachedExtensions.isNotEmpty) {
      _availableExtensions = List<String>.from(cachedExtensions);
      _isFetchingExtensions = false;
    }

    if (_customerPhone.isEmpty) {
      _fetchCustomerPhone();
    }
    _fetchExtensions();
  }

  @override
  void dispose() {
    _dialogFocusNode.dispose();
    super.dispose();
  }

  String _extractPhoneFromBooking(dynamic item) {
    if (item == null) return "";
    try {
      final mobile = item.mobile?.toString().trim() ?? "";
      if (mobile.isNotEmpty && mobile.toLowerCase() != "null") {
        return mobile;
      }
      final telephone = item.telephone?.toString().trim() ?? "";
      if (telephone.isNotEmpty && telephone.toLowerCase() != "null") {
        return telephone;
      }
    } catch (e) {
      debugPrint("Error reading booking phone: $e");
    }
    return "";
  }

  Future<void> _fetchCustomerPhone() async {
    final bookingId = widget.bookingItem?.id;
    if (bookingId == null) return;

    setState(() => _isFetchingPhone = true);
    try {
      var response = await Api().get("bookings/getbyid/$bookingId");
      if (!mounted) return;
      if (response.statusCode == 200) {
        final parsed = JobsDetailsJobs.fromJson(response.data);
        if (parsed.booking.isNotEmpty) {
          final match = parsed.booking.firstWhereOrNull(
                (b) => b.id?.toString() == bookingId.toString(),
          ) ??
              parsed.booking.first;
          final fetchedPhone = _extractPhoneFromBooking(match);
          if (fetchedPhone.isNotEmpty) {
            setState(() => _customerPhone = fetchedPhone);
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching booking phone from bookings/getbyid: $e");
    } finally {
      if (mounted) {
        setState(() => _isFetchingPhone = false);
      }
    }
  }

  Future<void> _fetchExtensions() async {
    try {
      final response =
      await Api().get("employeeextension/get", sendCompanyId: true);
      if (!mounted) return;
      if (response != null && response.statusCode == 200) {
        final model = GetManageExtentionModel.fromJson(response.data);
        if (model.status == true && model.employeeExtensions != null) {
          final currentEmpId = Employee.selectedEmployee?.id;
          final list = model.employeeExtensions!;

          final empExts = list
              .where((e) =>
          currentEmpId == null ||
              e.employeeId == currentEmpId ||
              e.employee?.id == currentEmpId)
              .map((e) => e.extensionNumber?.trim() ?? "")
              .where((ext) => ext.isNotEmpty)
              .toList();

          final allExts = list
              .map((e) => e.extensionNumber?.trim() ?? "")
              .where((ext) => ext.isNotEmpty)
              .toList();

          final fetchedList =
          (empExts.isNotEmpty ? empExts : allExts).toSet().toList();

          if (fetchedList.isNotEmpty) {
            setState(() {
              _availableExtensions = fetchedList;
              if (_focusedIndex >= _availableExtensions.length) {
                _focusedIndex = 0;
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching extensions: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingExtensions = false;
          if (_availableExtensions.isEmpty) {
            final fallback = Employee.selectedEmployee?.extensionNumber?.trim() ?? "";
            if (fallback.isNotEmpty) {
              _availableExtensions = [fallback];
            }
          }
        });
      }
    }
  }

  Future<void> _placeCall(String selectedExtension) async {
    final phoneNum = _customerPhone.trim();
    if (phoneNum.isEmpty) {
      BotToast.showText(text: "CUSTOMER PHONE NUMBER NOT FOUND");
      return;
    }

    final cleanNumber = phoneNum.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleanNumber.isEmpty) {
      BotToast.showText(text: "INVALID CUSTOMER PHONE NUMBER");
      return;
    }

    Get.back();

    // Trigger Direct Call and bring VipVoip Companion window to the top
    final vipVoipUri = Uri.parse("vipvoip:$cleanNumber");
    final v4voipUri = Uri.parse("v4voip:$cleanNumber");
    final telUri = Uri.parse("tel:$cleanNumber");

    try {
      if (await canLaunchUrl(vipVoipUri)) {
        await launchUrl(
          vipVoipUri,
          mode: LaunchMode.externalNonBrowserApplication,
        );
      } else if (await canLaunchUrl(v4voipUri)) {
        await launchUrl(
          v4voipUri,
          mode: LaunchMode.externalNonBrowserApplication,
        );
      } else if (await canLaunchUrl(telUri)) {
        await launchUrl(
          telUri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        await launchUrl(
          vipVoipUri,
          mode: LaunchMode.externalNonBrowserApplication,
        );
      }
      BotToast.showText(
        text: "VIPVOIP CALL STARTED: (EXT: $selectedExtension)",
      );
    } catch (e) {
      debugPrint("Error launching VipVoip app: $e");
      try {
        await launchUrl(vipVoipUri, mode: LaunchMode.externalApplication);
      } catch (_) {}
      BotToast.showText(
        text:
        "VIPVOIP CALL INITIATED FOR $cleanNumber (EXT: $selectedExtension)",
      );
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      Get.back();
      return KeyEventResult.handled;
    }

    if (_availableExtensions.isEmpty) return KeyEventResult.ignored;

    final digitIdx = _digitKeys.indexOf(key);
    final numpadIdx = _numpadKeys.indexOf(key);
    final numberIdx = digitIdx != -1 ? digitIdx : numpadIdx;
    if (numberIdx != -1 && numberIdx < _availableExtensions.length) {
      _placeCall(_availableExtensions[numberIdx]);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _focusedIndex = (_focusedIndex + 1) % _availableExtensions.length;
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _focusedIndex = (_focusedIndex - 1 + _availableExtensions.length) %
            _availableExtensions.length;
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_focusedIndex >= 0 && _focusedIndex < _availableExtensions.length) {
        _placeCall(_availableExtensions[_focusedIndex]);
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final String headerTitle = _customerPhone.isNotEmpty
        ? "CALL ${_customerPhone.toUpperCase()}"
        : (_isFetchingPhone ? "CALL ..." : "CALL CUSTOMER");

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Focus(
        focusNode: _dialogFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Container(
          width: 300,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: DynamicColors.gryClr.withOpacity(0.5),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.call, color: DynamicColors.primaryClr),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        headerTitle,
                        overflow: TextOverflow.ellipsis,
                        style: mozillaTextSemiBoldText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const AlertCloseButton(),
                  ],
                ),
              ),

              // Body
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "CHOOSE THE EXTENSION TO CALL FROM.\nPRESS ITS NUMBER KEY TO PICK IT.",
                      style: outFitRegular(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ).copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    if (_isFetchingExtensions && _availableExtensions.isEmpty)
                      Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text(
                              "LOADING EXTENSIONS...",
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_availableExtensions.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          "NO EXTENSIONS AVAILABLE",
                          textAlign: TextAlign.center,
                          style: outFitRegular(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 0;
                              i < _availableExtensions.length;
                              i++) ...[
                                if (i > 0) const SizedBox(height: 8),
                                _buildExtensionTile(
                                  index: i,
                                  extension: _availableExtensions[i],
                                  isHighlighted: i == _focusedIndex,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (!_isFetchingPhone && _customerPhone.isEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        "NO CUSTOMER PHONE NUMBER ON THIS BOOKING",
                        style: outFitRegular(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.red.shade600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExtensionTile({
    required int index,
    required String extension,
    required bool isHighlighted,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        if (_focusedIndex != index) {
          setState(() => _focusedIndex = index);
        }
      },
      child: GestureDetector(
        onTap: () => _placeCall(extension),
        child: Container(
          decoration: BoxDecoration(
            color: isHighlighted ? Colors.white : const Color(0xFFF4F6F8),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isHighlighted
                  ? const Color(0xFFD1D5DB)
                  : const Color(0xFFE2E8F0),
              width: isHighlighted ? 1.8 : 1.0,
            ),
            boxShadow: isHighlighted
                ? const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ]
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (index < 9) ...[
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D000000),
                        offset: Offset(0, 1),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                  child: Text(
                    "${index + 1}",
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              const Text(
                "#",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  extension,
                  overflow: TextOverflow.ellipsis,
                  style: mozillaTextSemiBoldText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}