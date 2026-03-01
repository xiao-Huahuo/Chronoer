class SysConfig {
  final int uid;
  final String theme;
  final String language;
  final String todoLayout;
  final bool todoShowCompleted;

  SysConfig({
    required this.uid,
    required this.theme,
    required this.language,
    required this.todoLayout,
    required this.todoShowCompleted,
  });

  factory SysConfig.fromJson(Map<String, dynamic> json) {
    return SysConfig(
      uid: json['user_id'] ?? json['uid'], // 兼容后端可能返回 user_id 或 uid
      theme: json['theme'] ?? 'light',
      language: json['language'] ?? 'zh-CN',
      todoLayout: json['todo_layout'] ?? 'list',
      todoShowCompleted: json['todo_show_completed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'theme': theme,
      'language': language,
      'todo_layout': todoLayout,
      'todo_show_completed': todoShowCompleted,
    };
  }

  // 用于更新部分字段的 copyWith
  SysConfig copyWith({
    int? uid,
    String? theme,
    String? language,
    String? todoLayout,
    bool? todoShowCompleted,
  }) {
    return SysConfig(
      uid: uid ?? this.uid,
      theme: theme ?? this.theme,
      language: language ?? this.language,
      todoLayout: todoLayout ?? this.todoLayout,
      todoShowCompleted: todoShowCompleted ?? this.todoShowCompleted,
    );
  }
}