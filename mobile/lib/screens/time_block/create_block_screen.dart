import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/time_block_provider.dart';
import '../../models/time_block.dart';

class CreateBlockScreen extends StatefulWidget {
  final TimeBlock? existingBlock; // 如果有值，则是编辑模式

  const CreateBlockScreen({super.key, this.existingBlock});

  @override
  State<CreateBlockScreen> createState() => _CreateBlockScreenState();
}

class _CreateBlockScreenState extends State<CreateBlockScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _tagController;
  
  late DateTime _startTime;
  late DateTime _endTime;
  late String _selectedColor;
  late TimeStatus _selectedStatus;

  bool get isEditing => widget.existingBlock != null;

  @override
  void initState() {
    super.initState();
    final block = widget.existingBlock;
    
    _titleController = TextEditingController(text: block?.title ?? "");
    _contentController = TextEditingController(text: block?.content ?? "");
    _tagController = TextEditingController(text: block?.tag ?? "");
    
    _startTime = block?.timeFrom ?? DateTime.now();
    _endTime = block?.timeTo ?? DateTime.now().add(const Duration(hours: 1));
    _selectedColor = block?.color ?? "#3498db";
    _selectedStatus = block?.status ?? TimeStatus.planning;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime(bool isStart) async {
    final initialDate = isStart ? _startTime : _endTime;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDate),
      );
      
      if (time != null) {
        setState(() {
          final newDateTime = DateTime(
            date.year, date.month, date.day, time.hour, time.minute
          );
          if (isStart) {
            _startTime = newDateTime;
            if (_endTime.isBefore(_startTime)) {
              _endTime = _startTime.add(const Duration(hours: 1));
            }
          } else {
            _endTime = newDateTime;
          }
        });
      }
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      final provider = Provider.of<TimeBlockProvider>(context, listen: false);
      bool success;

      if (isEditing) {
        // 编辑模式
        // 构建更新字典 (只传修改的字段，或者全传也行，后端支持部分更新)
        final updates = {
          'title': _titleController.text,
          'content': _contentController.text,
          'tag': _tagController.text,
          'color': _selectedColor,
          'time_from': _startTime.toIso8601String(),
          'time_to': _endTime.toIso8601String(),
          'status': _selectedStatus.value,
        };
        
        success = await provider.editBlock(widget.existingBlock!.id!, updates);
      } else {
        // 创建模式
        final newBlock = TimeBlock(
          title: _titleController.text,
          content: _contentController.text,
          comment: "",
          tag: _tagController.text,
          color: _selectedColor,
          timeFrom: _startTime,
          timeTo: _endTime,
          status: _selectedStatus,
        );
        success = await provider.addBlock(newBlock);
      }

      if (success && mounted) {
        Navigator.pop(context);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEditing ? "修改失败" : "创建失败")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? "编辑日程" : "新建日程")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: "标题"),
                validator: (v) => v!.isEmpty ? "请输入标题" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(labelText: "内容详情"),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tagController,
                decoration: const InputDecoration(labelText: "标签"),
              ),
              const SizedBox(height: 24),
              
              // 状态选择 (仅编辑模式显示，或者创建时也可以选)
              DropdownButtonFormField<TimeStatus>(
                value: _selectedStatus,
                decoration: const InputDecoration(labelText: "状态"),
                items: TimeStatus.values.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(status.label, style: TextStyle(color: status.color)),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedStatus = val!),
              ),
              const SizedBox(height: 16),

              ListTile(
                title: const Text("开始时间"),
                trailing: Text(dateFormat.format(_startTime)),
                onTap: () => _selectDateTime(true),
              ),
              ListTile(
                title: const Text("结束时间"),
                trailing: Text(dateFormat.format(_endTime)),
                onTap: () => _selectDateTime(false),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text("保存"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}