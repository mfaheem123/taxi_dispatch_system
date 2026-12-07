import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/component/textStyle.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class BookingRouteOption {
  final String id;
  final String title;
  final String pickup;
  final String dropoff;
  final String timeText;
  final String distanceText;
  final String fareText;
  final Color routeColor;
  final List<LatLng> points;
  final bool avoidTolls;
  final double distanceMiles;
  final double durationMinutes;
  final double fareAmount;
  final double baseFareAmount;

  const BookingRouteOption({
    required this.id,
    required this.title,
    required this.pickup,
    required this.dropoff,
    required this.timeText,
    required this.distanceText,
    required this.fareText,
    required this.routeColor,
    required this.points,
    this.avoidTolls = false,
    this.distanceMiles = 0,
    this.durationMinutes = 0,
    this.fareAmount = 0,
    this.baseFareAmount = 0,
  });
}

typedef AsyncRouteFareCalculator =
    Future<({double totalFare, double baseFare})> Function(
      double miles,
      double minutes,
    );

class _RawRouteData {
  final double distanceMeters;
  final double durationSeconds;
  final List<LatLng> points;

  const _RawRouteData({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
  });
}

class OsmRouteService {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  /// Most routes listed per section.
  static const int maxRoutes = 3;

  static const List<Color> _normalPalette = [
    Color(0xFF16A34A),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFFDC2626),
  ];

  static const List<Color> _avoidPalette = [
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFFEA580C),
    Color(0xFF65A30D),
    Color(0xFF92400E),
  ];

  /// Decodes a Valhalla polyline6 string into [LatLng] coordinates.
  static List<LatLng> _decodePolyline6(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      if (index >= encoded.length) break;
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      points.add(LatLng(lat / 1e6, lng / 1e6));
    }
    return points;
  }

  static _RawRouteData? _parseValhallaTrip(Map<String, dynamic> trip) {
    final summary = trip['summary'] as Map<String, dynamic>?;
    final legs = (trip['legs'] as List?) ?? const [];
    if (summary == null || legs.isEmpty) return null;

    final points = <LatLng>[];
    for (final leg in legs) {
      if (leg is! Map<String, dynamic>) continue;
      final shape = (leg['shape'] as String?) ?? '';
      if (shape.isEmpty) continue;
      final decoded = _decodePolyline6(shape);
      if (decoded.isEmpty) continue;
      if (points.isNotEmpty && points.last == decoded.first) {
        points.addAll(decoded.skip(1));
      } else {
        points.addAll(decoded);
      }
    }
    if (points.length < 2) return null;

    final lengthMiles = ((summary['length'] as num?) ?? 0).toDouble();
    final timeSeconds = ((summary['time'] as num?) ?? 0).toDouble();
    return _RawRouteData(
      distanceMeters: lengthMiles * 1609.344,
      durationSeconds: timeSeconds,
      points: points,
    );
  }

  static Future<({
  List<BookingRouteOption> normal,
  List<BookingRouteOption> avoidHighwayTolls,
  })> fetchRoutes({
    required LatLng pickupLatLng,
    required LatLng dropoffLatLng,
    required String pickupAddress,
    required String dropoffAddress,
    AsyncRouteFareCalculator? fareCalculator,
    String osrmBaseUrl = 'https://router.project-osrm.org',
    String valhallaUrl = 'https://valhalla1.openstreetmap.de/route',
  }) async {
    final coords =
        '${pickupLatLng.longitude},${pickupLatLng.latitude};${dropoffLatLng.longitude},${dropoffLatLng.latitude}';

    _RawRouteData? parseOsrm(Map<String, dynamic> r) {
      final List rawCoords = ((r['geometry']?['coordinates']) as List?) ?? [];
      final points = rawCoords
          .map((c) => LatLng(
        ((c as List)[1] as num).toDouble(),
        (c[0] as num).toDouble(),
      ))
          .toList();
      if (points.length < 2) return null;
      return _RawRouteData(
        distanceMeters: ((r['distance'] as num?) ?? 0).toDouble(),
        durationSeconds: ((r['duration'] as num?) ?? 0).toDouble(),
        points: points,
      );
    }

    Future<List<_RawRouteData>> osrm(
      String coordinates,
      String alternatives, [
      Map<String, dynamic> extra = const {},
    ]) async {
      try {
        final r = await _dio.get(
          '$osrmBaseUrl/route/v1/driving/$coordinates',
          queryParameters: {
            'overview': 'full',
            'geometries': 'geojson',
            'alternatives': alternatives,
            ...extra,
          },
        );
        final list = ((r.data?['routes'] as List?) ?? const [])
            .cast<Map<String, dynamic>>();
        return [
          for (final item in list)
            if (parseOsrm(item) != null) parseOsrm(item)!,
        ];
      } catch (_) {
        return const [];
      }
    }

    Future<List<_RawRouteData>> valhalla({
      required bool avoidHighwaysAndTolls,
    }) async {
      try {
        final r = await _dio.post(
          valhallaUrl,
          data: {
            'locations': [
              {'lat': pickupLatLng.latitude, 'lon': pickupLatLng.longitude},
              {'lat': dropoffLatLng.latitude, 'lon': dropoffLatLng.longitude},
            ],
            'costing': 'auto',
            if (avoidHighwaysAndTolls)
              'costing_options': {
                'auto': {
                  'use_highways': 0.0,
                  'use_tolls': 0.0,
                },
              },
            'alternates': 2,
            'shape_format': 'polyline6',
            'directions_options': {'units': 'miles'},
          },
        );
        final data = r.data;
        if (data is! Map<String, dynamic>) return const [];

        final out = <_RawRouteData>[];
        final primary = data['trip'];
        if (primary is Map<String, dynamic>) {
          final parsed = _parseValhallaTrip(primary);
          if (parsed != null) out.add(parsed);
        }
        final alternates =
            (data['alternates'] as List?) ??
            (primary is Map<String, dynamic>
                ? (primary['alternates'] as List?)
                : null) ??
            const [];
        for (final alt in alternates) {
          if (alt is! Map<String, dynamic>) continue;
          final trip = (alt['trip'] as Map<String, dynamic>?) ?? alt;
          final parsed = _parseValhallaTrip(trip);
          if (parsed != null) out.add(parsed);
        }
        return out;
      } catch (_) {
        return const [];
      }
    }

    bool isNew(_RawRouteData r, List<String> seen) {
      final d = r.distanceMeters;
      final t = r.durationSeconds;
      for (final k in seen) {
        final p = k.split('|');
        if ((d - double.parse(p[0])).abs() < d * 0.02 &&
            (t - double.parse(p[1])).abs() < t * 0.02) {
          return false;
        }
      }
      seen.add('$d|$t');
      return true;
    }

    double baseDist = 0;
    bool isSane(_RawRouteData r, {double maxRatio = 1.35}) {
      final d = r.distanceMeters;
      if (baseDist > 0 && d > baseDist * maxRatio) return false;
      const maxGapDeg2 = 0.08 * 0.08; // ~9 km between consecutive points
      for (var i = 1; i < r.points.length; i++) {
        final dx = r.points[i].longitude - r.points[i - 1].longitude;
        final dy = r.points[i].latitude - r.points[i - 1].latitude;
        if (dx * dx + dy * dy > maxGapDeg2) return false;
      }
      return true;
    }

    // Mild cos(lat)-scaled perpendicular waypoints used only when the router
    // cannot return enough genuine alternatives on its own.
    Future<List<_RawRouteData>> viaRoutes(
      List<double> offsets,
      List<String> seen, {
      double maxRatio = 1.35,
    }) async {
      final midLat = (pickupLatLng.latitude + dropoffLatLng.latitude) / 2;
      final midLng = (pickupLatLng.longitude + dropoffLatLng.longitude) / 2;
      final cosLat = math.cos(midLat * math.pi / 180.0).clamp(0.2, 1.0);
      final dLat = dropoffLatLng.latitude - pickupLatLng.latitude;
      final dLngScaled =
          (dropoffLatLng.longitude - pickupLatLng.longitude) * cosLat;
      final out = <_RawRouteData>[];
      for (final o in offsets) {
        final wLat = midLat + (-dLngScaled) * o;
        final wLng = midLng + (dLat * o) / cosLat;
        final routes = await osrm(
          '${pickupLatLng.longitude},${pickupLatLng.latitude};'
              '$wLng,$wLat;'
              '${dropoffLatLng.longitude},${dropoffLatLng.latitude}',
          'false',
        );
        if (routes.isNotEmpty &&
            isSane(routes.first, maxRatio: maxRatio) &&
            isNew(routes.first, seen)) {
          out.add(routes.first);
        }
      }
      return out;
    }

    // 1. NORMAL ROUTES: OSRM alternatives, then Valhalla alternatives, then mild detours.
    final normalSeen = <String>[];
    var osrmNormal = await osrm(coords, 'true');
    if (osrmNormal.isNotEmpty) {
      baseDist = osrmNormal.map((r) => r.distanceMeters).reduce(math.min);
    }
    final firstNormal = osrmNormal.isEmpty ? null : osrmNormal.first;
    var normalRaw = [
      for (final r in osrmNormal)
        if (isSane(r) && isNew(r, normalSeen)) r,
    ];
    if (normalRaw.isEmpty && firstNormal != null) {
      normalRaw = [firstNormal];
      isNew(firstNormal, normalSeen);
    }
    if (normalRaw.length < maxRoutes) {
      final valhallaNormal = await valhalla(avoidHighwaysAndTolls: false);
      if (baseDist == 0 && valhallaNormal.isNotEmpty) {
        baseDist =
            valhallaNormal.map((r) => r.distanceMeters).reduce(math.min);
      }
      for (final r in valhallaNormal) {
        if (normalRaw.length >= maxRoutes) break;
        if (isSane(r) && isNew(r, normalSeen)) {
          normalRaw.add(r);
        }
      }
    }
    if (normalRaw.length < maxRoutes) {
      normalRaw = [
        ...normalRaw,
        ...await viaRoutes(const [0.06, -0.06, 0.12, -0.12], normalSeen),
      ].take(maxRoutes).toList();
    }

    // 2. AVOID HIGHWAY & TOLLS ROUTES:
    // Prefer Valhalla (supports use_highways=0 & use_tolls=0 on OSM roads),
    // then OSRM exclude (for self-hosted OSRM), then mild fallback only if both fail.
    final avoidSeen = <String>[];
    var avoidRaw = <_RawRouteData>[];
    final valhallaAvoid = await valhalla(avoidHighwaysAndTolls: true);
    for (final r in valhallaAvoid) {
      if (avoidRaw.length >= maxRoutes) break;
      if (isSane(r, maxRatio: 1.5) && isNew(r, avoidSeen)) {
        avoidRaw.add(r);
      }
    }
    if (avoidRaw.isEmpty) {
      for (final exclude in const ['motorway,toll', 'motorway', 'toll']) {
        final excluded = await osrm(coords, 'true', {'exclude': exclude});
        avoidRaw = [
          for (final r in excluded)
            if (isSane(r, maxRatio: 1.5) && isNew(r, avoidSeen)) r,
        ].take(maxRoutes).toList();
        if (avoidRaw.isNotEmpty) break;
      }
    }
    if (avoidRaw.isEmpty) {
      avoidRaw = (await viaRoutes(
        const [0.08, -0.08, 0.14, -0.14],
        avoidSeen,
        maxRatio: 1.4,
      )).take(maxRoutes).toList();
    }

    Future<BookingRouteOption> toOption(
      _RawRouteData r,
      int index,
      String prefix,
      List<Color> palette,
      bool avoid,
    ) async {
      final miles = r.distanceMeters / 1609.344;
      final mins = r.durationSeconds / 60.0;
      double totalFare = miles * 2.015;
      double baseFare = totalFare;
      if (fareCalculator != null) {
        final computed = await fareCalculator(miles, mins);
        totalFare = computed.totalFare;
        baseFare = computed.baseFare;
      }
      return BookingRouteOption(
        id: '${prefix}_${index + 1}',
        title: 'ROUTE #: ${index + 1}',
        pickup: pickupAddress,
        dropoff: dropoffAddress,
        timeText: 'TIME: ${mins.round()} MIN',
        distanceText: 'DISTANCE: ${miles.toStringAsFixed(1)} MI',
        fareText: 'FARES: ${totalFare.toStringAsFixed(2)}',
        routeColor: palette[index % palette.length],
        points: r.points,
        avoidTolls: avoid,
        distanceMiles: miles,
        durationMinutes: mins,
        fareAmount: totalFare,
        baseFareAmount: baseFare,
      );
    }

    final normalRoutes = await Future.wait([
      for (var i = 0; i < normalRaw.length; i++)
        toOption(normalRaw[i], i, 'normal', _normalPalette, false),
    ]);
    final avoidRoutes = await Future.wait([
      for (var i = 0; i < avoidRaw.length; i++)
        toOption(avoidRaw[i], i, 'avoid', _avoidPalette, true),
    ]);

    return (normal: normalRoutes, avoidHighwayTolls: avoidRoutes);
  }
}

