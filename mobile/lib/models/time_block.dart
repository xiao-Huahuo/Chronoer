import 'package:flutter/material.dart';

enum TimeStatus {
  none(0, "未知", Colors.grey),
  planning(1, "计划中", Colors.blue),
  completed(2, "已完成", Colors.green),
  deserted(3, "已废弃", Colors.grey),
  timeout(4, "超时", Colors.red);

  final int value;
  final String label;
  final Color color;

  const TimeStatus(this.value, this.label, this.color);

  static TimeStatus fromValue(int value) {
    return TimeStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TimeStatus.none,
    );
  }
}

class TimeBlock {
  final int? id;
  final int? uid;
  final String title;
  final String content;
  final String comment;
  final String tag;
  final String color;
  final DateTime? timeFrom; // 允许为空
  final DateTime? timeTo;   // 允许为空
  final TimeStatus status;
  final bool hasAlarm; // 新增：是否开启闹钟提醒

  TimeBlock({
    this.id,
    this.uid,
    required this.title,
    required this.content,
    required this.comment,
    required this.tag,
    required this.color,
    this.timeFrom, // 可选
    this.timeTo,   // 可选
    required this.status,
    this.hasAlarm = false, // 默认为 false
  });

  factory TimeBlock.fromJson(Map<String, dynamic> json) {
    return TimeBlock(
      id: json['id'],
      uid: json['uid'],
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      comment: json['comment'] ?? '',
      tag: json['tag'] ?? '',
      color: json['color'] ?? '#FFFFFF',
      // 解析可能为空的时间
      timeFrom: json['time_from'] != null ? DateTime.parse(json['time_from']) : null,
      timeTo: json['time_to'] != null ? DateTime.parse(json['time_to']) : null,
      status: TimeStatus.fromValue(json['status'] ?? 0),
      hasAlarm: json['has_alarm'] ?? false, // 解析后端字段
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'content': content,
      'comment': comment,
      'tag': tag,
      'color': color,
      // 序列化可能为空的时间
      'time_from': timeFrom?.toIso8601String(),
      'time_to': timeTo?.toIso8601String(),
      'status': status.value,
      'has_alarm': hasAlarm, // 序列化后端字段
    };
  }
  
  TimeBlock copyWith({
    String? title,
    String? content,
    String? comment,
    String? tag,
    String? color,
    DateTime? timeFrom,
    DateTime? timeTo,
    TimeStatus? status,
    bool? hasAlarm,
  }) {
    return TimeBlock(
      id: this.id,
      uid: this.uid,
      title: title ?? this.title,
      content: content ?? this.content,
      comment: comment ?? this.comment,
      tag: tag ?? this.tag,
      color: color ?? this.color,
      timeFrom: timeFrom ?? this.timeFrom,
      timeTo: timeTo ?? this.timeTo,
      status: status ?? this.status,
      hasAlarm: hasAlarm ?? this.hasAlarm,
    );
  }
}