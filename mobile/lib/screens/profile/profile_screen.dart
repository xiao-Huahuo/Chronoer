import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';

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
      appBar: AppBar(title: const Text("个人中心")),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 32),
            // 头像区域
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Theme.of(context).primaryColor,
                child: Text(
                  user.uname.isNotEmpty ? user.uname[0].toUpperCase() : "U",
                  style: const TextStyle(fontSize: 40, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 用户名
            Text(
              user.uname,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // 邮箱
            Text(
              user.email,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 32),

            // 信息列表
            _buildInfoTile(Icons.phone, "手机号", user.phone ?? "未绑定"),
            _buildInfoTile(Icons.access_time, "注册时间", dateFormat.format(user.createdTime)),
            _buildInfoTile(Icons.login, "上次登录", dateFormat.format(user.lastLogin)),
            
            const SizedBox(height: 32),
            
            // 退出登录按钮
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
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
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("退出")),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      if (!context.mounted) return;
                      await Provider.of<AuthProvider>(context, listen: false).logout();
                      // 登出后，AuthWrapper 会自动检测到状态变化并跳转回登录页，无需手动 push
                    }
                  },
                  icon: const Icon(Icons.logout, color: Colors.white),
                  label: const Text("退出登录", style: TextStyle(color: Colors.white, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey),
      title: Text(title),
      trailing: Text(value, style: const TextStyle(fontSize: 16)),
    );
  }
}