// class OsmRouteService {
//   static final Dio _dio = Dio();
//
//   static const List<Color> _normalPalette = [
//     Color(0xFF16A34A), // Green
//     Color(0xFFF59E0B), // Amber
//     Color(0xFFEC4899), // Pink
//     Color(0xFF2563EB), // Blue
//   ];
//
//   static const List<Color> _avoidPalette = [
//     Color(0xFF06B6D4), // Cyan
//     Color(0xFF8B5CF6), // Purple
//     Color(0xFFEA580C), // Orange
//     Color(0xFFEC4899), // Pink
//   ];
//
//   static LatLng _offsetMidpoint(LatLng a, LatLng b, double offsetDeg) {
//     final midLat = (a.latitude + b.latitude) / 2.0;
//     final midLng = (a.longitude + b.longitude) / 2.0;
//     final dLat = b.latitude - a.latitude;
//     final dLng = b.longitude - a.longitude;
//     final len = math.sqrt(dLat * dLat + dLng * dLng);
//     if (len == 0) return LatLng(midLat, midLng);
//
//     final perpLat = -dLng / len;
//     final perpLng = dLat / len;
//     return LatLng(midLat + perpLat * offsetDeg, midLng + perpLng * offsetDeg);
//   }
//
//   static BookingRouteOption _buildOptionFromOsrmJson({
//     required Map<String, dynamic> routeJson,
//     required String id,
//     required String title,
//     required String pickupAddress,
//     required String dropoffAddress,
//     required Color color,
//     required bool avoidTolls,
//     double Function(double miles, double minutes)? fareCalculator,
//   }) {
//     final meters = ((routeJson['distance'] as num?) ?? 0).toDouble();
//     final seconds = ((routeJson['duration'] as num?) ?? 0).toDouble();
//     final miles = meters / 1609.344;
//     final mins = seconds / 60.0;
//
//     final List rawCoords =
//         ((routeJson['geometry']?['coordinates']) as List?) ?? [];
//     final points = rawCoords
//         .map((c) => LatLng(
//       ((c as List)[1] as num).toDouble(),
//       (c[0] as num).toDouble(),
//     ))
//         .toList();
//
//     final fare = fareCalculator != null
//         ? fareCalculator(miles, mins)
//         : (miles * 2.015);
//
//     return BookingRouteOption(
//       id: id,
//       title: title,
//       pickup: pickupAddress,
//       dropoff: dropoffAddress,
//       timeText: 'TIME: ${mins.round()} MIN',
//       distanceText: 'DISTANCE: ${miles.toStringAsFixed(1)} MI',
//       fareText: 'FARES: ${fare.toStringAsFixed(2)}',
//       routeColor: color,
//       points: points,
//       avoidTolls: avoidTolls,
//       distanceMiles: miles,
//       durationMinutes: mins,
//     );
//   }
//
//   static Future<BookingRouteOption?> _fetchSingleWaypointRoute({
//     required String osrmBaseUrl,
//     required List<LatLng> waypoints,
//     required String id,
//     required String title,
//     required String pickupAddress,
//     required String dropoffAddress,
//     required Color color,
//     required bool avoidTolls,
//     double Function(double miles, double minutes)? fareCalculator,
//   }) async {
//     if (waypoints.length < 2) return null;
//     final coords = waypoints
//         .map((p) => '${p.longitude},${p.latitude}')
//         .join(';');
//
//     final res = await _dio.get(
//       '$osrmBaseUrl/route/v1/driving/$coords',
//       queryParameters: {
//         'overview': 'full',
//         'geometries': 'geojson',
//         'alternatives': 'false',
//       },
//     );
//
//     final List routesJson = (res.data?['routes'] as List?) ?? [];
//     if (routesJson.isEmpty) return null;
//
//     return _buildOptionFromOsrmJson(
//       routeJson: routesJson.first as Map<String, dynamic>,
//       id: id,
//       title: title,
//       pickupAddress: pickupAddress,
//       dropoffAddress: dropoffAddress,
//       color: color,
//       avoidTolls: avoidTolls,
//       fareCalculator: fareCalculator,
//     );
//   }
//
//   static Future<({
//   List<BookingRouteOption> normal,
//   List<BookingRouteOption> avoidHighwayTolls,
//   })> fetchRoutes({
//     required LatLng pickupLatLng,
//     required LatLng dropoffLatLng,
//     required String pickupAddress,
//     required String dropoffAddress,
//     double Function(double miles, double minutes)? fareCalculator,
//     String osrmBaseUrl = 'https://router.project-osrm.org',
//   }) async {
//     final List<BookingRouteOption> normalRoutes = [];
//     final List<BookingRouteOption> avoidRoutes = [];
//
//     try {
//       // 1. Direct OSRM alternatives for Normal Routes (up to 3)
//       final directCoords =
//           '${pickupLatLng.longitude},${pickupLatLng.latitude};${dropoffLatLng.longitude},${dropoffLatLng.latitude}';
//       final res = await _dio.get(
//         '$osrmBaseUrl/route/v1/driving/$directCoords',
//         queryParameters: {
//           'overview': 'full',
//           'geometries': 'geojson',
//           'alternatives': 'true',
//           // 'exclude': 'motorway,toll',
//         },
//       );
//
//       final List routesJson = (res.data?['routes'] as List?) ?? [];
//       for (int i = 0; i < routesJson.length && normalRoutes.length < 3; i++) {
//         normalRoutes.add(
//           _buildOptionFromOsrmJson(
//             routeJson: routesJson[i] as Map<String, dynamic>,
//             id: 'normal_${normalRoutes.length + 1}',
//             title: 'ROUTE #: ${normalRoutes.length + 1}',
//             pickupAddress: pickupAddress,
//             dropoffAddress: dropoffAddress,
//             color: _normalPalette[normalRoutes.length % _normalPalette.length],
//             avoidTolls: false,
//             fareCalculator: fareCalculator,
//           ),
//         );
//       }
//
//       // Fill Normal Routes up to 3 with mild lateral offsets if OSRM returned fewer
//       const normalFallbackOffsets = [0.015, -0.015, 0.03];
//       int normalOffsetIdx = 0;
//       while (normalRoutes.length < 3 &&
//           normalOffsetIdx < normalFallbackOffsets.length) {
//         final via = _offsetMidpoint(
//           pickupLatLng,
//           dropoffLatLng,
//           normalFallbackOffsets[normalOffsetIdx++],
//         );
//         final alt = await _fetchSingleWaypointRoute(
//           osrmBaseUrl: osrmBaseUrl,
//           waypoints: [pickupLatLng, via, dropoffLatLng],
//           id: 'normal_${normalRoutes.length + 1}',
//           title: 'ROUTE #: ${normalRoutes.length + 1}',
//           pickupAddress: pickupAddress,
//           dropoffAddress: dropoffAddress,
//           color: _normalPalette[normalRoutes.length % _normalPalette.length],
//           avoidTolls: false,
//           fareCalculator: fareCalculator,
//         );
//         if (alt != null) {
//           normalRoutes.add(alt);
//         }
//       }
//
//       // 2. Wider lateral offsets for Avoid Highway & Tolls Routes (3 options)
//       const avoidOffsets = [0.055, -0.055, 0.095];
//       for (int j = 0; j < avoidOffsets.length; j++) {
//         final via = _offsetMidpoint(
//           pickupLatLng,
//           dropoffLatLng,
//           avoidOffsets[j],
//         );
//         final alt = await _fetchSingleWaypointRoute(
//           osrmBaseUrl: osrmBaseUrl,
//           waypoints: [pickupLatLng, via, dropoffLatLng],
//           id: 'avoid_${j + 1}',
//           title: 'ROUTE #: ${j + 1}',
//           pickupAddress: pickupAddress,
//           dropoffAddress: dropoffAddress,
//           color: _avoidPalette[j % _avoidPalette.length],
//           avoidTolls: true,
//           fareCalculator: fareCalculator,
//         );
//         if (alt != null) {
//           avoidRoutes.add(alt);
//         }
//       }
//     } catch (_) {}
//
//     return (normal: normalRoutes, avoidHighwayTolls: avoidRoutes);
//   }
// }

