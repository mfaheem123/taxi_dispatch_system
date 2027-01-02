import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/view/dashboard_view/dashboard/row_button_widget_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'dart:html' as html;
import '../../../routes/app_pages.dart';
import '../booking_form_scope.dart';
import '../Controller/dashboard_controller.dart';
import '../utils/booking_routes_window.dart';
import '../widgets/view_drivers_map.dart';

class MapViewWidget extends StatefulWidget {
  MapViewWidget({super.key, this.createBooking = false});
  final bool createBooking;

  @override
  State<MapViewWidget> createState() => _MapViewWidgetState();
}

class _MapViewWidgetState extends State<MapViewWidget> {
  /// The form this map belongs to.
  ///
  /// Resolved from [BookingFormScope] rather than with a bare
  /// `Get.find<DashboardController>()`: the edit screen runs on its own tagged
  /// instance, and a map that went on reading the dashboard's would plot the
  /// dashboard's route under the edit screen's addresses. Off the edit screen
  /// there is no scope and the fallback returns exactly the instance this used
  /// to find, so every other call site is unchanged.
  ///
  /// didChangeDependencies, not initState: the lookup needs an InheritedWidget
  /// ancestor, and initState runs before the element can depend on one.
  late final DashboardController controller;
  bool _controllerResolved = false;

  /// This map's own camera controller. A MapController can drive only one
  /// FlutterMap: the create-booking form is pushed over the dashboard, whose
  /// map stays mounted underneath, and both used to share
  /// `controller.mapController` — a camera change from one map then rebuilt
  /// the other mid-build ("setState() or markNeedsBuild() called during
  /// build" from MapInteractiveViewer). Each map now owns one and lends it to
  /// the controller while it is the newest map on screen.
  final MapController _ownMap = MapController();

