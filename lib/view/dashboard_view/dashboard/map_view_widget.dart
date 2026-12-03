import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/view/dashboard_view/dashboard/row_button_widget_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'dart:html' as html;
import '../../../routes/app_pages.dart';
import '../../booking_routes_screen.dart';
import '../booking_form_scope.dart';
import '../Controller/dashboard_controller.dart';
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

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DashboardController>(
      // The same instance the field above resolved: null on the dashboard (the 
      // permanent controller), the edit screen's own tag underneath it.
      tag: controller.formTag,
      builder: (controller) {
        final List<LatLng> polylinePoints =  controller.polylinePoints.isNotEmpty
            ? controller.polylinePointsCoordinate
            : [LatLng(51.2709722, 0.1893883)];

        final bool showRoutesIcon = controller.pickupController.text.trim().isNotEmpty &&
            controller.dropOffController.text.trim().isNotEmpty;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // ── MAP ──
              Positioned.fill(
                child: ClipRRect(
                  child: FlutterMap(
                    mapController: _ownMap,
                    options: MapOptions(
                      initialCenter:polylinePoints.isEmpty?LatLng(51.2709722, 0.1893883): polylinePoints.first,
                      // Whichever form owns this map decides how close it
                      // sits; the boost is 0 everywhere except the edit
                      // screen, so the dashboard still opens at 13.
                      initialZoom: 13.0 + controller.mapZoomBoost,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all,
                        enableMultiFingerGestureRace: true,
                      ),
                      onMapReady: () {
                        // Replay whatever the form already framed. Addresses
                        // picked before this map was attached (PLOT tab open,
                        // or a pick landing on the very first frame) asked the
                        // MapController to fit while it had no map, so the fit
                        // has to be re-issued here rather than only on first
                        // load.
                        //
                        // A FRAME LATER, though, not inline. onMapReady runs
                        // inside flutter_map's first frame, by which point the
                        // TileLayer has already worked out which tiles the
                        // INITIAL camera needs. Fitting synchronously moves
                        // the camera out from under that decision without
                        // giving the layer another load pass, so it holds
                        // tiles for a viewport that is no longer on screen and
                        // the map renders as bare grey with only the polyline
                        // and markers on it — until any zoom emits a camera
                        // event and the tiles finally catch up. Deferring to
                        // the post-frame callback makes the fit an ordinary
                        // camera move that the TileLayer observes.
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
                        // No {s}: OSM has deprecated the a/b/c subdomains, and
                        // flutter_map prints a warning about them on every
                        // build. One host is what their tile policy asks for.
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        // Identifies the app to the tile server. Unset,
                        // flutter_map sends "flutter_map (unknown)", which OSM
                        // is entitled to block outright.
                        userAgentPackageName: 'com.example.dashboard_new1',
                        // A tile that fails to load just leaves flutter_map's
                        // grey background behind and says nothing — which looks
                        // exactly like a map that never tried. Say what
                        // happened instead.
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
                ),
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
                                // Reset the map to its first-load framing: fit
                                // the journey if there is one, otherwise return
                                // to the default centre and zoom (same logic as
                                // onMapReady above).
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
                                    borderRadius: BorderRadius.circular(15)
                                ),
                                padding: const EdgeInsets.all(6),
                                child: Icon(Icons.refresh,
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
              Positioned(
                bottom: 7,
                left: 7,
                child:
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 20,
                      width: 30,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: DynamicColors.secondaryClr,
                        // Keyboard-Tab highlight ring (driven from the driver panel).
                        // Always a 2px border so toggling doesn't shift the child.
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
                          // Get.to(ViewDriversMap());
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

                            Get.to(() => BookingRoutesScreen(
                              pickupLatLng: pickupItem != null ? LatLng(pickupItem.lat, pickupItem.lng) : null,
                              dropoffLatLng: dropItem != null ? LatLng(dropItem.lat, dropItem.lng) : null,
                              pickupAddress: controller.pickupController.text,
                              dropoffAddress: controller.dropOffController.text,
                              onRouteSelected: (selectedRoute) {
                                controller.polylinePointsCoordinate = List<LatLng>.from(selectedRoute.points);
                                controller.polylines = [
                                  Polyline(
                                    points: selectedRoute.points,
                                    color: selectedRoute.routeColor,
                                    strokeWidth: 4.0,
                                  ),
                                ];
                                controller.totalDistance.value = selectedRoute.distanceMiles.toStringAsFixed(2);
                                controller.totalTimeDuration.value = "${selectedRoute.durationMinutes.round()} min";
                                controller.fixedFare.value = selectedRoute.fareText.replaceAll("FARES:", "").trim();
                                controller.mapFocusPoints = List<LatLng>.from(selectedRoute.points);
                                controller.focusMapOnJourney();
                                controller.update();
                              },
                            ));
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              ///  ZOOM BUTTONS ON map
              Positioned(
                right: 15,
                bottom: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    // Zoom (+) Button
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
                          child: const Icon(Icons.add, color: Colors.black87,  size: 20,),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Zoom (-) Button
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
                          child: const Icon(Icons.remove, color: Colors.black87, size: 20,),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Camera fouces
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
                            // Re-frame the whole journey. This used to move to
                            // polylinePoints.first — the first point ever
                            // tapped, which is not the current pickup once the
                            // address is changed.
                            if (controller.mapFocusPoints.isNotEmpty) {
                              controller.focusMapOnJourney();
                            } else {
                              controller.mapController.move(
                                polylinePoints.first,
                                13.0 + controller.mapZoomBoost,
                              );
                            }
                          },
                          child: const Icon(Icons.center_focus_strong, color: Colors.black87, size: 20,),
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