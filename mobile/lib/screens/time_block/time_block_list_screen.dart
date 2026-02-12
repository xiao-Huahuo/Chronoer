import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../providers/time_block_provider.dart';
import '../../models/time_block.dart';
import 'create_block_screen.dart';
import 'block_detail_screen.dart';

class TimeBlockListScreen extends StatefulWidget {
  const TimeBlockListScreen({super.key});

  @override
  State<TimeBlockListScreen> createState() => _TimeBlockListScreenState();
}

class _TimeBlockListScreenState extends State<TimeBlockListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  void _navigateToDetail(TimeBlock block) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BlockDetailScreen(block: block)),
    ).then((_) {
      // 从详情页返回后刷新列表 (因为可能在详情页里删除了)
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  void _navigateToEdit(TimeBlock block) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateBlockScreen(existingBlock: block)),
    ).then((_) {
      // 从编辑页返回后刷新列表
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的日程')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateBlockScreen()),
          ).then((_) {
             Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
          });
        },
        child: const Icon(Icons.add),
      ),
      body: Consumer<TimeBlockProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.blocks.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.errorMessage != null && provider.blocks.isEmpty) {
            return Center(child: Text('出错了: ${provider.errorMessage}'));
          }

          if (provider.blocks.isEmpty) {
            return const Center(child: Text('暂无日程，快去创建吧！'));
          }

          return RefreshIndicator(
            onRefresh: () => provider.fetchBlocks(),
            child: ListView.builder(
              itemCount: provider.blocks.length,
              itemBuilder: (context, index) {
                final block = provider.blocks[index];
                return _buildBlockItem(block);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildBlockItem(TimeBlock block) {
    final dateFormat = DateFormat('MM-dd HH:mm');
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Slidable(
        key: Key(block.id.toString()),
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          children: [
            SlidableAction(
              onPressed: (context) => _navigateToDetail(block),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              icon: Icons.info,
              label: '详情',
            ),
            SlidableAction(
              onPressed: (context) => _navigateToEdit(block),
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              icon: Icons.edit,
              label: '修改',
            ),
            SlidableAction(
              onPressed: (context) => _confirmDelete(block),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              icon: Icons.delete,
              label: '删除',
            ),
          ],
        ),
        child: Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _parseColor(block.color),
              child: Text(block.tag.isNotEmpty ? block.tag[0] : "?", style: const TextStyle(color: Colors.white)),
            ),
            title: Text(block.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(block.content, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  "${dateFormat.format(block.timeFrom)} - ${dateFormat.format(block.timeTo)}",
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            trailing: _buildStatusChip(block.status),
            onTap: () => _navigateToDetail(block),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(TimeBlock block) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("确认删除?"),
        content: Text("确定要删除 '${block.title}' 吗？"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("取消")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("删除", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      await Provider.of<TimeBlockProvider>(context, listen: false).removeBlock(block.id!);
    }
  }

  Widget _buildStatusChip(TimeStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 12, color: status.color),
      ),
    );
  }

  Color _parseColor(String hexColor) {
    try {
      hexColor = hexColor.toUpperCase().replaceAll("#", "");
      if (hexColor.length == 6) {
        hexColor = "FF$hexColor";
      }
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return Colors.blue;
    }
  }
}