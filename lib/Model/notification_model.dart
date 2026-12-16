import 'dart:convert';

NotificationResponseModel notificationResponseModelFromJson(String str) =>
    NotificationResponseModel.fromJson(json.decode(str));

String notificationResponseModelToJson(NotificationResponseModel data) =>
    json.encode(data.toJson());

class NotificationResponseModel {
  bool? status;
  int? count;
  List<AppNotificationItem>? notifications;

  NotificationResponseModel({
    this.status,
    this.count,
    this.notifications,
  });

  factory NotificationResponseModel.fromJson(Map<String, dynamic> json) =>
      NotificationResponseModel(
        status: json["status"],
        count: json["count"],
        notifications: json["notifications"] == null
            ? []
            : List<AppNotificationItem>.from(
                json["notifications"]!.map((x) => AppNotificationItem.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "count": count,
        "notifications": notifications == null
            ? []
            : List<dynamic>.from(notifications!.map((x) => x.toJson())),
      };
}

class AppNotificationItem {
  int? id;
  String? datetime;
  String? title;
  String? body;
  bool? read;
  dynamic icon;
  String? data;
  dynamic clickAction;

  AppNotificationItem({
    this.id,
    this.datetime,
    this.title,
    this.body,
    this.read,
    this.icon,
    this.data,
    this.clickAction,
  });

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) =>
      AppNotificationItem(
        id: json["id"],
        datetime: json["datetime"],
        title: json["title"],
        body: json["body"],
        read: json["read"],
        icon: json["icon"],
        data: json["data"],
        clickAction: json["click_action"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "datetime": datetime,
        "title": title,
        "body": body,
        "read": read,
        "icon": icon,
        "data": data,
        "click_action": clickAction,
      };
}
