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

class _TimeBlockListScreenState extends State<TimeBlockListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _navigateToDetail(TimeBlock block) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BlockDetailScreen(block: block)),
    ).then((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  void _navigateToEdit(TimeBlock block) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateBlockScreen(existingBlock: block)),
    ).then((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  Widget _buildTab(String text, int index) {
    final isSelected = _tabController.index == index;
    return Tab(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5858BC) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey.withOpacity(0.2),
          ),
        ),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
            child: Text(text),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的日程'),
        // 移除 bottom 属性，避免类型错误
      ),
      body: Column(
        children: [
          // 将 TabBar 放在 body 的顶部
          Container(
            color: Theme.of(context).appBarTheme.backgroundColor, // 保持背景一致
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, child) {
                return TabBar(
                  controller: _tabController,
                  indicator: const BoxDecoration(),
                  dividerColor: Colors.transparent,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8.0),
                  isScrollable: false,
                  tabs: [
                    _buildTab("总览", 0),
                    _buildTab("事件", 1),
                    _buildTab("计划", 2),
                  ],
                );
              },
            ),
          ),
          
          // TabBarView 需要 Expanded
          Expanded(
            child: Consumer<TimeBlockProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.blocks.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.errorMessage != null && provider.blocks.isEmpty) {
                  return Center(child: Text('出错了: ${provider.errorMessage}'));
                }

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(provider.blocks),
                    _buildList(provider.blocks.where((b) => b.tag == "事件").toList()),
                    _buildList(provider.blocks.where((b) => b.tag == "计划").toList()),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<TimeBlock> blocks) {
    if (blocks.isEmpty) {
      return const Center(child: Text('暂无数据'));
    }
    
    return RefreshIndicator(
      onRefresh: () => Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks(),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: blocks.length,
        itemBuilder: (context, index) {
          final block = blocks[index];
          return _buildBlockItem(block);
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
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(24)),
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
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(24)),
            ),
          ],
        ),
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            leading: CircleAvatar(
              backgroundColor: _parseColor(block.color).withOpacity(0.2),
              child: Text(
                block.tag.isNotEmpty ? block.tag[0] : "?", 
                style: TextStyle(color: _parseColor(block.color), fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(block.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(block.content, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      "${dateFormat.format(block.timeFrom)} - ${dateFormat.format(block.timeTo)}",
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 12, color: status.color, fontWeight: FontWeight.bold),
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