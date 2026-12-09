import 'dart:convert';

ZonePlotModel zonePlotModelFromJson(String str) =>
    ZonePlotModel.fromJson(json.decode(str));

String zonePlotModelToJson(ZonePlotModel data) => json.encode(data.toJson());

class ZonePlotModel {
  bool? status;
  int? totalZones;
  int? totalDrivers;
  List<ZonePlotItem>? zones;

  ZonePlotModel({
    this.status,
    this.totalZones,
    this.totalDrivers,
    this.zones,
  });

  factory ZonePlotModel.fromJson(Map<String, dynamic> json) => ZonePlotModel(
        status: json["status"] as bool?,
        totalZones: json["total_zones"] != null
            ? int.tryParse(json["total_zones"].toString())
            : null,
        totalDrivers: json["total_drivers"] != null
            ? int.tryParse(json["total_drivers"].toString())
            : null,
        zones: json["zones"] == null
            ? []
            : List<ZonePlotItem>.from(
                (json["zones"] as List).map((x) => ZonePlotItem.fromJson(x)),
              ),
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "total_zones": totalZones,
        "total_drivers": totalDrivers,
        "zones": zones == null
            ? []
            : List<dynamic>.from(zones!.map((x) => x.toJson())),
      };
}

class ZonePlotItem {
  String? zone;
  int? driverCount;
  List<ZonePlotDriver>? drivers;

  ZonePlotItem({
    this.zone,
    this.driverCount,
    this.drivers,
  });

  factory ZonePlotItem.fromJson(Map<String, dynamic> json) => ZonePlotItem(
        zone: json["zone"]?.toString(),
        driverCount: json["driver_count"] != null
            ? int.tryParse(json["driver_count"].toString())
            : null,
        drivers: json["drivers"] == null
            ? []
            : List<ZonePlotDriver>.from(
                (json["drivers"] as List).map((x) => ZonePlotDriver.fromJson(x)),
              ),
      );

  Map<String, dynamic> toJson() => {
        "zone": zone,
        "driver_count": driverCount,
        "drivers": drivers == null
            ? []
            : List<dynamic>.from(drivers!.map((x) => x.toJson())),
      };
}

class ZonePlotDriver {
  int? id;
  String? name;
  String? callsign;
  String? zone;
  String? latitude;
  String? longitude;
  String? driverStatus;
  String? bookingStatus;
  String? sessionStatus;
  String? lastLoginAt;
  bool? hasPda;
  int? subsidiaryId;
  String? vehicleType;
  String? vehicleNo;

  ZonePlotDriver({
    this.id,
    this.name,
    this.callsign,
    this.zone,
    this.latitude,
    this.longitude,
    this.driverStatus,
    this.bookingStatus,
    this.sessionStatus,
    this.lastLoginAt,
    this.hasPda,
    this.subsidiaryId,
    this.vehicleType,
    this.vehicleNo,
  });

  factory ZonePlotDriver.fromJson(Map<String, dynamic> json) => ZonePlotDriver(
        id: json["id"] != null ? int.tryParse(json["id"].toString()) : null,
        name: json["name"]?.toString(),
        callsign: json["callsign"]?.toString(),
        zone: json["zone"]?.toString(),
        latitude: json["latitude"]?.toString(),
        longitude: json["longitude"]?.toString(),
        driverStatus: json["driver_status"]?.toString(),
        bookingStatus: json["booking_status"]?.toString(),
        sessionStatus: json["session_status"]?.toString(),
        lastLoginAt: json["last_login_at"]?.toString(),
        hasPda: json["has_pda"] == true || json["has_pda"] == 1 || json["has_pda"] == "1",
        subsidiaryId: json["subsidiary_id"] != null
            ? int.tryParse(json["subsidiary_id"].toString())
            : null,
        vehicleType: json["vehicle_type"]?.toString(),
        vehicleNo: json["vehicle_no"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "callsign": callsign,
        "zone": zone,
        "latitude": latitude,
        "longitude": longitude,
        "driver_status": driverStatus,
        "booking_status": bookingStatus,
        "session_status": sessionStatus,
        "last_login_at": lastLoginAt,
        "has_pda": hasPda,
        "subsidiary_id": subsidiaryId,
        "vehicle_type": vehicleType,
        "vehicle_no": vehicleNo,
      };
}
