import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sys_config_provider.dart';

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
                _showTodoSettingsDialog(context, provider);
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

  void _showTodoSettingsDialog(BuildContext context, SysConfigProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Consumer<SysConfigProvider>(
          builder: (context, provider, _) {
            final config = provider.config;
            if (config == null) return const SizedBox();

            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '待办插件设置',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  const Text('待办样貌'),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'list', label: Text('清单')),
                      ButtonSegment(value: 'banner', label: Text('横幅')),
                      ButtonSegment(value: 'grid', label: Text('方块')),
                    ],
                    selected: {config.todoLayout == 'block' ? 'grid' : config.todoLayout},
                    onSelectionChanged: (Set<String> newSelection) {
                      String newLayout = newSelection.first;
                      // 如果选择的是 grid，后端可能需要 block，这里保持一致性，假设后端接受 grid 或 block
                      // 如果后端只接受 block，这里需要转换
                      if (newLayout == 'grid') newLayout = 'block'; 
                      provider.updateConfig(todoLayout: newLayout);
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('显示已完成待办'),
                    value: config.todoShowCompleted,
                    onChanged: (bool value) {
                      provider.updateConfig(todoShowCompleted: value);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}