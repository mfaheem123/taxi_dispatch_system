import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import '../../alert/allocate_driver_alert.dart';
import '../../alert/cancel_booking_alert.dart';
import '../../alert/complete_alert.dart';
import '../../alert/dispatch_booking.dart';
import '../../alert/edit_booking_fare.dart';
import '../../alert/fob_alert.dart';
import '../../alert/future_booking_alert.dart';
import '../../alert/send_email_alert.dart';
import '../../alert/sms_dispatch_alert.dart';
import '../../component/textStyle.dart';
import '../../component/text_widget.dart';
import '../../routes/app_pages.dart';
import '../../utils/open_edit_booking_tab.dart';
import '../../utils/open_new_window_stub.dart';
import '../dashboard_view/Controller/dashboard_controller.dart';
import '../dashboard_view/dashboard/F3_alert.dart';

Widget customWidget({value, ValueChanged<bool?>? onChanged, String? text, double? width}){
  return SizedBox(
    width: width?? 120,
    child: Row(
      children: [
        SizedBox(
          height: 20,
          width: 20,
          child: Checkbox(
            value: value,
            onChanged: onChanged,
          ),
        ),
        Text(text ?? AppText.completed,
          style: mozillaTextRegularText(
            fontSize: 12,
          ),
        )
      ],
    ),
  );
}


List<Widget> wrapBookingRowCells({
  required BuildContext context,
  required dynamic item,
  required Map<String, double> widths,
  required List<dynamic> cells,
  int tabIndex = 0,
  VoidCallback? onRefresh,
}) {
  final widthList = widths.values.toList();
  return List<Widget>.generate(cells.length, (i) {
    final raw = cells[i];
    final Widget child = raw is Widget
        ? raw
        : SizedBox(
      width: i < widthList.length ? widthList[i] : null,
      child: Text(
        raw?.toString() ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
      ),
    );
    return wrapBookingRightClick(
      context: context,
      item: item,
      tabIndex: tabIndex,
      onRefresh: onRefresh,
      child: child,
    );
  });
}

Widget wrapBookingRightClick({
  required BuildContext context,
  required dynamic item,
  required Widget child,
  int tabIndex = 0,
  VoidCallback? onRefresh,
}) {
  return Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      if (event.kind == PointerDeviceKind.mouse &&
          event.buttons == kSecondaryMouseButton) {
        final overlayObj = Overlay.maybeOf(context)?.context.findRenderObject();
        if (overlayObj is! RenderBox) return;
        final position = RelativeRect.fromRect(
          Rect.fromPoints(event.position, event.position),
          Offset.zero & overlayObj.size,
        );
        _showBookingContextMenu(
          context: context,
          position: position,
          item: item,
          tabIndex: tabIndex,
          onRefresh: onRefresh,
        );
      }
    },
    child: child,
  );
}

OverlayEntry? _bookingSubMenuEntry;

void _hideBookingSubMenu() {
  _bookingSubMenuEntry?.remove();
  _bookingSubMenuEntry = null;
}

Future<void> _showBookingContextMenu({
  required BuildContext context,
  required RelativeRect position,
  required dynamic item,
  required int tabIndex,
  VoidCallback? onRefresh,
}) async {
  _hideBookingSubMenu();
  const double menuWidth = 200.0;

  await showMenu<String>(
    context: context,
    position: position,
    color: Colors.white,
    constraints: const BoxConstraints(minWidth: menuWidth, maxWidth: menuWidth),
    elevation: 8,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    items: [
        PopupMenuItem<String>(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (innerCtx) => MouseRegion(
              onEnter: (_) => _showBookingSubMenu(
                innerCtx,
                [
                {'title': 'DISPATCH', 'icon': Icons.near_me},
                  if (tabIndex == 0 || tabIndex == 1) {'title': 'FOLLOW ON', 'icon': Icons.sync},
                  if (tabIndex == 0 || tabIndex == 2) {'title': 'FUTURE', 'icon': Icons.timelapse},
                  if (tabIndex == 0) {'title': 'SMS', 'icon': Icons.chat_bubble},
                ],
                item,
                onRefresh: onRefresh,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _menuRow(Icons.local_shipping, 'DISPATCH'),
              ),
            ),
          ),
        ),
      PopupMenuItem<String>(
        padding: EdgeInsets.zero,
        child: Builder(
          builder: (innerCtx) => MouseRegion(
            onEnter: (_) => _showBookingSubMenu(
              innerCtx,
              [
                if (tabIndex == 1 || tabIndex == 2) {'title': 'COMPLETE', 'icon': Icons.task_alt},
                {'title': 'COPY', 'icon': Icons.copy},
                {'title': 'AUDIT REPORT', 'icon': Icons.description},
                {'title': 'UPDATE', 'icon': Icons.update},
                {'title': 'CANCEL', 'icon': Icons.block},
                if (tabIndex == 1 || tabIndex == 2){'title': 'ALLOCATE', 'icon': Icons.manage_accounts},
                if (tabIndex == 0)
                  {'title': 'RECOVER', 'icon': Icons.settings_backup_restore},
              ],
              item,
              onRefresh: onRefresh,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _menuRow(Icons.build_circle_outlined, 'ACTIONS'),
            ),
          ),
        ),
      ),
      if (tabIndex != 0)
        PopupMenuItem<String>(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (innerCtx) => MouseRegion(
              onEnter: (_) => _showBookingSubMenu(
                innerCtx,
                [
                  {'title': 'EMAIL', 'icon': Icons.email},
                  {'title': 'SMS', 'icon': Icons.sms},
                ],
                item,
                onRefresh: onRefresh,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _menuRow(Icons.share, 'SEND'),
              ),
            ),
          ),
        ),
    ],
  );
  _hideBookingSubMenu();
}