  @override
  void dispose() {
    if (_controllerResolved) controller.detachMap(_ownMap);
    _ownMap.dispose();
    super.dispose();
  }
  final List<Polygon> zonePolygons = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controllerResolved) return;
    _controllerResolved = true;
    controller = BookingFormScope.of(context);
    // Make this map the one the controller's camera calls (route fit, zoom)
    // drive, until it is disposed — see [_ownMap].
    controller.attachMap(_ownMap);
    poligonFun();
    if (controller.seeZoneOnMapModel == null) {
      methodHit();
    }
    if (controller.selectedTab.value != "MAPS" && controller.zonePlotModel == null) {
      controller.fetchZonePlot();
      // print("ON Commit plot");
    }
  }

  Future<void> methodHit() async {
    await controller.seeZoneOnMapp();
    poligonFun();
  }

  Future<void> poligonFun() async {
    zonePolygons.clear();
    final zones = controller.seeZoneOnMapModel?.zones ?? [];
    for (var zone in zones) {
      if (zone.vertices != null && zone.vertices!.isNotEmpty) {
        zonePolygons.add(
          Polygon(
            points: zone.vertices!
                .map((v) => LatLng(v.latitude!, v.longitude!))
                .toList(),
            color: DynamicColors.primaryClr.withOpacity(0.2),
            borderColor: DynamicColors.primaryClr,
            borderStrokeWidth: 3.0,
            label: zone.name ?? '',
          ),
        );
      }
    }
    if (mounted) setState(() {});
  }

  Widget _buildZonePlotView(DashboardController controller) {
    if (controller.zonePlotLoader.value) {
      return const Center(child: CircularProgressIndicator());
    }


    final zones = controller.zonePlotModel?.zones ?? [];
    if (zones.isEmpty) {
      return const Center(
        child: Text(
          "No Zone Plot Data Available",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.only(top: 48, left: 10, right: 10, bottom: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: zones.map((zoneItem) {
              final drivers = zoneItem.drivers ?? [];
              return Container(
                width: 95,
                margin: const EdgeInsets.only(right: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Zone Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        zoneItem.zone ?? '',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Drivers in this Zone
                    if (drivers.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          "-",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      )
                    else
                      ...drivers.map((driver) {
                        final displayTxt = (driver.callsign != null && driver.callsign!.trim().isNotEmpty)
                            ? driver.callsign!
                            : ((driver.name != null && driver.name!.trim().isNotEmpty)
                                ? driver.name!
                                : (driver.vehicleNo ?? driver.id?.toString() ?? ''));
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                          decoration: BoxDecoration(
                            color: DynamicColors.primaryClr.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            displayTxt,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: DynamicColors.primaryClr,
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DashboardController>(
      // The same instance the field above resolved: null on the dashboard (the 
      // permanent controller), the edit screen's own tag underneath it.
      tag: controller.formTag,
      builder: (controller) {
        final List<LatLng> polylinePoints = controller.polylinePoints.isNotEmpty
            ? controller.polylinePointsCoordinate
            : [LatLng(51.2709722, 0.1893883)];

        final bool showRoutesIcon = controller.pickupController.text.trim().isNotEmpty &&
            controller.dropOffController.text.trim().isNotEmpty;

        final bool isMapTab = controller.selectedTab.value == "MAPS";

        return Container(
          decoration: BoxDecoration(
            color: DynamicColors.lightBlueBg,
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // ── MAP / ZONE PLOT VIEW ──
              Positioned.fill(
                child: isMapTab
                    ? ClipRRect(
                        child: FlutterMap(
                          mapController: _ownMap,
                          options: MapOptions(
                            initialCenter: polylinePoints.isEmpty ? LatLng(51.2709722, 0.1893883) : polylinePoints.first,
                            initialZoom: 13.0 + controller.mapZoomBoost,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.all,
                              enableMultiFingerGestureRace: true,
                            ),
                            onMapReady: () {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                if (controller.mapFocusPoints.isNotEmpty) {
                                  controller.focusMapOnJourney();
                                } else if (polylinePoints.length >= 2) {
                                  controller.focusMapOnJourney(
                                    points: polylinePoints,
                                  );
                                }
                              });
                            },
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.dashboard_new1',
                              errorTileCallback: (tile, error, _) => debugPrint(
                                'TILE FAILED ${tile.coordinates}: $error',
                              ),
                            ),
                            if (polylinePoints.length > 1)
                              PolylineLayer(
                                polylines: [
                                  Polyline(
                                    points: polylinePoints,
                                    color: Colors.blue,
                                    strokeWidth: 4.0,
                                  ),
                                ],
                              ),
                            PolygonLayer(polygons: zonePolygons),
                            MarkerLayer(markers: controller.markers),
                          ],
                        ),
                      )
                    : _buildZonePlotView(controller),
              ),

              // ── TAB TOGGLE (MAPS / PLOT) ──
              if (!widget.createBooking)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: DynamicColors.secondaryClr),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: RowButtonWidgetMap(
                                onTap: () {
                                  controller.selectedTab.value = "MAPS";
                                  controller.update();
                                },
                                color: controller.selectedTab.value == "MAPS"
                                    ? DynamicColors.primaryClr
                                    : DynamicColors.secondaryClr,
                                textClr: controller.selectedTab.value == "MAPS"
                                    ? DynamicColors.secondaryClr
                                    : DynamicColors.primaryClr,
                              ),
                            ),
                            Expanded(
                              child: RowButtonWidgetMap(
                                onTap: () {
                                  controller.selectedTab.value = "PLOT";
                                  controller.fetchZonePlot();

                                  controller.update();
                                },
                                color: controller.selectedTab.value != "MAPS"
                                    ? DynamicColors.primaryClr
                                    : DynamicColors.secondaryClr,
                                text: "PLOT",
                                textClr: controller.selectedTab.value != "MAPS"
                                    ? DynamicColors.secondaryClr
                                    : DynamicColors.primaryClr,
                              ),
                            ),
                          ],
                        ),
                        if (isMapTab)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Container(
                                  color: DynamicColors.whiteClr,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10.0,
                                    horizontal: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                          "${controller.totalDistance.value} miles"),
                                      Text(controller.totalTimeDuration.value),
                                    ],
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  final journey =
                                      controller.polylinePoints.isNotEmpty
                                          ? controller.polylinePointsCoordinate
                                          : const <LatLng>[];
                                  if (controller.mapFocusPoints.isNotEmpty) {
                                    controller.focusMapOnJourney();
                                  } else if (journey.length >= 2) {
                                    controller.focusMapOnJourney(points: journey);
                                  } else {
                                    _ownMap.move(
                                      LatLng(51.2709722, 0.1893883),
                                      13.0 + controller.mapZoomBoost,
                                    );
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                      color: DynamicColors.whiteClr,
                                      borderRadius: BorderRadius.circular(15)),
                                  padding: const EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.refresh,
                                    color: DynamicColors.primaryClr,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),

              // ── OPEN-IN-DIALOG BUTTON ──
              if (isMapTab)
                Positioned(
                  bottom: 7,
                  left: 7,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 20,
                        width: 30,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: DynamicColors.secondaryClr,
                          border: Border.all(
                            color: controller.selectedMapButtonIndex == 0
                                ? DynamicColors.primaryClr
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.crop_square_outlined),
                          onPressed: () {
                            final newTabUrl = Uri.base.origin + '/#' + Routes.viewDriversMap;
                            html.window.open(newTabUrl, '_blank');
                          },
                        ),
                      ),
                      if (showRoutesIcon) ...[
                        const SizedBox(width: 6),
                        Container(
                          height: 20,
                          width: 26,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: DynamicColors.secondaryClr,
                          ),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: Icon(Icons.account_tree_outlined, size: 15, color: DynamicColors.primaryClr),
                            onPressed: () {
                              final pickupItem = controller.polyLineMarkerInfo.firstWhereOrNull(
                                (e) => e.markerType == "PICKUP LOCATION" || e.markerType == "Create Booking PICKUP",
                              );
                              final dropItem = controller.polyLineMarkerInfo.firstWhereOrNull(
                                (e) => e.markerType == "DROP LOCATION" || e.markerType == "Create Booking DROP LOCATION",
                              );
                              if (pickupItem == null || dropItem == null) return;

                              openBookingRoutesWindow(
                                controller: controller,
                                pickup: LatLng(pickupItem.lat, pickupItem.lng),
                                dropoff: LatLng(dropItem.lat, dropItem.lng),
                                pickupAddress: controller.pickupController.text,
                                dropoffAddress: controller.dropOffController.text,
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              /// ZOOM BUTTONS ON MAP
              if (isMapTab)
                Positioned(
                  right: 15,
                  bottom: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: controller.selectedMapButtonIndex == 1
                                ? DynamicColors.primaryClr
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: FloatingActionButton.small(
                            heroTag: "zoom_in_btn",
                            backgroundColor: Colors.white,
                            onPressed: () {
                              controller.updateZoom(true);
                            },
                            child: const Icon(Icons.add, color: Colors.black87, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: controller.selectedMapButtonIndex == 2
                                ? DynamicColors.primaryClr
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: FloatingActionButton.small(
                            heroTag: "zoom_out_btn",
                            backgroundColor: Colors.white,
                            onPressed: () {
                              controller.updateZoom(false);
                            },
                            child: const Icon(Icons.remove, color: Colors.black87, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: controller.selectedMapButtonIndex == 3
                                ? DynamicColors.primaryClr
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: SizedBox(
                          height: 30,
                          width: 30,
                          child: FloatingActionButton.small(
                            backgroundColor: Colors.black26,
                            onPressed: () {
                              if (controller.mapFocusPoints.isNotEmpty) {
                                controller.focusMapOnJourney();
                              } else {
                                controller.mapController.move(
                                  polylinePoints.first,
                                  13.0 + controller.mapZoomBoost,
                                );
                              }
                            },
                            child: const Icon(Icons.center_focus_strong, color: Colors.black87, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
