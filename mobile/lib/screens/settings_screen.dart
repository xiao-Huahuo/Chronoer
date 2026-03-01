import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sys_config_provider.dart';
import 'time_block/time_block_list_screen.dart'; // 引入 TimeBlockListScreen 以复用 TodoSettingsScreen

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('系统设置'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 16),
          _buildSectionHeader(context, '插件设置'),
          _buildTodoSettings(context),
          // 这里可以添加其他设置，如 Theme, Language 等
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _buildTodoSettings(BuildContext context) {
    return Consumer<SysConfigProvider>(
      builder: (context, provider, _) {
        final config = provider.config;
        if (config == null) return const SizedBox(); // 加载中或失败暂不显示

        return Column(
          children: [
            ListTile(
              title: const Text('待办插件设置'),
              subtitle: Text('当前样式: ${_getLayoutName(config.todoLayout)}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // 直接跳转到独立的待办插件设置页面
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TodoSettingsScreen()),
                );
              },
            ),
          ],
        );
      },
    );
  }

  String _getLayoutName(String layout) {
    switch (layout) {
      case 'list':
        return '清单样式';
      case 'banner':
        return '横幅模式';
      case 'block':
      case 'grid':
        return '方块模式';
      default:
        return '未知';
    }
  }
}
