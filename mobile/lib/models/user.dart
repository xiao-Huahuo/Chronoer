class User {
  final int uid;
  final String uname;
  final String email;
  final String? phone;
  final int access;
  final DateTime createdTime;
  final DateTime lastLogin;

  User({
    required this.uid,
    required this.uname,
    required this.email,
    this.phone,
    required this.access,
    required this.createdTime,
    required this.lastLogin,
  });

  // 从 JSON 解析
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      uid: json['uid'],
      uname: json['uname'],
      email: json['email'],
      phone: json['phone'],
      access: json['access'], // 注意：后端可能是 int 或 String，视情况调整
      createdTime: DateTime.parse(json['created_time']),
      lastLogin: DateTime.parse(json['last_login']),
    );
  }

  // 转为 JSON
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'uname': uname,
      'email': email,
      'phone': phone,
      'access': access,
      'created_time': createdTime.toIso8601String(),
      'last_login': lastLogin.toIso8601String(),
    };
  }
}