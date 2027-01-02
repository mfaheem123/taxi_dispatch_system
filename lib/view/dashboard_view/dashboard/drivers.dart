import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/component/images.dart';
import 'package:dashboard_new1/component/customButton.dart';
import 'package:dashboard_new1/view/dashboard_view/dashboard/row_button_widget_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/test_icons.dart';

import '../../../alert/child_seats_alert.dart';
import '../../../alert/send_email_alert.dart';
import '../../../alert/sinbin_driver_alert.dart';
import '../../../component/marker_class.dart';
import '../../../component/networks/api.dart';
import '../../../component/short_text.dart';
import '../../../component/textStyle.dart';
import '../../../component/time_duration_method.dart';
import '../Controller/dashboard_controller.dart';
import '../../../routes/app_pages.dart';
import '../../../utils/open_new_tab_web.dart';
import 'package:flutter_map/flutter_map.dart';

import '../models/account_darshboard_model.dart';
import '../models/dashboard_model.dart';
import '../models/tracking_drivers_model.dart';
import 'busy_driver_right_click_menu.dart';
import 'defult_dashboard_view.dart';

class DriversView extends StatefulWidget {
  const DriversView({super.key});

  @override
  State<DriversView> createState() => _DriversViewState();
}

class _DriversViewState extends State<DriversView> with TickerProviderStateMixin {
  // Shared with the booking form's Home/SAVE button. When the user Tabs off
  // that button it calls `controller.driverPanelFocusNode.requestFocus()`,
  // which hands focus to this panel's RawKeyboardListener below so the driver
  // header icons / list become keyboard-active.
  final DashboardController _driverController = Get.find<DashboardController>();

  late final AnimationController _resetController = AnimationController(
    duration: const Duration(milliseconds: 800),
    vsync: this,
  );

  late final AnimationController _refreshController = AnimationController(
    duration: const Duration(milliseconds: 800),
    vsync: this,
  );

