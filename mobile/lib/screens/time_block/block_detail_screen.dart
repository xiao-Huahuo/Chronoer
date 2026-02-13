import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/time_block.dart';
import '../../providers/time_block_provider.dart';
import 'create_block_screen.dart';

class BlockDetailScreen extends StatelessWidget {
  final TimeBlock block;

  const BlockDetailScreen({super.key, required this.block});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text("日程详情"),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateBlockScreen(existingBlock: block),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              block.title,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _parseColor(block.color),
                  ),
            ),
            const SizedBox(height: 8),
            
            _buildStatusChip(block.status),
            const SizedBox(height: 24),

            // 处理时间为空的情况
            _buildInfoRow(
              Icons.access_time, 
              "开始时间", 
              block.timeFrom != null ? dateFormat.format(block.timeFrom!) : "不限时"
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.access_time_filled, 
              "结束时间", 
              block.timeTo != null ? dateFormat.format(block.timeTo!) : "不限时"
            ),
            const SizedBox(height: 24),

            _buildInfoRow(Icons.tag, "标签", block.tag.isEmpty ? "无" : block.tag),
            const SizedBox(height: 24),

            const Text("内容详情", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                block.content.isEmpty ? "无内容" : block.content,
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            ),
            
            const SizedBox(height: 24),
            
            if (block.comment.isNotEmpty) ...[
              const Text("备注", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(block.comment, style: TextStyle(color: Colors.grey[600])),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(width: 8),
        Text("$label: ", style: const TextStyle(color: Colors.grey)),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
      ],
    );
  }

  Widget _buildStatusChip(TimeStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: status.color),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: status.color, fontWeight: FontWeight.bold),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("确认删除?"),
        content: const Text("删除后无法恢复"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("取消")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("删除", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      if (!context.mounted) return;
      await Provider.of<TimeBlockProvider>(context, listen: false).removeBlock(block.id!);
      if (context.mounted) {
        Navigator.pop(context);
      }
    }
  }

  Color _parseColor(String hexColor) {
    try {
      hexColor = hexColor.toUpperCase().replaceAll("#", "");
      if (hexColor.length == 6) {
        hexColor = "FF$hexColor";
      }
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return Colors.black;
    }
  }
}