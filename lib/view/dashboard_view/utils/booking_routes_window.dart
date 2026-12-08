// Opens the Booking Routes screen in its own browser window and carries the
// route the dispatcher picks there back to the dashboard that opened it.
//
// The two windows are separate app instances, so nothing can be passed by
// reference: the journey goes out in the URL, and the chosen route comes back
// over a BroadcastChannel as JSON.
import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../component/time_duration_method.dart';
import '../../../routes/app_pages.dart';
import '../../booking_routes_screen.dart';
import '../Controller/dashboard_controller.dart';

const _channelName = 'booking_routes_selection';

html.BroadcastChannel? _listener;

/// Opens Booking Routes for the given journey in a new window.
void openBookingRoutesWindow({
  required DashboardController controller,
  required LatLng pickup,
  required LatLng dropoff,
  required String pickupAddress,
  required String dropoffAddress,
}) {
  _listen(controller);

  final pickupDate = controller.pickUpDate ?? DateTime.now();
  void putIfSet(Map<String, String> params, String key, String? value) {
    if (value != null && value.trim().isNotEmpty) {
      params[key] = value.trim();
    }
  }

  final params = <String, String>{
    'plat': '${pickup.latitude}',
    'plng': '${pickup.longitude}',
    'dlat': '${dropoff.latitude}',
    'dlng': '${dropoff.longitude}',
    'pickup': pickupAddress,
    'drop': dropoffAddress,
    'pdate': '${pickupDate.year}-${pickupDate.month}-${pickupDate.day}',
    'ptime': controller.pickUpTimeController.text,
  };
  putIfSet(params, 'jtid', controller.selectJourneyTypeValue?.id?.toString());
  putIfSet(params, 'vtid', controller.selectVehicleValue?.id?.toString());
  putIfSet(params, 'pplot', controller.dashboardZoneValue?.id?.toString());
  putIfSet(params, 'dplot', controller.dashboardDZoneValue?.id?.toString());
  putIfSet(params, 'cong', controller.congestionChargesController.text);
  putIfSet(params, 'park', controller.parkingChargesController.text);
  putIfSet(params, 'meet', controller.meetGreetController.text);
  putIfSet(params, 'wait', controller.waitingChargesController.text);
  putIfSet(params, 'edrop', controller.extraDropChargesController.text);
  putIfSet(params, 'cc', controller.creditCardChargesController.text);
  putIfSet(params, 'cprice', controller.companyPriceController.text);

  final query = Uri(queryParameters: params).query;

  // Window features (size) make the browser open a window rather than a tab.
  html.window.open(
    '${Uri.base.origin}/#${Routes.bookingRoutes}?$query',
    'booking_routes',
    'popup=yes,width=1280,height=800,left=80,top=60',
  );
}

/// Sent by the Booking Routes window when a route is chosen.
void postSelectedRoute(BookingRouteOption r) {
  final channel = html.BroadcastChannel(_channelName);
  channel.postMessage(jsonEncode({
    'id': r.id,
    'color': r.routeColor.value,
    'fare': r.fareText,
    'fareAmount': r.fareAmount,
    'baseFareAmount': r.baseFareAmount,
    'miles': r.distanceMiles,
    'minutes': r.durationMinutes,
    'points': [
      for (final p in r.points) [p.latitude, p.longitude],
    ],
  }));
  channel.close();
}

void _listen(DashboardController controller) {
  _listener?.close();
  _listener = html.BroadcastChannel(_channelName)
    ..onMessage.listen((event) {
      try {
        final m = jsonDecode(event.data as String) as Map<String, dynamic>;
        final points = [
          for (final p in (m['points'] as List))
            LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
        ];
        final fareText = m['fare'] as String;
        final parsedFare = double.tryParse(
          fareText.replaceAll('FARES:', '').trim(),
        );
        final fareAmount =
            (m['fareAmount'] as num?)?.toDouble() ?? parsedFare ?? 0.0;
        final baseFareAmount =
            (m['baseFareAmount'] as num?)?.toDouble() ?? fareAmount;
        applySelectedRoute(
          controller,
          points: points,
          color: Color(m['color'] as int),
          fareAmount: fareAmount,
          baseFareAmount: baseFareAmount,
          miles: (m['miles'] as num).toDouble(),
          minutes: (m['minutes'] as num).toDouble(),
        );
      } catch (e) {
        debugPrint('Booking routes selection ignored: $e');
      }
    });
}

/// Puts the chosen route on the dashboard map and in its distance / time /
/// fare readouts.
void applySelectedRoute(
    DashboardController controller, {
      required List<LatLng> points,
      required Color color,
      required double fareAmount,
      required double baseFareAmount,
      required double miles,
      required double minutes,
    }) {
  controller.polylinePointsCoordinate = List<LatLng>.from(points);
  controller.polylinePoints
    ..clear()
    ..addAll(points);
  controller.polylines = [
    Polyline(points: List<LatLng>.from(points), color: color, strokeWidth: 4.0),
  ];
  controller.totalDistance.value = miles.toStringAsFixed(2);
  controller.tempStoreTotalDistance.value = miles.toStringAsFixed(2);
  controller.tempStoreMils = miles.toStringAsFixed(2);
  controller.totalTimeDuration.value = formatDuration(minutes);
  controller.fixedFare.value = fareAmount.toStringAsFixed(2);
  controller.slugController.text = baseFareAmount.toStringAsFixed(2);
  controller.mapFocusPoints = List<LatLng>.from(points);
  controller.focusMapOnJourney();
  controller.update();
}
