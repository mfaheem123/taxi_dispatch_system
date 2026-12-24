import 'dart:convert';

LiveCallsResponseModel liveCallsResponseModelFromJson(String str) =>
    LiveCallsResponseModel.fromJson(json.decode(str));

String liveCallsResponseModelToJson(LiveCallsResponseModel data) =>
    json.encode(data.toJson());

class LiveCallsResponseModel {
  bool? status;
  int? count;
  List<LiveCallItem>? liveCalls;

  LiveCallsResponseModel({
    this.status,
    this.count,
    this.liveCalls,
  });

  factory LiveCallsResponseModel.fromJson(Map<String, dynamic> json) =>
      LiveCallsResponseModel(
        status: json["status"],
        count: json["count"],
        liveCalls: json["live_calls"] == null
            ? []
            : List<LiveCallItem>.from(
                json["live_calls"]!.map((x) => LiveCallItem.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "count": count,
        "live_calls": liveCalls == null
            ? []
            : List<dynamic>.from(liveCalls!.map((x) => x.toJson())),
      };
}

class LiveCallItem {
  String? id;
  int? companyId;
  String? callId;
  String? dialledNumber;
  String? extension;
  String? callerId;
  String? status;
  String? time;
  String? datetime;
  String? formattedTime;
  String? customer;

  LiveCallItem({
    this.id,
    this.companyId,
    this.callId,
    this.dialledNumber,
    this.extension,
    this.callerId,
    this.status,
    this.time,
    this.datetime,
    this.formattedTime,
    this.customer,
  });

  factory LiveCallItem.fromJson(Map<String, dynamic> json) => LiveCallItem(
        id: json["id"]?.toString(),
        companyId: json["company_id"],
        callId: json["call_id"]?.toString(),
        dialledNumber: json["dialled_number"]?.toString(),
        extension: json["extension"]?.toString(),
        callerId: json["caller_id"]?.toString(),
        status: json["status"]?.toString(),
        time: json["time"]?.toString(),
        datetime: json["datetime"]?.toString(),
        formattedTime: json["formatted_time"]?.toString(),
        customer: json["customer"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "company_id": companyId,
        "call_id": callId,
        "dialled_number": dialledNumber,
        "extension": extension,
        "caller_id": callerId,
        "status": status,
        "time": time,
        "datetime": datetime,
        "formatted_time": formattedTime,
        "customer": customer,
      };
}
