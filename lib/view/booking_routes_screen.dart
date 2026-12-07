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
  });
}

class OsmRouteService {
  static final Dio _dio = Dio();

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

  static Future<({
  List<BookingRouteOption> normal,
  List<BookingRouteOption> avoidHighwayTolls,
  })> fetchRoutes({
    required LatLng pickupLatLng,
    required LatLng dropoffLatLng,
    required String pickupAddress,
    required String dropoffAddress,
    double Function(double miles, double minutes)? fareCalculator,
    String osrmBaseUrl = 'https://router.project-osrm.org',
  }) async {
    final coords =
        '${pickupLatLng.longitude},${pickupLatLng.latitude};${dropoffLatLng.longitude},${dropoffLatLng.latitude}';

    List<BookingRouteOption> normalRoutes = [];
    List<BookingRouteOption> avoidRoutes = [];

    // One OSRM call; null when the server refuses or finds nothing.
    Future<List<Map<String, dynamic>>> osrm(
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
        return ((r.data?['routes'] as List?) ?? const [])
            .cast<Map<String, dynamic>>();
      } catch (_) {
        return const [];
      }
    }

    BookingRouteOption toOption(
        Map<String, dynamic> r,
        int index,
        String prefix,
        List<Color> palette,
        bool avoid,
        ) {
      final miles = ((r['distance'] as num?) ?? 0).toDouble() / 1609.344;
      final mins = ((r['duration'] as num?) ?? 0).toDouble() / 60.0;
      final List rawCoords = ((r['geometry']?['coordinates']) as List?) ?? [];
      final points = rawCoords
          .map((c) => LatLng(
        ((c as List)[1] as num).toDouble(),
        (c[0] as num).toDouble(),
      ))
          .toList();
      final fare = fareCalculator != null
          ? fareCalculator(miles, mins)
          : (miles * 2.015);
      return BookingRouteOption(
        id: '${prefix}_${index + 1}',
        title: 'ROUTE #: ${index + 1}',
        pickup: pickupAddress,
        dropoff: dropoffAddress,
        timeText: 'TIME: ${mins.round()} MIN',
        distanceText: 'DISTANCE: ${miles.toStringAsFixed(1)} MI',
        fareText: 'FARES: ${fare.toStringAsFixed(2)}',
        routeColor: palette[index % palette.length],
        points: points,
        avoidTolls: avoid,
        distanceMiles: miles,
        durationMinutes: mins,
      );
    }

