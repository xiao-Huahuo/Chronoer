import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/time_block_provider.dart';
import '../../../models/time_block.dart';

class CreateEventDialog extends StatefulWidget {
  const CreateEventDialog({super.key});

  @override
  State<CreateEventDialog> createState() => _CreateEventDialogState();
}

class _CreateEventDialogState extends State<CreateEventDialog> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _commentController = TextEditingController();
  
  bool _isUnlimited = true;
  bool _showDetails = false; // 控制详情和备注的显示
  late DateTime _startTime;
  late DateTime _endTime;
  
  // 统一使用深蓝色 #5858BC
  final Color _unifiedColor = const Color(0xFF5858BC);
  // 新建待办和不限时的颜色略微加深 (基于 #00E2DC 加深)
  final Color _accentColor = const Color(0xFF00C0BA); 

  Color _selectedColor = const Color(0xFF5858BC);
  String _dialogTitle = "新建待办"; 

  final List<Color> _presetColors = [
    const Color(0xFF5858BC),
    const Color(0xFF00E2DC),
    const Color(0xFFFF5733),
    const Color(0xFF2ECC71),
    const Color(0xFFF1C40F),
    const Color(0xFF9B59B6),
    const Color(0xFF34495E),
    const Color(0xFFE74C3C),
  ];

  @override
  void initState() {
    super.initState();
    _startTime = _getNearestTenMinutes(DateTime.now());
    _endTime = _startTime.add(const Duration(hours: 1));
    
    _titleController.addListener(() {
      setState(() {
        _dialogTitle = _titleController.text.isEmpty ? "新建待办" : _titleController.text; 
      });
    });
  }

  DateTime _getNearestTenMinutes(DateTime time) {
    final int minute = time.minute;
    final int remainder = minute % 10;
    final int addMinutes = remainder == 0 ? 0 : (10 - remainder);
    return time.add(Duration(minutes: addMinutes)).copyWith(
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _commentController.dispose();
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

  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (ctx) => _ColorPickerDialog(
        initialColor: _selectedColor,
        presetColors: _presetColors,
        onColorSelected: (color) {
          setState(() {
            _selectedColor = color;
          });
        },
      ),
    );
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      String colorHex = '#${_selectedColor.value.toRadixString(16).substring(2).toUpperCase()}';
      
      final newBlock = TimeBlock(
        title: _titleController.text,
        content: _contentController.text,
        comment: _commentController.text,
        tag: "待办", 
        color: colorHex,
        timeFrom: _isUnlimited ? null : _startTime,
        timeTo: _isUnlimited ? null : _endTime,
        status: TimeStatus.planning,
      );

      final success = await Provider.of<TimeBlockProvider>(context, listen: false).addBlock(newBlock);

      if (mounted) {
        if (success) {
          Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("创建失败")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MM-dd HH:mm');
    final bool isTitleEmpty = _titleController.text.isEmpty;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        _dialogTitle, 
        style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold), // 修改标题颜色为加深后的青色
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _titleController,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: "标题",
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      validator: (v) => v!.isEmpty ? "请输入标题" : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 更多按钮
                  InkWell(
                    onTap: () {
                      setState(() {
                        _showDetails = !_showDetails;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _showDetails ? Icons.expand_less : Icons.more_horiz,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
              
              // 平滑展开详情和备注
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: SizedBox(
                  // 如果不显示详情，高度为0；否则自适应
                  height: _showDetails ? null : 0,
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _contentController,
                        keyboardType: TextInputType.multiline,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: "详情",
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _commentController,
                        decoration: const InputDecoration(
                          labelText: "备注",
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 12),
              
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _isUnlimited = !_isUnlimited;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isUnlimited ? _accentColor : Colors.transparent, // 修改勾选框颜色为加深后的青色
                            border: Border.all(
                              color: _isUnlimited ? _accentColor : Colors.grey, // 修改勾选框边框颜色
                              width: 2,
                            ),
                          ),
                          child: _isUnlimited 
                              ? const Icon(Icons.check, size: 14, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        const Text("不限时"),
                      ],
                    ),
                  ),
                  
                  const Spacer(),
                  
                  InkWell(
                    onTap: _showColorPicker,
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _selectedColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                      ),
                    ),
                  ),
                ],
              ),
              
              // 平滑展开时间选择器
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: SizedBox(
                  height: !_isUnlimited ? null : 0,
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDateTime(true),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("开始", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                    Text(dateFormat.format(_startTime), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDateTime(false),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("结束", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                    Text(dateFormat.format(_endTime), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("取消", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: isTitleEmpty ? null : _save, // 标题为空时禁用按钮
          style: ElevatedButton.styleFrom(
            backgroundColor: _unifiedColor, // 恢复为深蓝色 #5858BC
            disabledBackgroundColor: Colors.grey.shade300, // 禁用时的背景色
            disabledForegroundColor: Colors.grey.shade500, // 禁用时的文字颜色
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text("保存", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

class _ColorPickerDialog extends StatefulWidget {
  final Color initialColor;
  final List<Color> presetColors;
  final ValueChanged<Color> onColorSelected;

  const _ColorPickerDialog({
    required this.initialColor,
    required this.presetColors,
    required this.onColorSelected,
  });

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late Color _currentColor;
  bool _isCustom = false;
  double _r = 0;
  double _g = 0;
  double _b = 0;

  @override
  void initState() {
    super.initState();
    _currentColor = widget.initialColor;
    _r = _currentColor.red.toDouble();
    _g = _currentColor.green.toDouble();
    _b = _currentColor.blue.toDouble();
  }

  void _updateColor() {
    setState(() {
      _currentColor = Color.fromRGBO(_r.toInt(), _g.toInt(), _b.toInt(), 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("选择颜色", style: TextStyle(fontSize: 16)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_isCustom)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ...widget.presetColors.map((color) {
                    return InkWell(
                      onTap: () {
                        widget.onColorSelected(color);
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _currentColor == color ? Colors.black : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  }),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _isCustom = true;
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey),
                      ),
                      child: const Icon(Icons.add, color: Colors.grey),
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Container(
                    height: 50,
                    width: double.infinity,
                    color: _currentColor,
                  ),
                  const SizedBox(height: 10),
                  _buildSlider("R", _r, Colors.red, (v) { _r = v; _updateColor(); }),
                  _buildSlider("G", _g, Colors.green, (v) { _g = v; _updateColor(); }),
                  _buildSlider("B", _b, Colors.blue, (v) { _b = v; _updateColor(); }),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isCustom = false;
                          });
                        },
                        child: const Text("返回"),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          widget.onColorSelected(_currentColor);
                          Navigator.pop(context);
                        },
                        child: const Text("确定"),
                      ),
                    ],
                  )
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider(String label, double value, Color color, ValueChanged<double> onChanged) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        Expanded(
          child: Slider(
            value: value,
            min: 0,
            max: 255,
            activeColor: color,
            onChanged: onChanged,
          ),
        ),
        Text(value.toInt().toString(), style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}