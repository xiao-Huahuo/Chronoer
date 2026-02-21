class ScheduleRule {
  final int? rid;
  final int? sid;
  final String cycleType;
  final String? cycleValues;
  final String? dayTimeFrom;
  final String? dayTimeTo;
  final String title;
  final String content;
  final String comment;
  final String tag;
  final String color;
  final bool hasAlarm;

  ScheduleRule({
    this.rid,
    this.sid,
    this.cycleType = "once",
    this.cycleValues,
    this.dayTimeFrom,
    this.dayTimeTo,
    required this.title,
    required this.content,
    required this.comment,
    required this.tag,
    required this.color,
    this.hasAlarm = false,
  });

  factory ScheduleRule.fromJson(Map<String, dynamic> json) {
    return ScheduleRule(
      rid: json['rid'],
      sid: json['sid'],
      cycleType: json['cycle_type'] ?? "once",
      cycleValues: json['cycle_values'],
      dayTimeFrom: json['day_time_from'],
      dayTimeTo: json['day_time_to'],
      title: json['title'] ?? "",
      content: json['content'] ?? "",
      comment: json['comment'] ?? "",
      tag: json['tag'] ?? "",
      color: json['color'] ?? "#FFFFFF",
      hasAlarm: json['has_alarm'] ?? false,
    );
  }
  
  String get timeDisplay {
    if (dayTimeFrom != null && dayTimeTo != null) {
      // 截取 HH:mm
      final start = dayTimeFrom!.length >= 5 ? dayTimeFrom!.substring(0, 5) : dayTimeFrom;
      final end = dayTimeTo!.length >= 5 ? dayTimeTo!.substring(0, 5) : dayTimeTo;
      return "$start - $end";
    }
    return "全天";
  }
  
  String get cycleDisplay {
    switch (cycleType) {
      case "daily": return "每天";
      case "weekly": return "每周 ${cycleValues ?? ''}";
      case "monthly": return "每月 ${cycleValues ?? ''}日";
      case "once": return "一次性";
      default: return cycleType;
    }
  }
}

class Schedule {
  final int? sid;
  final int? uid;
  final String title;
  final String? description;
  final String color;
  final String tag;
  final int totalRules;
  final int totalTimeblocks;
  final int completed;
  final List<ScheduleRule> rules;

  Schedule({
    this.sid,
    this.uid,
    required this.title,
    this.description,
    required this.color,
    required this.tag,
    this.totalRules = 0,
    this.totalTimeblocks = 0,
    this.completed = 0,
    this.rules = const [],
  });

  factory Schedule.fromJson(Map<String, dynamic> json) {
    var rulesList = <ScheduleRule>[];
    if (json['generated_rules'] != null) {
      rulesList = (json['generated_rules'] as List)
          .map((e) => ScheduleRule.fromJson(e))
          .toList();
    }

    return Schedule(
      sid: json['sid'],
      uid: json['uid'],
      title: json['title'] ?? "",
      description: json['description'],
      color: json['color'] ?? "#FFFFFF",
      tag: json['tag'] ?? "",
      totalRules: json['total_rules'] ?? 0,
      totalTimeblocks: json['total_timeblocks'] ?? 0,
      completed: json['completed'] ?? 0,
      rules: rulesList,
    );
  }
}