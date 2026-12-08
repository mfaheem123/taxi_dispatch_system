import 'dart:convert';
import 'package:intl/intl.dart';

class DriverAuditModel {
  final bool status;
  final int count;
  final List<DriverAuditItem> audits;

  DriverAuditModel({
    required this.status,
    required this.count,
    required this.audits,
  });

  factory DriverAuditModel.fromJson(Map<String, dynamic> json) {
    final rawList = json['audits'] ?? json['data'];
    final List<DriverAuditItem> items = [];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          items.add(DriverAuditItem.fromJson(item));
        } else if (item is Map) {
          items.add(DriverAuditItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return DriverAuditModel(
      status: json['status'] == true,
      count: json['count'] is int
          ? json['count']
          : int.tryParse(json['count']?.toString() ?? '') ?? items.length,
      audits: items,
    );
  }

  /// Extracts driver summary from the first audit entry if available.
  DriverAuditDriverInfo? get driverInfo {
    for (final audit in audits) {
      if (audit.driver != null) return audit.driver;
    }
    return null;
  }
}

class DriverAuditItem {
  final int? id;
  final String? type;
  final String? rawDate;
  final String formattedDate;
  final String time;
  final String operation;
  final String previousState;
  final String newState;
  final int? employeeId;
  final int? bookingId;
  final int? driverId;
  final DriverAuditEmployeeInfo? employee;
  final DriverAuditDriverInfo? driver;

  DriverAuditItem({
    this.id,
    this.type,
    this.rawDate,
    required this.formattedDate,
    required this.time,
    required this.operation,
    required this.previousState,
    required this.newState,
    this.employeeId,
    this.bookingId,
    this.driverId,
    this.employee,
    this.driver,
  });

  factory DriverAuditItem.fromJson(Map<String, dynamic> json) {
    final rawDateStr = json['date']?.toString();
    final rawTimeStr = json['time']?.toString();
    final rawOp = json['operation']?.toString() ?? '';

    DriverAuditEmployeeInfo? empInfo;
    if (json['employee'] is Map) {
      empInfo = DriverAuditEmployeeInfo.fromJson(
        Map<String, dynamic>.from(json['employee'] as Map),
      );
    }

    DriverAuditDriverInfo? drvInfo;
    if (json['driver'] is Map) {
      drvInfo = DriverAuditDriverInfo.fromJson(
        Map<String, dynamic>.from(json['driver'] as Map),
      );
    }

    return DriverAuditItem(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? ''),
      type: json['type']?.toString(),
      rawDate: rawDateStr,
      formattedDate: _formatDate(rawDateStr),
      time: (rawTimeStr == null || rawTimeStr.trim().isEmpty) ? '-' : rawTimeStr.trim(),
      operation: rawOp.trim().isEmpty ? '-' : rawOp.trim().toUpperCase(),
      previousState: _formatAuditState(json['previous']),
      newState: _formatAuditState(json['next']),
      employeeId: json['employee_id'] is int
          ? json['employee_id']
          : int.tryParse(json['employee_id']?.toString() ?? ''),
      bookingId: json['booking_id'] is int
          ? json['booking_id']
          : int.tryParse(json['booking_id']?.toString() ?? ''),
      driverId: json['driver_id'] is int
          ? json['driver_id']
          : int.tryParse(json['driver_id']?.toString() ?? ''),
      employee: empInfo,
      driver: drvInfo,
    );
  }

  String get employeeDisplay {
    final username = employee?.username?.trim();
    if (username != null && username.isNotEmpty) {
      return username.toUpperCase();
    }
    final name = employee?.name?.trim();
    if (name != null && name.isNotEmpty) {
      return name.toUpperCase();
    }
    return '-';
  }
}

class DriverAuditEmployeeInfo {
  final String? username;
  final String? name;

  DriverAuditEmployeeInfo({this.username, this.name});

  factory DriverAuditEmployeeInfo.fromJson(Map<String, dynamic> json) {
    return DriverAuditEmployeeInfo(
      username: json['username']?.toString(),
      name: json['name']?.toString(),
    );
  }
}

class DriverAuditDriverInfo {
  final String? username;
  final String? name;
  final String? mobile;

  DriverAuditDriverInfo({this.username, this.name, this.mobile});

  factory DriverAuditDriverInfo.fromJson(Map<String, dynamic> json) {
    return DriverAuditDriverInfo(
      username: json['username']?.toString(),
      name: json['name']?.toString(),
      mobile: json['mobile']?.toString(),
    );
  }
}

String _formatDate(String? rawDate) {
  if (rawDate == null || rawDate.trim().isEmpty) return '-';
  try {
    final parsed = DateTime.parse(rawDate.trim());
    return DateFormat('dd-MM-yy').format(parsed);
  } catch (_) {
    return rawDate.split('T').first;
  }
}

/// Parses `previous` / `next` JSON array strings such as
/// `["subsidiary_id: 10"]` or `["image: http://...","name: Driver News"]`
/// into readable uppercase lines while preserving URLs intact.
String _formatAuditState(dynamic raw) {
  if (raw == null) return '';

  List<dynamic> items = [];
  if (raw is List) {
    items = raw;
  } else if (raw is String) {
    final str = raw.trim();
    if (str.isEmpty || str == '[]' || str == 'null') return '';
    try {
      final decoded = jsonDecode(str);
      if (decoded is List) {
        items = decoded;
      } else if (decoded is Map) {
        return decoded.entries.map((e) {
          final k = e.key.toString().replaceAll('_', ' ').toUpperCase();
          final v = _formatValue(e.value?.toString() ?? '-');
          return '$k: $v';
        }).join('\n');
      } else {
        return _formatValue(decoded.toString());
      }
    } catch (_) {
      return str;
    }
  } else {
    return raw.toString();
  }

  if (items.isEmpty) return '';

  final List<String> lines = [];
  for (final item in items) {
    final s = item.toString().trim();
    if (s.isEmpty) continue;

    final colonIdx = s.indexOf(':');
    if (colonIdx > 0) {
      final key = s.substring(0, colonIdx).trim().replaceAll('_', ' ').toUpperCase();
      final valPart = s.substring(colonIdx + 1).trim();

      if ((valPart.startsWith('[') && valPart.endsWith(']')) ||
          (valPart.startsWith('{') && valPart.endsWith('}'))) {
        try {
          final decodedVal = jsonDecode(valPart);
          if (decodedVal is List) {
            if (decodedVal.isEmpty) {
              lines.add('$key: -');
            } else {
              lines.add('$key:');
              for (final sub in decodedVal) {
                if (sub is Map) {
                  final label = sub['name'] ?? sub['username'] ?? sub['id'] ?? sub.toString();
                  lines.add('  ${_formatValue(label.toString())}');
                } else {
                  lines.add('  ${_formatValue(sub.toString())}');
                }
              }
            }
            continue;
          }
        } catch (_) {}
      }

      lines.add('$key: ${_formatValue(valPart)}');
    } else {
      lines.add(_formatValue(s));
    }
  }

  return lines.join('\n');
}

String _formatValue(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '-';
  final lower = trimmed.toLowerCase();
  if (lower.startsWith('http://') || lower.startsWith('https://')) {
    return trimmed;
  }
  return trimmed.toUpperCase();
}
