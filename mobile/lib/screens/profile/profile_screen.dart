import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../settings_screen.dart'; // 引入设置页面

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    if (user == null) {
      return const Center(child: Text("未登录"));
    }

    return Scaffold(
      // 移除 AppBar，使用自定义 Header
      body: Column(
        children: [
          // 顶部渐变 Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 60, bottom: 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE0F7FA), // 极浅青蓝 (Cyan 50)
                  Color(0xFF87CEFA), // 浅蓝色 (LightSkyBlue)
                  Color(0xFF5858BC), // 晶蓝色 (Crystal Blue)
                  Color(0xFF002059), // 深蓝 (Deep Blue)
                ],
                stops: [0.0, 0.3, 0.7, 1.0], // 非均匀分布，增强层次感
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              children: [
                // 头像
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.3),
                  ),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Text(
                      user.uname.isNotEmpty ? user.uname[0].toUpperCase() : "U",
                      style: const TextStyle(fontSize: 40, color: Color(0xFF002059), fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // 用户名
                Text(
                  user.uname,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                // 邮箱
                Text(
                  user.email,
                  style: const TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),
          
          // 信息列表
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildInfoCard(context, [
                  _buildInfoTile(Icons.phone, "手机号", user.phone ?? "未绑定"),
                  const Divider(height: 1),
                  _buildInfoTile(Icons.access_time, "注册时间", dateFormat.format(user.createdTime)),
                  const Divider(height: 1),
                  _buildInfoTile(Icons.login, "上次登录", dateFormat.format(user.lastLogin)),
                ]),

                const SizedBox(height: 16),

                // 系统设置入口
                _buildSettingsCard(context),

                const SizedBox(height: 30),
                
                // 退出登录按钮
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text("确认退出?"),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("取消")),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("退出", style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        if (!context.mounted) return;
                        await Provider.of<AuthProvider>(context, listen: false).logout();
                      }
                    },
                    icon: const Icon(Icons.logout, color: Colors.white),
                    label: const Text("退出登录", style: TextStyle(color: Colors.white, fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, List<Widget> children) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(children: children),
      ),
    );
  }
  
  Widget _buildSettingsCard(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF00E2DC).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.settings, color: Color(0xFF00E2DC), size: 20),
        ),
        title: const Text("系统设置", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF002059))),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SettingsScreen()),
          );
        },
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF00E2DC).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF00E2DC), size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
      trailing: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF002059))),
    );
  }
}