    // The public OSRM server returns at most 3 routes (often 2), so more are
    // made by routing through a waypoint pushed sideways from the middle of
    // the journey. [seen] drops routes that match one already listed.
    final seen = <String>[];
    bool isNew(Map<String, dynamic> r) {
      final d = ((r['distance'] as num?) ?? 0).toDouble();
      final t = ((r['duration'] as num?) ?? 0).toDouble();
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

    // A detour is only useful if it is a believable road trip. The side
    // waypoint can land in the sea or another country, and OSRM then "solves"
    // it with a ferry (a ruler-straight line across water) or a huge loop.
    // Reject a route that has a long gap between two consecutive points
    // (ferry / missing road) or is far longer than the best direct route.
    double baseDist = 0;
    bool isSane(Map<String, dynamic> r) {
      final d = ((r['distance'] as num?) ?? 0).toDouble();
      if (baseDist > 0 && d > baseDist * 1.7) return false;
      final List c = ((r['geometry']?['coordinates']) as List?) ?? const [];
      const maxGapDeg2 = 0.08 * 0.08; // ~9 km between consecutive points
      for (var i = 1; i < c.length; i++) {
        final dx = ((c[i][0] as num) - (c[i - 1][0] as num)).toDouble();
        final dy = ((c[i][1] as num) - (c[i - 1][1] as num)).toDouble();
        if (dx * dx + dy * dy > maxGapDeg2) return false;
      }
      return true;
    }

    Future<List<Map<String, dynamic>>> viaRoutes(List<double> offsets) async {
      final midLat = (pickupLatLng.latitude + dropoffLatLng.latitude) / 2;
      final midLng = (pickupLatLng.longitude + dropoffLatLng.longitude) / 2;
      // Perpendicular to the pickup->drop line.
      final dLat = dropoffLatLng.latitude - pickupLatLng.latitude;
      final dLng = dropoffLatLng.longitude - pickupLatLng.longitude;
      final out = <Map<String, dynamic>>[];
      for (final o in offsets) {
        final wLat = midLat + (-dLng) * o;
        final wLng = midLng + dLat * o;
        final routes = await osrm(
          '${pickupLatLng.longitude},${pickupLatLng.latitude};'
              '$wLng,$wLat;'
              '${dropoffLatLng.longitude},${dropoffLatLng.latitude}',
          'false',
        );
        if (routes.isNotEmpty && isSane(routes.first) && isNew(routes.first)) {
          out.add(routes.first);
        }
      }
      return out;
    }

    // NORMAL: OSRM's own alternatives first, then side-waypoint routes.
    var normalRaw = await osrm(coords, 'true');
    if (normalRaw.isNotEmpty) {
      baseDist = normalRaw
          .map((r) => ((r['distance'] as num?) ?? 0).toDouble())
          .reduce(math.min);
    }
    final firstRoute = normalRaw.isEmpty ? null : normalRaw.first;
    normalRaw = [for (final r in normalRaw) if (isSane(r) && isNew(r)) r];
    // Always keep OSRM's own best route, even if it looks odd (e.g. a trip
    // that genuinely needs a ferry).
    if (normalRaw.isEmpty && firstRoute != null) normalRaw = [firstRoute];
    if (normalRaw.length < maxRoutes) {
      normalRaw = [
        ...normalRaw,
        ...await viaRoutes(const [0.12, -0.12, 0.22, -0.22, 0.32, -0.32]),
      ].take(maxRoutes).toList();
    }
    normalRoutes = [
      for (var i = 0; i < normalRaw.length; i++)
        toOption(normalRaw[i], i, 'normal', _normalPalette, false),
    ];

    // AVOID HIGHWAY & TOLLS: ask OSRM to exclude them. The demo server rejects
    // every exclude combination, so when it does, fall back to wider detours
    // that are not already listed above.
    var avoidRaw = <Map<String, dynamic>>[];
    for (final exclude in const ['motorway,toll', 'motorway', 'toll']) {
      avoidRaw = await osrm(coords, 'true', {'exclude': exclude});
      avoidRaw = [for (final r in avoidRaw) if (isSane(r)) r];
      if (avoidRaw.isNotEmpty) break;
    }
    if (avoidRaw.isEmpty) {
      avoidRaw = (await viaRoutes(const [0.42, -0.42, 0.55, -0.55, 0.7, -0.7]))
          .take(maxRoutes)
          .toList();
    }
    avoidRoutes = [
      for (var i = 0; i < avoidRaw.length; i++)
        toOption(avoidRaw[i], i, 'avoid', _avoidPalette, true),
    ];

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
  final double Function(double miles, double minutes)? fareCalculator;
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

    if (pickupPoint != null) {
      markers.add(
        Marker(
          point: pickupPoint,
          width: 32,
          height: 42,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _activePopupPoint = _activePopupPoint == 'A' ? null : 'A';
              });
            },
            child: _PinMarker(
              letter: 'A',
              color: DynamicColors.redClr,
            ),
          ),
        ),
      );
      if (_activePopupPoint == 'A' && _pickupText.isNotEmpty) {
        markers.add(
          Marker(
            point: pickupPoint,
            width: 240,
            height: 64,
            alignment: Alignment.bottomCenter,
            child: Transform.translate(
              offset: const Offset(0, -46),
              child: _AddressCalloutBubble(address: _pickupText),
            ),
          ),
        );
      }
    }

    if (dropoffPoint != null) {
      markers.add(
        Marker(
          point: dropoffPoint,
          width: 32,
          height: 42,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _activePopupPoint = _activePopupPoint == 'B' ? null : 'B';
              });
            },
            child: _PinMarker(
              letter: 'B',
              color: DynamicColors.redClr,
            ),
          ),
        ),
      );
      if (_activePopupPoint == 'B' && _dropoffText.isNotEmpty) {
        markers.add(
          Marker(
            point: dropoffPoint,
            width: 240,
            height: 64,
            alignment: Alignment.bottomCenter,
            child: Transform.translate(
              offset: const Offset(0, -46),
              child: _AddressCalloutBubble(address: _dropoffText),
            ),
          ),
        );
      }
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
                              isIsolated: _isolatedRouteId == route.id ||
                                  _highlightedRouteId == route.id,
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
                              isIsolated: _isolatedRouteId == route.id ||
                                  _highlightedRouteId == route.id,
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFDCE2E8)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        address,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1F2937),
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