void _showBookingSubMenu(
    BuildContext itemContext,
    List<Map<String, dynamic>> subItems,
    dynamic item, {
      VoidCallback? onRefresh,
    }) {
  _hideBookingSubMenu();
  final renderObj = itemContext.findRenderObject();
  if (renderObj is! RenderBox) return;
  final offset = renderObj.localToGlobal(Offset.zero);
  final size = renderObj.size;
  final screenW = MediaQuery.of(itemContext).size.width;
  final screenH = MediaQuery.of(itemContext).size.height;
  const double subMenuWidth = 200.0;
  final double subMenuHeight = (subItems.length * 38.0) + 12.0;

  double xPos = offset.dx + size.width - 5;
  if (xPos + subMenuWidth > screenW) xPos = offset.dx - subMenuWidth + 5;
  double yPos = offset.dy - 5;
  if (yPos + subMenuHeight > screenH) {
    yPos = (offset.dy + size.height) - subMenuHeight + 5;
  }

  _bookingSubMenuEntry = OverlayEntry(
    builder: (_) => Positioned(
      left: xPos,
      top: yPos,
      child: MouseRegion(
        onExit: (_) => _hideBookingSubMenu(),
        child: Material(
          elevation: 10,
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
          child: Container(
            width: subMenuWidth,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
              color: Colors.white,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: subItems
                  .map(
                    (sub) => InkWell(
                  onTap: () {
                    _hideBookingSubMenu();
                    Navigator.pop(itemContext);
                    _handleBookingMenuAction(
                      itemContext,
                      sub['title'] as String,
                      item,
                      onRefresh: onRefresh,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Icon(sub['icon'] as IconData,
                            size: 18, color: Colors.blueGrey.shade800),
                        const SizedBox(width: 12),
                        Text(
                          sub['title'] as String,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
          ),
        ),
      ),
    ),
  );

  Overlay.maybeOf(itemContext)?.insert(_bookingSubMenuEntry!);
}

void _handleBookingMenuAction(
    BuildContext context,
    String title,
    dynamic item, {
      VoidCallback? onRefresh,
    }) {
  if (title == 'DISPATCH') {
    showDialog(
      context: context,
      builder: (_) => DispatchBooking(bookingItem: item),
    ).then((_) => onRefresh?.call());
  } else if (title == 'FUTURE') {
    showFutureBookingAlert(item);
  } else if (title == 'FOLLOW ON') {
    showDialog(
      context: context,
      builder: (_) => DispatchFobAlert(bookingItem: item),
    ).then((_) => onRefresh?.call());
  } else if (title == 'COMPLETE') {
    showDialog(
      context: context,
      builder: (_) => CompleteBookingAlert(bookingId: item.id, bookingItem: item),
    ).then((_) => onRefresh?.call());
  } else if (title == 'CANCEL') {
    showDialog(
      context: context,
      builder: (_) =>
          CancelBookingRequest(bookingId: item.id, bookingItem: item),
    ).then((_) => onRefresh?.call());
  } else if (title == 'EDIT FARE') {
    showDialog(
      context: context,
      builder: (_) => EditBookingFare(bookingId: item.id, bookingItem: item),
    ).then((_) => onRefresh?.call());
  } else if (title == 'RECOVER') {
    final dash = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : Get.put(DashboardController());
    Future.value(dash.recoverBooking(item.id)).then((_) => onRefresh?.call());
  } else if (title == 'UPDATE') {
    openEditBookingTab(item.id);
  } else if (title == 'AUDIT REPORT') {
    final int? bookingId = int.tryParse(item.id?.toString() ?? '');
    if (bookingId == null) return;
    if (kIsWeb) {
      openInNewWindow(
        '${Uri.base.origin}/#${Routes.bookingAuditReport}?booking_id=$bookingId',
        width: 1300,
        height: 860,
      );
    } else {
      Get.toNamed('${Routes.bookingAuditReport}?booking_id=$bookingId');
    }
  } else if (title == 'UPDATE') {
    openEditBookingTab(item.id);
  } else if (title == 'ALLOCATE') {
    showDialog(
      context: context,
      builder: (_) => AllocateDriverAlert(bookingItem: item),
    ).then((_) => onRefresh?.call());
  }
  // else if (title == 'SMS') {
  //   showDialog(context: context,
  //       builder: (_) => SmsDispatchAlert(),
  //   ).then((_) => onRefresh?.call());
  // }
  // else if (title == 'SMS') {
  //   showDialog(
  //     context: context,
  //     builder: (_) => SendMessageAlert(),
  //   ).then((_) => onRefresh?.call());
  // } else if (title == 'EMAIL') {
  //   showDialog(
  //     context: context,
  //     builder: (_) => SendEmailAlert(),
  //   ).then((_) => onRefresh?.call());
  // }
}

Widget _menuRow(IconData icon, String title) {
  return SizedBox(
    height: 40,
    child: Row(
      children: [
        Icon(icon, size: 18, color: Colors.blueGrey.shade800),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black),
          ),
        ),
        const Icon(Icons.arrow_right, size: 20, color: Colors.grey),
      ],
    ),
  );
}