class BookingRoutesScreen extends StatefulWidget {
  final List<BookingRouteOption>? normalRoutes;
  final List<BookingRouteOption>? avoidTollsRoutes;
  final LatLng? pickupLatLng;
  final LatLng? dropoffLatLng;
  final String? pickupAddress;
  final String? dropoffAddress;
  final AsyncRouteFareCalculator? fareCalculator;
  final ValueChanged<BookingRouteOption>? onRouteSelected;

  const BookingRoutesScreen({
    super.key,
    this.normalRoutes,
    this.avoidTollsRoutes,
    this.pickupLatLng,
    this.dropoffLatLng,
    this.pickupAddress,
    this.dropoffAddress,
    this.fareCalculator,
    this.onRouteSelected,
  });

  @override
  State<BookingRoutesScreen> createState() => _BookingRoutesScreenState();
}

class _BookingRoutesScreenState extends State<BookingRoutesScreen> {
  final MapController _mapController = MapController();

  List<BookingRouteOption> _normalRoutes = [];
  List<BookingRouteOption> _avoidTollsRoutes = [];

  String? _isolatedRouteId;

  /// Route picked with a single tap: drawn thick and on top of the others,
  /// which stay visible but dimmed.
  String? _highlightedRouteId;
  String? _activePopupPoint; // 'A' or 'B'
  bool _isLoadingRoutes = false;

