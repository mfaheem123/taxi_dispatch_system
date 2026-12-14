import 'dart:convert';

CallLogsByStatusModel callLogsByStatusModelFromJson(String str) => CallLogsByStatusModel.fromJson(json.decode(str));

String callLogsByStatusModelToJson(CallLogsByStatusModel data) => json.encode(data.toJson());

class CallLogsByStatusModel {
  bool? status;
  int? count;
  List<CallLogItem>? callLogs;

  CallLogsByStatusModel({
    this.status,
    this.count,
    this.callLogs,
  });

  factory CallLogsByStatusModel.fromJson(Map<String, dynamic> json) => CallLogsByStatusModel(
    status: json["status"],
    count: json["count"],
    callLogs: json["call_logs"] == null
        ? []
        : List<CallLogItem>.from(json["call_logs"]!.map((x) => CallLogItem.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "status": status,
    "count": count,
    "call_logs": callLogs == null ? [] : List<dynamic>.from(callLogs!.map((x) => x.toJson())),
  };
}

class CallLogItem {
  String? id;
  int? companyId;
  String? dialedNumber;
  String? extensionNumber;
  String? callerId;
  String? status;
  String? time;
  String? datetime;
  String? ringingDatetime;
  String? answerDatetime;
  String? hangupDatetime;
  String? customer;

  CallLogItem({
    this.id,
    this.companyId,
    this.dialedNumber,
    this.extensionNumber,
    this.callerId,
    this.status,
    this.time,
    this.datetime,
    this.ringingDatetime,
    this.answerDatetime,
    this.hangupDatetime,
    this.customer,
  });

  factory CallLogItem.fromJson(Map<String, dynamic> json) => CallLogItem(
    id: json["id"]?.toString(),
    companyId: json["company_id"],
    dialedNumber: json["dialed_number"],
    extensionNumber: json["extension_number"],
    callerId: json["caller_id"],
    status: json["status"],
    time: json["time"]?.toString(),
    datetime: json["datetime"],
    ringingDatetime: json["ringing_datetime"],
    answerDatetime: json["answer_datetime"],
    hangupDatetime: json["hangup_datetime"],
    customer: json["customer"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "company_id": companyId,
    "dialed_number": dialedNumber,
    "extension_number": extensionNumber,
    "caller_id": callerId,
    "status": status,
    "time": time,
    "datetime": datetime,
    "ringing_datetime": ringingDatetime,
    "answer_datetime": answerDatetime,
    "hangup_datetime": hangupDatetime,
    "customer": customer,
  };
}
