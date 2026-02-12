class DailyTimeDistributionStats {
  final List<TimeBlockStat> blocks;
  final List<TagSummary> tags;

  DailyTimeDistributionStats({required this.blocks, required this.tags});

  factory DailyTimeDistributionStats.fromJson(Map<String, dynamic> json) {
    return DailyTimeDistributionStats(
      blocks: (json['blocks'] as List).map((e) => TimeBlockStat.fromJson(e)).toList(),
      tags: (json['tags'] as List).map((e) => TagSummary.fromJson(e)).toList(),
    );
  }
}

class TimeBlockStat {
  final String title;
  final String timeFrom;
  final String timeTo;
  final int duration;
  final String color;

  TimeBlockStat({
    required this.title,
    required this.timeFrom,
    required this.timeTo,
    required this.duration,
    required this.color,
  });

  factory TimeBlockStat.fromJson(Map<String, dynamic> json) {
    return TimeBlockStat(
      title: json['title'],
      timeFrom: json['time_from'],
      timeTo: json['time_to'],
      duration: json['duration'],
      color: json['color'],
    );
  }
}

class TagSummary {
  final String tag;
  final int totalMinutes;
  final double percentage;

  TagSummary({
    required this.tag,
    required this.totalMinutes,
    required this.percentage,
  });

  factory TagSummary.fromJson(Map<String, dynamic> json) {
    return TagSummary(
      tag: json['tag'],
      totalMinutes: json['total_minutes'],
      percentage: json['percentage'],
    );
  }
}

class WorkingDurationStats {
  final List<String> dates;
  final List<double> durations;
  final double durationTotal;
  final double durationAverage;

  WorkingDurationStats({
    required this.dates,
    required this.durations,
    required this.durationTotal,
    required this.durationAverage,
  });

  factory WorkingDurationStats.fromJson(Map<String, dynamic> json) {
    return WorkingDurationStats(
      dates: List<String>.from(json['dates']),
      durations: List<double>.from(json['durations']),
      durationTotal: json['duration_total'],
      durationAverage: json['duration_average'],
    );
  }
}

class PlanTodayProcessionStats {
  final int total;
  final double completionRate;
  final int completed;
  final int timeout;
  final int ongoing;
  final int deserted;
  final int unknown;

  PlanTodayProcessionStats({
    required this.total,
    required this.completionRate,
    required this.completed,
    required this.timeout,
    required this.ongoing,
    required this.deserted,
    required this.unknown,
  });

  factory PlanTodayProcessionStats.fromJson(Map<String, dynamic> json) {
    return PlanTodayProcessionStats(
      total: json['total'],
      completionRate: json['completion_rate'],
      completed: json['completed'],
      timeout: json['timeout'],
      ongoing: json['ongoing'],
      deserted: json['deserted'],
      unknown: json['unknown'],
    );
  }
}