  @override
  void dispose() {
    _resetController.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  // Header icons list
  final List<IconData> headerIcons = [
    Icons.settings_backup_restore,   // restr
    Icons.sync,   // refresh
    Icons.person_off,  // untruck
    Icons.forward_to_inbox,  // email
    Icons.forum_rounded,   // sms
    Icons.dataset_linked_rounded       // subsidiary
  ];

  final List<String> headerTooltips = [
    "RESET",
    "REFRESH",
    "UNTRACK",
    "SEND EMAIL",
    "SEND SMS",
    "SUBSIDIARY",
  ];

  int selectedHeaderIndex = 0; // upar icons ke liye
  bool isHeaderMode =
  true; // true = header select ho raha hai, false = driver list

  RxBool showSubsidairy = false.obs;

  @override
  void initState() {
    super.initState();
    // Do NOT auto-grab focus here — otherwise the driver panel would steal
    // focus from the booking form on load. Focus arrives only when the user
    // Tabs off the Home/SAVE button (see driverPanelFocusNode handoff).
  }

  // driverPanelFocusNode is owned/disposed by DashboardController, so it is
  // deliberately not disposed here.

  /// Single source of truth for what each header icon does, keyed by its index
  /// in [headerIcons]. Called both from the icon's onTap (mouse) and from the
  /// keyboard Enter handler (so keyboard navigation activates the same action
  /// "group number wise").
  // void _activateHeaderIcon(BuildContext context, int index) {
  //   switch (index) {
  //     case 0: // reset_tv_outlined
  //       debugPrint("Header action: RESET");
  //       _driverController.getAllOnlineDrivers(clearExisting: true);
  //       break;
  //     case 1: // refresh
  //       debugPrint("Header action: REFRESH");
  //       _driverController.getAllOnlineDrivers(clearExisting: true);
  //       BotToast.showText(text: "Driver Refreshed");
  //       break;
  //     case 2: // visibility_off_sharp
  //     _driverController.focusMapOnJourney();
  //       debugPrint("Header action: HIDE/SHOW");
  //       break;
  //     case 3: // mail
  //       showDialog(
  //         context: context,
  //         builder: (_) => SendEmailAlert(),
  //
  //       );
  //
  //       break;
  //     case 4: // send
  //       showDialog(
  //         context: context,
  //         builder: (_) => SendMessageAlert(),
  //       );
  //       break;
  //     case 5: // share  -> subsidiary filter ON/OFF
  //       showSubsidairy.value = !showSubsidairy.value;
  //       // ON: selected subsidiary ke drivers, OFF: sab login drivers
  //       _driverController.setDriverSubsidiaryFilter(showSubsidairy.value);
  //       debugPrint("Header action: SHARE (subsidiary filter: ${showSubsidairy.value})");
  //       break;
  //
  //     default:
  //       debugPrint("Header action: no handler for index $index");
  //   }
  // }
  void _activateHeaderIcon(BuildContext context, int index) async {
    switch (index) {
      case 0: // reset_tv_outlined
        debugPrint("Header action: RESET");
        _resetController.forward(from: 0.0);
        showSubsidairy.value = false;
        _driverController.setDriverSubsidiaryFilter(false);
        _driverController.selectedDriverIndex = 0;
        await _driverController.getAllOnlineDrivers(clearExisting: true);
        BotToast.showText(text: "Driver Reset");
        break;
      case 1: // refresh
        debugPrint("Header action: REFRESH");
        _refreshController.forward(from: 0.0);
        await _driverController.getAllOnlineDrivers(clearExisting: true);
        // BotToast.showText(text: "Driver Refreshed");
        break;
      case 2: // visibility_off_sharp
        _driverController.focusMapOnJourney();
        debugPrint("Header action: HIDE/SHOW");
        break;
      case 3: // mail
        showDialog(
          context: context,
          builder: (_) => SendEmailAlert(),
        );
        break;
      case 4: // send
        showDialog(
          context: context,
          builder: (_) => SendMessageAlert(),
        );
        break;
      case 5: // share -> subsidiary filter ON/OFF
        showSubsidairy.value = !showSubsidairy.value;
        // ON: selected subsidiary ke drivers, OFF: sab login drivers
        _driverController.setDriverSubsidiaryFilter(showSubsidairy.value);
        debugPrint("Header action: SHARE (subsidiary filter: ${showSubsidairy.value})");
        break;

      default:
        debugPrint("Header action: no handler for index $index");
    }
  }
  /// Number of map buttons the Tab sequence steps through (in order):
  /// 0 = open-in-new-tab, 1 = zoom-in, 2 = zoom-out, 3 = camera recenter.
  /// These live in the sibling MapViewWidget; the driver panel drives the
  /// "virtual" selection via controller.selectedMapButtonIndex.
  static const int _mapButtonCount = 4;

  /// Single source of truth for what each map button does, keyed by its Tab
  /// index. Mirrors the onPressed handlers in map_view_widget.dart so keyboard
  /// Enter fires the exact same action as a mouse click.
  void _activateMapButton(int index) {
    switch (index) {
      case 0: // open map in new browser tab — same as map_view_widget.dart:472
        openInNewTab(Uri.base.origin + '/#' + Routes.viewDriversMap);
        break;
      case 1: // zoom in
        _driverController.updateZoom(true);
        break;
      case 2: // zoom out
        _driverController.updateZoom(false);
        break;
      case 3: // recenter camera — mirror map_view_widget.dart:524-527
        final pts = _driverController.polylinePoints.isNotEmpty
            ? _driverController.polylinePointsCoordinate
            : <LatLng>[LatLng(51.2709722, 0.1893883)];
        _driverController.mapController.move(pts.first, 13.0);
        break;
      default:
        debugPrint("Map button action: no handler for index $index");
    }
  }

  String statusCarImage(String status) {
    switch (status) {
      case "Accepted":
        return "assets/orange.svg";   // Orange Car

      case "Arrived":
        return "assets/bg-secondary.svg";   // Yellow Car

      case "On Route":
        return "assets/bg-danger.svg";     // Black Car

      case "STC":
        return "assets/stc_icon.svg";        // Blue Car

      case "POB":
        return "assets/yellow.svg";

      case "On Break":
        return "assets/amber.svg";        // Blue Car

      case "SinBin":
        return "assets/bg-dark.svg";        // Blue Car

      default:
        return "assets/bg-green.svg";
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return GetBuilder<DashboardController>(
      builder: (controller) {
        // Number of drivers currently shown in the list (used to cap arrow
        // navigation so every driver — not just the first few — is reachable).
        final int driverCount = controller.driverSelectionTab.value !=
            "activeDriver"
            ? controller.busyDriversList.length
            : controller.onlineDriversList.length;

        return Focus(
          focusNode: _driverController.driverPanelFocusNode,
          // Leaving the panel (mouse click elsewhere, a createBooking map
          // dialog, etc.) clears the map buttons' virtual highlight so a stale
          // ring isn't left drawn on the sibling MapViewWidget.
          onFocusChange: (hasFocus) {
            if (!hasFocus && controller.selectedMapButtonIndex >= 0) {
              controller.selectedMapButtonIndex = -1;
              controller.update();
            }
          },
          // Use onKeyEvent (not RawKeyboardListener) and return
          // KeyEventResult.handled so Tab / arrow / Enter are CONSUMED here.
          // RawKeyboardListener never consumed them, so each arrow press also
          // triggered Flutter's directional focus traversal and moved focus
          // out of this panel — which is why only the first index ever stayed
          // selected. Consuming the keys keeps focus on the panel.
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            shortCutKeyValue.value = "driverIconSelect";

            if (event.logicalKey == LogicalKeyboardKey.tab) {
              // Tab walks a single forward loop; Shift+Tab walks it in reverse:
              //   header icons -> driver list -> map[0..3] -> (wrap) header.
              // "Map mode" is when controller.selectedMapButtonIndex >= 0.
              final bool reverse = HardwareKeyboard.instance.isShiftPressed;
              final int mapIndex = controller.selectedMapButtonIndex;

              if (!reverse) {
                if (mapIndex >= 0) {
                  if (mapIndex < _mapButtonCount - 1) {
                    controller.selectedMapButtonIndex++;
                    controller.update();
                  } else {
                    // Past the last map button: hand focus to the booking table
                    // (its first row's checkbox). If the table isn't present
                    // (iPad / mobile layout hides it) fall back to the old
                    // behaviour of wrapping back to the header icons.
                    // Next stop is the HIDE / SHOW DASHBOARD header button;
                    // it hands on to the table itself.
                    final hideBtn = controller.hideDashboardFocusNode;
                    final bool moved;
                    if (hideBtn.context != null) {
                      hideBtn.requestFocus();
                      moved = true;
                    } else {
                      moved = controller.focusFirstTableRow?.call() ?? false;
                    }
                    controller.selectedMapButtonIndex = -1;
                    controller.update();
                    if (!moved) {
                      setState(() {
                        isHeaderMode = true;
                        selectedHeaderIndex = 0;
                      });
                    }
                  }
                } else if (isHeaderMode) {
                  setState(() => isHeaderMode = false); // header -> driver list
                } else {
                  // driver list -> first map button
                  controller.selectedMapButtonIndex = 0;
                  controller.update();
                }
              } else {
                if (mapIndex > 0) {
                  controller.selectedMapButtonIndex--;
                  controller.update();
                } else if (mapIndex == 0) {
                  // first map button -> driver list
                  controller.selectedMapButtonIndex = -1;
                  controller.update();
                  setState(() => isHeaderMode = false);
                } else if (!isHeaderMode) {
                  setState(() => isHeaderMode = true); // driver list -> header
                } else {
                  // header -> back to booking form's SAVE [HOME] button
                  final saveBtn = controller.saveButtonFocusNode;
                  if (saveBtn.context != null) {
                    saveBtn.requestFocus();
                  } else {
                    // Fallback when booking form isn't mounted.
                    controller.selectedMapButtonIndex = _mapButtonCount - 1;
                    controller.update();
                  }
                }
              }
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
                event.logicalKey == LogicalKeyboardKey.arrowDown) {
              if (controller.selectedMapButtonIndex >= 0) {
                if (controller.selectedMapButtonIndex < _mapButtonCount - 1) {
                  controller.selectedMapButtonIndex++;
                  controller.update();
                }
              } else if (isHeaderMode) {
                if (selectedHeaderIndex < headerIcons.length - 1) {
                  setState(() {
                    selectedHeaderIndex++;
                  });
                }
              } else {
                if (controller.selectedDriverIndex < driverCount - 1) {
                  controller.selectedDriverIndex++;
                  controller.update();
                }
              }
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                event.logicalKey == LogicalKeyboardKey.arrowUp) {
              if (controller.selectedMapButtonIndex >= 0) {
                if (controller.selectedMapButtonIndex > 0) {
                  controller.selectedMapButtonIndex--;
                  controller.update();
                }
              } else if (isHeaderMode) {
                if (selectedHeaderIndex > 0) {
                  setState(() {
                    selectedHeaderIndex--;
                  });
                }
              } else {
                if (controller.selectedDriverIndex > 0) {
                  controller.selectedDriverIndex--;
                  controller.update();
                }
              }
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.enter) {
              if (controller.selectedMapButtonIndex >= 0) {
                // Fire the highlighted map button's action by its index.
                _activateMapButton(controller.selectedMapButtonIndex);
              } else if (isHeaderMode) {
                // Fire the selected header icon's onTap action by its index.
                _activateHeaderIcon(context, selectedHeaderIndex);
              } else {
                debugPrint(
                    "Enter pressed on Driver ${controller.selectedDriverIndex}");
                // driver list action
              }
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: SizedBox(
            width: screenWidth >= 1270 ? screenWidth / 5 : screenWidth / 4.8,
            height: containerFormHeight,
            // height: screenHeight >=940? screenHeight * 0.51: screenHeight * 0.80,
            child: Card(
              color: DynamicColors.lightBlueBg,
              elevation: 4,
              // shape: RoundedRectangleBorder(
              //   borderRadius: BorderRadius.circular(16),
              // ),
              child: Column(
                children: [
                  // ----- Header -----
                  Container(
                    height: 40,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: DynamicColors.secondaryClr,
                      // borderRadius:
                      // const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Driver".toUpperCase(),
                            style: headingText(
                              fontSize: 14,
                              latterSpacing: 1.0,
                              color: DynamicColors.primaryClr,
                            ),
                          ),
                        ),
                        ...headerIcons.asMap().entries.map((entry) {
                          final index = entry.key;
                          final icon = entry.value;
                          final isSelected =
                              isHeaderMode && selectedHeaderIndex == index;

                          return Tooltip(
                            message: headerTooltips[index],
                            child: GestureDetector(
                              onTap: () {
                                // Keep the highlight in sync with mouse taps too,
                                // and reuse the same per-index action as keyboard.
                                setState(() {
                                  isHeaderMode = true;
                                  selectedHeaderIndex = index;
                                });
                                _activateHeaderIcon(context, index);


                                debugPrint("Clicked on header icon index $index");
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? Colors.blue.shade200
                                      : Colors.transparent,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: Builder(
                                  builder: (context) {
                                    Widget iconWidget = Icon(
                                      icon,
                                      size: 18,
                                      color: DynamicColors.primaryClr,
                                    );

                                    if (index == 0) {
                                      return AnimatedBuilder(
                                        animation: _resetController,
                                        builder: (context, child) {
                                          return Transform.rotate(
                                            angle: _resetController.value * 2.0 * 3.1415926535,
                                            child: child,
                                          );
                                        },
                                        child: iconWidget,
                                      );
                                    }

                                    if (index == 1) {
                                      return AnimatedBuilder(
                                        animation: _refreshController,
                                        builder: (context, child) {
                                          return Transform.rotate(
                                            angle: _refreshController.value * 2.0 * 3.1415926535,
                                            child: child,
                                          );
                                        },
                                        child: iconWidget,
                                      );
                                    }
                                    return iconWidget;
                                  },
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Obx(
                        ()=> Visibility(
                      visible: showSubsidairy.value,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: DynamicColors.primaryClr, width: 1.2),
                        ),
                        child: DropdownButtonFormField<DashboardSubsidiaryObject>(
                          isExpanded: true, // Use true here so text reaches the icon and then clips
                          decoration: const InputDecoration(
                            /*border: OutlineInputBorder(),
                             isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 2),
                            */
                            // Remove the internal border since you have a Container border
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                          ),
                          // 3. You can also customize the icon to remove its default side padding
                          icon: const Icon(Icons.arrow_drop_down, size: 20),

                          padding: EdgeInsets.zero,

                          value: controller.driverFilterSubsidiary,
                          items: controller.dashboardAllData?.subsidiaries?.map((account) {
                            return DropdownMenuItem<DashboardSubsidiaryObject>(
                              value: account,
                              child: Text(
                                account.name ?? "",
                                style: mozillaTextRegularText(fontSize: 12, color: DynamicColors.textClr),
                              ),
                            );
                          }).toList() ?? [],
                          onTap: () => controller.dropDownShow.value = false,
                          onChanged: (v) {
                            controller.setDriverSubsidiaryFilter(true, subsidiary: v);
                          },
                          // onTap: () => controller.dropDownShow.value = false,
                          // onChanged: (v) {
                          //   controller.selectSubsidiariesValue = v;
                          //   controller.onSubsidiaryChanged(v?.id);
                          //   controller.update();
                          // },
                        ),
                      ),
                    ),
                  ),
                  // ----- Tabs -----
                  Container(
                    // width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: DynamicColors.secondaryClr),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              controller.driverSelectionTab.value =
                              "activeDriver";
                              controller.update();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              color: controller.driverSelectionTab.value ==
                                  "activeDriver"
                                  ? DynamicColors.primaryClr
                                  : DynamicColors.secondaryClr,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                      radius: 6,
                                      backgroundColor: DynamicColors.greenClr),
                                  const SizedBox(width: 6),
                                  // NAME HADER
                                  Text(
                                    "AVAILABLE",
                                    style: mozillaTextRegularText(
                                      fontSize: 13,
                                      color:
                                      controller.driverSelectionTab.value ==
                                          "activeDriver"
                                          ? DynamicColors.whiteClr
                                          : DynamicColors.primaryClr,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "${controller.onlineDriversList.length}",
                                    style: mozillaTextRegularText(
                                      fontSize: 10,
                                      color:
                                      controller.driverSelectionTab.value ==
                                          "activeDriver"
                                          ? DynamicColors.whiteClr
                                          : DynamicColors.primaryClr,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              controller.driverSelectionTab.value =
                              "offlineDriver";
                              controller.update();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              color: controller.driverSelectionTab.value !=
                                  "activeDriver"
                                  ? DynamicColors.primaryClr
                                  : DynamicColors.secondaryClr,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                      radius: 6,
                                      backgroundColor: DynamicColors.redClr),
                                  const SizedBox(width: 6),
                                  Text(
                                    "BUSY",
                                    style: mozillaTextRegularText(
                                      fontSize: 13,
                                      color:
                                      controller.driverSelectionTab.value !=
                                          "activeDriver"
                                          ? DynamicColors.whiteClr
                                          : DynamicColors.primaryClr,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "${controller.busyDriversList.length}",
                                    style: mozillaTextRegularText(
                                      fontSize: 10,
                                      color:
                                      controller.driverSelectionTab.value !=
                                          "activeDriver"
                                          ? DynamicColors.whiteClr
                                          : DynamicColors.primaryClr,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ----- Driver List -----
                  Expanded(
                    child: Obx(
                          () => ListView.builder(
                        itemCount: controller.driverSelectionTab.value !=
                            "activeDriver"
                            ? controller.busyDriversList.length
                            : controller.onlineDriversList.length,
                        padding: EdgeInsets.zero,
                        // padding: const EdgeInsets.symmetric(vertical: 8),
                        itemBuilder: (context, index) {


                          final driver = controller.driverSelectionTab.value !=
                              "activeDriver"
                              ? controller.busyDriversList[index]
                              : controller.onlineDriversList[index];


                          String timeOnline = "";


                          if (driver.lastLoginAt != null) {
                            timeOnline = formatDurationss(
                              DateTime.now().difference(driver.lastLoginAt!),
                            );
                          }

                          final bool isDriverSelected =
                              !isHeaderMode &&
                                  controller.selectedMapButtonIndex < 0 &&
                                  controller.selectedDriverIndex == index;

                          return GestureDetector(

                            // 1. LEFT CLICK (Normal Tap) -> Info Popup Details Show Karega
                            onTapDown: (TapDownDetails details) {
                              _showDriverInfoCard(context, details.globalPosition, driver);
                            },
                            onSecondaryTapDown: (details) {
                              if (controller.driverSelectionTab.value ==
                                  "activeDriver") {
                                _showContextMenu(
                                    context, details.globalPosition, driver,
                                    index: index);
                              } else {
                                showContextMenuOnBusyDriver(
                                    context, details.globalPosition,
                                    driver: driver, index: index);
                              }
                            },
                            child: Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide.none,
                              ),
                              color: isDriverSelected
                                  ? DynamicColors.secondaryClr
                                  : Colors.white,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 1.0),
                                child: Row(
                                  children: [
                                    // Driver Name
                                    Expanded(
                                      flex: 3,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                                        decoration: BoxDecoration(
                                          color:
                                          driver.bookingStatus == "Accepted" ? const Color(0xFFFF7900) : // Orange
                                          driver.bookingStatus == "Arrived" ? const Color(0xFFBF40BF) : // Purple
                                          driver.bookingStatus == "POB" ? const Color(0xFFFF0000) : // Yellow
                                          driver.bookingStatus == "On Route" ? const Color(0xFFFF0000) : // Red
                                          driver.bookingStatus == "STC" ? const Color(0xFF0000FF) : // Blue
                                          driver.driverStatus == "On Break" ? const Color(0xFFB38600) : // Amber
                                          driver.driverStatus == "SinBin" ? const Color(0xFF252525) : // Black
                                          Colors.green,
                                          border: isDriverSelected
                                              ? Border.all(
                                            color: DynamicColors.primaryClr,
                                            width: 2,
                                          )
                                              : null,
                                          borderRadius: const BorderRadius.all(Radius.circular(4)),
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              (driver.username ?? "").maxLength(6).toUpperCase(),
                                              style: mozillaTextRegularText(
                                                  fontSize: 10,
                                                  color: DynamicColors.whiteClr,
                                                  fontWeight: FontWeight.bold),
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                            SizedBox(height: 1),
                                            // const Divider(height: 1, thickness: 0.5),
                                            SizedBox(height: 2),

                                            // Vehicle Type
                                            Text(
                                              (driver.vehicleType ?? "").maxLength(6).toUpperCase(),
                                              style: mozillaTextRegularText(fontSize: 10,   color: DynamicColors.whiteClr,),

                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),

                                    //  Zone
                                    Expanded(
                                      flex: 3,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                                        decoration: BoxDecoration(
                                          color: DynamicColors.secondaryClr,
                                          borderRadius: const BorderRadius.all(Radius.circular(4)),
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              (driver.zone ?? "-").maxLength(6),
                                              style: mozillaTextRegularText(
                                                  fontSize: 10,
                                                  color: DynamicColors.primaryClr,
                                                  fontWeight: FontWeight.bold),
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                            SizedBox(height: 1,),

                                            // const Divider(height: 1, thickness: 0.5),
                                            SizedBox(height: 2),

                                            //  Online Time
                                            Text(
                                              timeOnline,
                                              style: mozillaTextRegularText(fontSize: 10),
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    //  Share Icon
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () {},
                                      icon: const Icon(
                                        Icons.mobile_screen_share,
                                        size: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 4),

                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  void _showDriverInfoCard(
      BuildContext context, Offset offset, DashboardDriverObject? driver) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent, // Background dim nahi hoga
      builder: (BuildContext context) {
        return Stack(
          children: [
            Positioned(
              left: offset.dx - 220, // Cursor position se thoda left shift karne ke liye
              top: offset.dy - 50,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 210,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row with Close Icon
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.android, size: 16, color: Colors.green),
                              const SizedBox(width: 4),
                              Text(
                                "USR - ${driver?.username ?? ''}",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            child: const Icon(Icons.close, size: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                      const Divider(height: 12),

                      // Driver Info Details
                      _infoRow("NAME", driver?.username ?? "GEORGE HAMPTON"),
                      _infoRow("VEHICLE NO", driver?.vehicleNo  ?? "KKR 123"),
                      _infoRow("MAKE", driver?.make ??"TOYOTA"),
                      _infoRow("MODEL", driver?.model ?? "PRIUS"),
                      _infoRow("COLOR", driver?.color ??"GREY"),
                      _infoRow("LAST ACTIVITY", driver?.lastLoginAt.toString() ??"04-09-26 10:36"),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

// Helper Widget for Info Rows
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 11, color: Colors.black),
          children: [
            TextSpan(
              text: "$label - ",
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
  void _showContextMenu(
      BuildContext context, Offset offset, DashboardDriverObject? driver,

      {index}) async {
    double left = offset.dx;
    double top = offset.dy;

    final bool isOnBreak = driver?.driverStatus == "On Break";

    await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(left, top, left, top),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      items: [
        PopupMenuItem(
          value: 1,
          height: 30,
          child: Text("TRACK",
            style:
            mozillaTextRegularText(fontSize: 13),
          ),
        ),
        PopupMenuItem(
          value: 2,
          height: 30,
          child: Text("SINBIN",
            style:
            mozillaTextRegularText(fontSize: 13),
          ),
        ),
        PopupMenuItem(
          value: 3,
          height: 30,
          child: Text(
            isOnBreak ? "END BREAK" : "FORCE BREAK",
            style:
            mozillaTextRegularText(fontSize: 13),
          ),
        ),
        PopupMenuItem(
          value: 4,
          height: 30,
          child: Text("LOGOUT",
            style:
            mozillaTextRegularText(fontSize: 13),
          ),
        ),
        PopupMenuItem(
          value: 5,
          height: 30,
          child: Text("CALL DRIVER",
            style:
            mozillaTextRegularText(fontSize: 13),
          ),
        ),
      ],
      elevation: 8.0,
    ).then((value) async {
      // Handle the action based on the value selected
      if (value == 1) {
        DashboardController _controller = Get.find();

        print(index);
        // Remove the previous driver tracking marker before assigning a new one
        _controller.markers.removeWhere((m) => m.type == "driverMarker");
        _controller.markers.add(
          CustomMarker(
            withReturnType: "driverMarker",
            child: Stack(
              alignment: Alignment.center,
              children: [
                Images.buildDriverCarIcon(
                  _controller.driverSelectionTab.value ==
                      "activeDriver" ?
                  driver?.driverStatus ??  driver?.bookingStatus:
                  driver?.bookingStatus ?? driver?.driverStatus,
                  width: 70,
                  height: 70,
                ),
                // Image(
                //   image: AssetImage("assets/tracking_car.png"),
                //   width: 70,
                //   height: 70,
                // ),

                Text(
                  "${driver!.username}",
                  style: TextStyle(fontSize: 12, color: Colors.white),
                )
              ],
            ),
            type: "driverMarker",
            point: LatLng(double.parse(driver.latitude!),
                double.parse(driver.longitude!)),
            width: 70,
            height: 70,
          ),
        );

        final target = LatLng(
            double.parse(driver.latitude!), double.parse(driver.longitude!));

        _controller.mapController
            .move(target, 16); // 16 = zoom level (you can adjust)

        debugPrint("Tapped on marker ${driver.latitude}");
        debugPrint("Tapped on marker ${driver.longitude}");
        setState(() {});

        print("Viewing profile of ${driver.username}");
      } else if (value == 2) {
        // print("Assigning task...");
        print("Sinbin selected for ${driver?.username}");
        showDialog(
          context: context,
          builder: (context) => SinbinDriverAlert(driver: driver),
        );
      } else if (value == 3) {
        if (driver?.id == null) return;
        if (isOnBreak) {
          await _driverController.endDriverBreak(driver!.id!);
        } else {
          await _driverController.breakACCEPT(driver!.id!, "Accepted", "enabled");
        }
      } else if (value == 4) {
        if (driver?.id == null) return;
        await _driverController.forceLogoutDriver(driver!.id!);
      }  else if (value == 5) {
        if (context.mounted) {
          showDriverCallExtensionDialog(context, driver: driver);
        }
        debugPrint("CALL DRIVER tapped for busy driver: ${driver?.username}");
      }
    });
  }



}