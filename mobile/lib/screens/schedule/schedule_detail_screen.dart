import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../models/schedule.dart';
import '../../../providers/schedule_provider.dart';
import '../time_block/widgets/time_picker_sheet.dart'; // 复用时间选择器

class ScheduleDetailScreen extends StatefulWidget {
  final Schedule schedule;

  const ScheduleDetailScreen({super.key, required this.schedule});

  @override
  State<ScheduleDetailScreen> createState() => _ScheduleDetailScreenState();
}

class _ScheduleDetailScreenState extends State<ScheduleDetailScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  DateTime? _terminationTime;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.schedule.title);
    _descController = TextEditingController(text: widget.schedule.description ?? "");
    // 这里假设 Schedule 模型里还没有 terminationTime 字段的解析，暂时先模拟一下或者留空
    // 如果模型里有了，就用 widget.schedule.terminationTime
    _terminationTime = null; 
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (widget.schedule.sid == null) return;

    final updates = {
      'title': _titleController.text,
      'description': _descController.text,
      // 如果有 terminationTime，也应该传回去
      // 'termination_time': _terminationTime?.toIso8601String(),
    };

    final success = await Provider.of<ScheduleProvider>(context, listen: false)
        .updateSchedule(widget.schedule.sid!, updates);

    if (success) {
      setState(() {
        _isEditing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("保存成功")));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("保存失败")));
      }
    }
  }

  Future<void> _deleteSchedule() async {
    if (widget.schedule.sid == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("删除计划"),
        content: const Text("确定要删除这个计划吗？\n该计划下的所有规则和待办都将被删除。"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("取消", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("删除", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final success = await Provider.of<ScheduleProvider>(context, listen: false)
          .deleteSchedule(widget.schedule.sid!);
      
      if (success && mounted) {
        Navigator.pop(context); // 退出详情页
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("删除失败")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 使用 Selector 监听特定 Schedule 的变化
    return Selector<ScheduleProvider, Schedule?>(
      selector: (context, provider) {
        try {
          return provider.schedules.firstWhere((s) => s.sid == widget.schedule.sid);
        } catch (e) {
          return null; // 如果找不到（比如被删除了），返回 null
        }
      },
      builder: (context, schedule, child) {
        // 如果 schedule 为 null，说明被删除了，或者数据异常
        // 这种情况下通常应该退出页面，或者显示错误
        if (schedule == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 解析计划颜色
        final scheduleColor = _parseColor(schedule.color);
        // 主题色
        const themeColor = Color(0xFF5858BC);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
            // 移除默认标题
            title: null,
            // 右上角删除按钮
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: _deleteSchedule,
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. 大标题 + 编辑按钮 (左上角)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 标题 (自适应宽度)
                    Flexible(
                      child: _buildEditableField(
                        controller: _titleController,
                        label: "计划标题",
                        // 移除加粗，字体大小 36
                        style: const TextStyle(fontSize: 36, color: Colors.black),
                        currentValue: schedule.title, // 传入当前值用于显示
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 编辑/保存按钮 (紧跟标题)
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        _isEditing ? Icons.check : Icons.edit,
                        size: 20, // 小符号
                        color: _isEditing ? themeColor : Colors.grey, // 编辑时主题色，平时灰色
                      ),
                      onPressed: () {
                        if (_isEditing) {
                          _saveChanges();
                        } else {
                          setState(() {
                            _isEditing = true;
                            // 进入编辑模式时，重置 Controller 的值为最新数据
                            _titleController.text = schedule.title;
                            _descController.text = schedule.description ?? "";
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. 标签区
                Wrap(
                  spacing: 8,
                  children: [
                    _buildTagChip(schedule.tag, themeColor),
                    _buildTagChip("进行中", themeColor), // 示例状态标签也改为主题色
                  ],
                ),
                const SizedBox(height: 24),

                // 3. 主要信息卡片 (Stack 布局，为了放置右下角圆点)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        // 移除 BoxShadow
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 描述
                          _buildEditableField(
                            controller: _descController,
                            label: "计划描述",
                            maxLines: 3,
                            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                            currentValue: schedule.description ?? "", // 传入当前值
                          ),
                          const SizedBox(height: 24),

                          // 统计数据 (数字统一使用主题色)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatItem("已完成", "${schedule.completed}", themeColor),
                              _buildStatItem("总规则", "${schedule.totalRules}", themeColor),
                              _buildStatItem("总生成", "${schedule.totalTimeblocks}", themeColor),
                            ],
                          ),
                          
                          // 终止时间 (仅在有值或编辑模式下显示)
                          if (_terminationTime != null || _isEditing) ...[
                            const SizedBox(height: 24),
                            InkWell(
                              onTap: _isEditing ? () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: _terminationTime ?? DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(2030),
                                );
                                if (date != null) {
                                  setState(() {
                                    _terminationTime = date;
                                  });
                                }
                              } : null,
                              child: Row(
                                children: [
                                  const Icon(Icons.event_busy, size: 20, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(
                                    "终止时间: ",
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                  Text(
                                    _terminationTime != null 
                                        ? DateFormat('yyyy-MM-dd').format(_terminationTime!) 
                                        : "-",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _isEditing ? themeColor : Colors.black,
                                    ),
                                  ),
                                  if (_isEditing)
                                    const Icon(Icons.edit, size: 16, color: themeColor),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    
                    // 颜色圆点 (仅在编辑模式显示，位于右下角)
                    if (_isEditing)
                      Positioned(
                        bottom: -8,
                        right: -8,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: scheduleColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 24),
                const Text(
                  "日程规则",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                ),
                const SizedBox(height: 12),

                // 4. 规则列表
                ...schedule.rules.map((rule) => _buildRuleItem(rule, themeColor)),
                
                // 底部留白
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTagChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color, // 背景改为主题色
        borderRadius: BorderRadius.circular(16),
        // 移除边框
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold), // 字体加大到 14，白色
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
        ),
      ],
    );
  }

  Widget _buildEditableField({
    required TextEditingController controller,
    required String label,
    TextStyle? style,
    int maxLines = 1,
    required String currentValue, // 新增：传入当前值
  }) {
    if (_isEditing) {
      return TextField(
        controller: controller,
        maxLines: maxLines,
        style: style?.copyWith(fontSize: style.fontSize != null ? style.fontSize! * 0.8 : 16), // 编辑模式下稍微缩小字体以适应输入框
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      );
    } else {
      return Text(
        currentValue.isEmpty ? "暂无$label" : currentValue, // 使用 currentValue 而不是 controller.text
        style: style,
      );
    }
  }

  Widget _buildRuleItem(ScheduleRule rule, Color themeColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // 移除 BoxShadow
      ),
      child: Row(
        children: [
          // 左侧颜色条 (使用主题色)
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: themeColor, // 主题色
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          
          // 中间内容
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rule.title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black),
                ),
                const SizedBox(height: 2),
                Text(
                  rule.content,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.repeat, size: 12, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(
                      "${rule.cycleDisplay} • ${rule.timeDisplay}",
                      style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // 右侧箭头
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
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
      return const Color(0xFF5858BC); // 默认主题色
    }
  }
}