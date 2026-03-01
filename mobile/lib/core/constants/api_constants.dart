class ApiConstants {
  // Android 模拟器访问本机 localhost 必须用 10.0.2.2
  // 如果是真机调试，需要填你电脑的局域网 IP (例如 192.168.1.x)
  static const String baseUrl = "http://10.0.2.2:8080";
  
  // Auth
  static const String login = "/login/";
  static const String register = "/users/";
  static const String me = "/users/me";
  
  // TimeBlock
  static const String timeBlocks = "/time/";
  static const String timeBlockSearch = "/time/search";
  
  // Schedule
  static const String schedule = "/schedule/";
  static const String scheduleSearch = "/schedule/search";
  
  // Stats
  static const String statsDaily = "/stats/daily-time-distribution";
  static const String statsWorkTrend = "/stats/working-duration";
  static const String statsTodayProgress = "/stats/today-progress";
  
  // Settings
  static const String settings = "/settings/";
}