  LatLng? get _pickupLatLng => widget.pickupLatLng;
  LatLng? get _dropoffLatLng => widget.dropoffLatLng;
  String get _pickupText => (widget.pickupAddress ?? '').trim();
  String get _dropoffText => (widget.dropoffAddress ?? '').trim();

  @override
  void initState() {
    super.initState();
    if (widget.normalRoutes != null) {
      _normalRoutes = List<BookingRouteOption>.from(widget.normalRoutes!);
    }
    if (widget.avoidTollsRoutes != null) {
      _avoidTollsRoutes =
      List<BookingRouteOption>.from(widget.avoidTollsRoutes!);
    }

    if (widget.normalRoutes == null &&
        _pickupLatLng != null &&
        _dropoffLatLng != null) {
      _loadOsmRoutes();
    }
  }

  Future<void> _loadOsmRoutes() async {
    setState(() => _isLoadingRoutes = true);
    final fetched = await OsmRouteService.fetchRoutes(
      pickupLatLng: _pickupLatLng!,
      dropoffLatLng: _dropoffLatLng!,
      pickupAddress: _pickupText,
      dropoffAddress: _dropoffText,
      fareCalculator: widget.fareCalculator,
    );
    if (!mounted) return;
    setState(() {
      _normalRoutes = fetched.normal;
      _avoidTollsRoutes = fetched.avoidHighwayTolls;
      _isolatedRouteId = null;
      _highlightedRouteId = null;
      _isLoadingRoutes = false;
    });
    _fitAllRoutes();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  List<BookingRouteOption> get _allRoutes => [
    ..._normalRoutes,
    ..._avoidTollsRoutes,
  ];

  void _fitPoints(List<LatLng> pts) {
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      _mapController.move(pts.first, 13.0);
      return;
    }
    final bounds = LatLngBounds.fromPoints(pts);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(55),
      ),
    );
  }

  void _fitAllRoutes() {
    final allPts = <LatLng>[
      if (_pickupLatLng != null) _pickupLatLng!,
      if (_dropoffLatLng != null) _dropoffLatLng!,
      for (final r in _allRoutes) ...r.points,
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && allPts.isNotEmpty) _fitPoints(allPts);
    });
  }

  void _handleTapRoute(BookingRouteOption route) {
    setState(() {
      // Tapping the highlighted route again clears the highlight.
      _highlightedRouteId =
      _highlightedRouteId == route.id ? null : route.id;
      // Back to showing every route, with this one standing out.
      _isolatedRouteId = null;
      _activePopupPoint = null;
    });
    if (_highlightedRouteId != null && route.points.isNotEmpty) {
      _fitPoints(route.points);
    }
  }

  void _handleDoubleTapRoute(BookingRouteOption route) {
    setState(() {
      _isolatedRouteId = route.id;
      _highlightedRouteId = null;
      _activePopupPoint = null;
    });
    widget.onRouteSelected?.call(route);

    final pts = route.points.isNotEmpty
        ? route.points
        : [
      if (_pickupLatLng != null) _pickupLatLng!,
      if (_dropoffLatLng != null) _dropoffLatLng!,
    ];
    _fitPoints(pts);
  }

  List<Polyline> _buildPolylines() {
    Polyline line(List<LatLng> pts, Color c, double w, {double border = 2.0}) =>
        Polyline(
          points: pts,
          color: c,
          strokeWidth: w,
          borderColor: Colors.white,
          borderStrokeWidth: border,
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round,
        );

    if (_isolatedRouteId != null) {
      return [
        for (final r in _allRoutes)
          if (r.id == _isolatedRouteId && r.points.length >= 2)
            line(r.points, r.routeColor, 6.5, border: 2.5),
      ];
    }

    final hi = _highlightedRouteId;
    final drawable = _allRoutes.where((r) => r.points.length >= 2).toList();
    // Others first (dimmed when one is picked), the picked one last so it
    // sits on top.
    final others = drawable.where((r) => r.id != hi).toList().reversed;
    final picked = drawable.where((r) => r.id == hi);

    return [
      for (final r in others)
        line(
          r.points,
          r.routeColor.withOpacity(hi == null ? 0.9 : 0.4),
          hi == null ? 5.0 : 4.0,
          border: hi == null ? 1.5 : 1.0,
        ),
      for (final r in picked) line(r.points, r.routeColor, 7.0, border: 2.5),
    ];
  }

  /// Route whose endpoints the A/B pins snap to (isolated > highlighted >
  /// first drawable). The route geometry starts/ends on the road network, a
  /// few metres away from the raw booking coordinates, which caused a visible
  /// gap between the pin tip and the line.
  BookingRouteOption? _anchorRoute() {
    final drawable = _allRoutes.where((r) => r.points.length >= 2).toList();
    if (drawable.isEmpty) return null;
    final id = _isolatedRouteId ?? _highlightedRouteId;
    for (final r in drawable) {
      if (r.id == id) return r;
    }
    return drawable.first;
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];
    final anchor = _anchorRoute();
    final pickupPoint = anchor?.points.first ?? _pickupLatLng;
    final dropoffPoint = anchor?.points.last ?? _dropoffLatLng;

    void addPin(String letter, LatLng point, String address) {
      markers.add(
        Marker(
          point: point,
          width: 32,
          height: 42,
          alignment: Alignment.topCenter,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) {
              if (_activePopupPoint != letter) {
                setState(() => _activePopupPoint = letter);
              }
            },
            onExit: (_) {
              if (_activePopupPoint == letter) {
                setState(() => _activePopupPoint = null);
              }
            },
            child: _PinMarker(
              letter: letter,
              color: DynamicColors.redClr,
            ),
          ),
        ),
      );
      if (_activePopupPoint == letter && address.isNotEmpty) {
        markers.add(
          Marker(
            point: point,
            width: 240,
            height: 60,
            alignment: Alignment.topCenter,
            child: IgnorePointer(
              child: Transform.translate(
                offset: const Offset(0, -48),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: _AddressCalloutBubble(address: address),
                ),
              ),
            ),
          ),
        );
      }
    }

    if (pickupPoint != null) {
      addPin('A', pickupPoint, _pickupText);
    }
    if (dropoffPoint != null) {
      addPin('B', dropoffPoint, _dropoffText);
    }

    return markers;
  }

  Widget _buildSectionHeader(String title, Color borderGrey, Color textMuted) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border(
          top: BorderSide(color: borderGrey),
          bottom: BorderSide(color: borderGrey),
        ),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.35,
          color: textMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color pageBg = Color(0xFFF4F6F9);
    const Color panelWhite = Colors.white;
    const Color borderGrey = Color(0xFFDCE2E8);
    const Color textDark = Color(0xFF1F2937);
    const Color textMuted = Color(0xFF4B5563);

    final initialCenter = _pickupLatLng ??
        _dropoffLatLng ??
        (_allRoutes.isNotEmpty && _allRoutes.first.points.isNotEmpty
            ? _allRoutes.first.points.first
            : const LatLng(0, 0));

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: panelWhite,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      "BOOKING ROUTES",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: borderGrey),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 820;

                  final String? activeRouteId =
                      _isolatedRouteId ?? _highlightedRouteId;

                  final Widget leftListPanel = Container(
                    margin: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: panelWhite,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: borderGrey),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _buildSectionHeader(
                          "NORMAL ROUTES",
                          borderGrey,
                          textMuted,
                        ),
                        if (_isLoadingRoutes)
                          const _RoutesLoading()
                        else if (_normalRoutes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(18),
                            child: Text(
                              "No normal routes available.",
                              style: TextStyle(fontSize: 12.5, color: textMuted),
                            ),
                          )
                        else
                          ..._normalRoutes.map(
                                (route) => _RouteOptionTile(
                              route: route,
                              isIsolated: activeRouteId == route.id,
                              onTap: () => _handleTapRoute(route),
                              onDoubleTap: () => _handleDoubleTapRoute(route),
                            ),
                          ),
                        const SizedBox(height: 40),
                        _buildSectionHeader(
                          "AVOID HIGHWAY & TOLLS ROUTES",
                          borderGrey,
                          textMuted,
                        ),
                        if (_isLoadingRoutes)
                          const _RoutesLoading()
                        else if (_avoidTollsRoutes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(18),
                            child: Text(
                              "No avoid highway & tolls routes available.",
                              style: TextStyle(fontSize: 12.5, color: textMuted),
                            ),
                          )
                        else
                          ..._avoidTollsRoutes.map(
                                (route) => _RouteOptionTile(
                              route: route,
                              isIsolated: activeRouteId == route.id,
                              onTap: () => _handleTapRoute(route),
                              onDoubleTap: () => _handleDoubleTapRoute(route),
                            ),
                          ),
                      ],
                    ),
                  );

                  final Widget rightMapPanel = Container(
                    color: const Color(0xFFE5EAF0),
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: initialCenter,
                        initialZoom: 12.0,
                        onMapReady: _fitAllRoutes,
                        onTap: (_, __) {
                          if (_activePopupPoint != null) {
                            setState(() => _activePopupPoint = null);
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.dashboard_new1',
                        ),
                        PolylineLayer(polylines: _buildPolylines()),
                        MarkerLayer(markers: _buildMarkers()),
                      ],
                    ),
                  );

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 52, child: leftListPanel),
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: borderGrey,
                        ),
                        Expanded(flex: 48, child: rightMapPanel),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      Expanded(flex: 52, child: leftListPanel),
                      const Divider(height: 1, thickness: 1, color: borderGrey),
                      Expanded(flex: 48, child: rightMapPanel),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteOptionTile extends StatelessWidget {
  final BookingRouteOption route;
  final bool isIsolated;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  const _RouteOptionTile({
    required this.route,
    required this.isIsolated,
    required this.onTap,
    required this.onDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    const Color borderGrey = Color(0xFFE5E9F0);
    const Color textDark = Color(0xFF1F2937);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: isIsolated ? const Color(0xFFE8F1FF) : Colors.white,
          border: const Border(
            bottom: BorderSide(color: borderGrey),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _RouteDiamondIcon(color: route.routeColor),
                      const SizedBox(width: 7),
                      Text(
                        route.title,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: textDark,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          route.pickup,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textDark,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Color(0xFFF43F5E),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          route.dropoff,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textDark,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 13,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      route.timeText,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.route,
                      size: 13,
                      color: Color(0xFFEA580C),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      route.distanceText,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.payments_outlined,
                      size: 13,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      route.fareText,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteDiamondIcon extends StatelessWidget {
  final Color color;

  const _RouteDiamondIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.directions,
      size: 16,
      color: color,
    );
  }
}

class _PinMarker extends StatelessWidget {
  final String letter;
  final Color color;

  const _PinMarker({
    required this.letter,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Teardrop pin drawn to fill the whole box, so the tip is exactly at the
    // bottom edge (= the map coordinate) with no transparent gap.
    return SizedBox(
      width: 32,
      height: 42,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          CustomPaint(
            size: const Size(32, 42),
            painter: _PinPainter(color),
          ),
          Positioned(
            top: 8,
            child: Text(
              letter,
              style: mozillaTextSemiBoldText(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  final Color color;
  _PinPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = w / 2;
    final path = ui.Path()
      ..moveTo(w / 2, h)
      ..cubicTo(w * 0.1, h * 0.62, 0, h * 0.5, 0, r)
      ..arcToPoint(Offset(w, r), radius: Radius.circular(r), clockwise: true)
      ..cubicTo(w, h * 0.5, w * 0.9, h * 0.62, w / 2, h)
      ..close();
    canvas.drawShadow(path, Colors.black54, 3, true);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) => old.color != color;
}

class _AddressCalloutBubble extends StatelessWidget {
  final String address;

  const _AddressCalloutBubble({required this.address});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xE6111111),
        borderRadius: BorderRadius.circular(5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        address,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          height: 1.3,
        ),
      ),
    );
  }
}

/// Shown inside each route section while the routes are being fetched.
class _RoutesLoading extends StatelessWidget {
  const _RoutesLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28, horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 12),
          Text(
            'Loading routes...',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }
}