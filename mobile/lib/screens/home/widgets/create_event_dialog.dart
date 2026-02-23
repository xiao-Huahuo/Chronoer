import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/time_block_provider.dart';
import '../../../models/time_block.dart';
import '../../time_block/widgets/time_picker_sheet.dart';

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
  bool _showDetails = false; 
  late DateTime _startTime;
  late DateTime _endTime;
  
  // 颜色选择相关状态
  bool _showColorOptions = false;
  bool _showCustomColor = false;
  Color _tempCustomColor = const Color(0xFF5858BC);
  
  // 晶蓝色 #5858BC
  final Color _crystalBlue = const Color(0xFF5858BC);
  
  // 文件夹颜色配置 (变浅)
  // Body: Yellow 200
  final Color _folderBodyColor = const Color(0xFFFFF59D); 
  // Tab: Yellow 400 (比 Body 深)
  final Color _folderTabColor = const Color(0xFFFFEE58);  
  
  // 输入框背景色 (Yellow 50 - 极浅黄)
  final Color _inputBackgroundColor = const Color(0xFFFFFDE7);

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
    
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TimePickerSheet(
        title: isStart ? "选择开始时间" : "选择结束时间",
        initialTime: initialDate,
        onSave: (dateTime) {
          if (dateTime == null) return;
          
          setState(() {
            if (isStart) {
              _startTime = dateTime;
              // 逻辑：如果结束时间早于开始时间，自动调整结束时间为开始时间
              if (_endTime.isBefore(_startTime)) {
                _endTime = _startTime;
              }
            } else {
              _endTime = dateTime;
              // 逻辑：如果结束时间早于开始时间，自动调整开始时间为结束时间
              if (_endTime.isBefore(_startTime)) {
                _startTime = _endTime;
              }
            }
          });
        },
      ),
    );
  }

  void _toggleColorOptions() {
    setState(() {
      _showColorOptions = !_showColorOptions;
      if (!_showColorOptions) {
        _showCustomColor = false;
      }
    });
  }

  void _updateTempColor(double r, double g, double b) {
    setState(() {
      _tempCustomColor = Color.fromRGBO(r.toInt(), g.toInt(), b.toInt(), 1.0);
    });
  }

  void _saveCustomColor() {
    setState(() {
      if (!_presetColors.contains(_tempCustomColor)) {
        _presetColors.add(_tempCustomColor);
      }
      _selectedColor = _tempCustomColor;
      _showCustomColor = false;
    });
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
    // 修改日期格式，增加年份显示
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    final bool isTitleEmpty = _titleController.text.isEmpty;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Stack(
          children: [
            // 1. 文件夹 Tab (左上角特征) - 使用 CustomPaint 绘制斜角
            Positioned(
              top: 0,
              left: 0,
              child: CustomPaint(
                size: const Size(120, 30),
                painter: _FolderTabPainter(color: _folderTabColor), // 使用深一点的黄色
              ),
            ),
            
            // 2. 文件夹主体
            Container(
              margin: const EdgeInsets.only(top: 25),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24), 
              decoration: BoxDecoration(
                color: _folderBodyColor, // 使用浅黄色
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                  topLeft: Radius.zero, 
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 标题
                    Center(
                      child: Text(
                        _dialogTitle, 
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _titleController,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.next,
                            maxLength: 50, // 限制最大长度为 50
                            decoration: InputDecoration(
                              labelText: "标题",
                              counterText: "", // 隐藏默认的计数器
                              border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              fillColor: _inputBackgroundColor, // 统一使用输入框背景色
                              filled: true,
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
                              color: _inputBackgroundColor, // 统一使用输入框背景色
                              border: Border.all(color: Colors.grey.shade300),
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
                        height: _showDetails ? null : 0,
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _contentController,
                              keyboardType: TextInputType.multiline,
                              maxLines: 3,
                              decoration: InputDecoration(
                                labelText: "详情",
                                border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                fillColor: _inputBackgroundColor, // 统一使用输入框背景色
                                filled: true,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _commentController,
                              decoration: InputDecoration(
                                labelText: "备注",
                                border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                fillColor: _inputBackgroundColor, // 统一使用输入框背景色
                                filled: true,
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
                                  color: _isUnlimited ? _crystalBlue : Colors.transparent, 
                                  border: Border.all(
                                    color: _isUnlimited ? _crystalBlue : Colors.grey, 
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
                        
                        // 颜色选择入口
                        InkWell(
                          onTap: _toggleColorOptions,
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
                    
                    // 颜色选择区域 (平滑展开)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: SizedBox(
                        height: _showColorOptions ? null : 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            const Text("选择颜色", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                ..._presetColors.map((color) {
                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        _selectedColor = color;
                                      });
                                    },
                                    child: Container(
                                      width: 24, // 比主圆孔(30)小
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _selectedColor == color ? Colors.black : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                // 自定义颜色按钮
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _showCustomColor = !_showCustomColor;
                                    });
                                  },
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.grey),
                                    ),
                                    child: Icon(
                                      _showCustomColor ? Icons.remove : Icons.add, 
                                      size: 16, 
                                      color: Colors.grey
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            
                            // 自定义颜色滑块区域
                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              child: SizedBox(
                                height: _showCustomColor ? null : 0,
                                child: Column(
                                  children: [
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            height: 30,
                                            width: double.infinity,
                                            decoration: BoxDecoration(
                                              color: _tempCustomColor,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          _buildSlider("R", _tempCustomColor.red.toDouble(), Colors.red, (v) {
                                            _updateTempColor(v, _tempCustomColor.green.toDouble(), _tempCustomColor.blue.toDouble());
                                          }),
                                          _buildSlider("G", _tempCustomColor.green.toDouble(), Colors.green, (v) {
                                            _updateTempColor(_tempCustomColor.red.toDouble(), v, _tempCustomColor.blue.toDouble());
                                          }),
                                          _buildSlider("B", _tempCustomColor.blue.toDouble(), Colors.blue, (v) {
                                            _updateTempColor(_tempCustomColor.red.toDouble(), _tempCustomColor.green.toDouble(), v);
                                          }),
                                          const SizedBox(height: 8),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: ElevatedButton(
                                              onPressed: _saveCustomColor,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: _crystalBlue,
                                                minimumSize: const Size(60, 30),
                                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                              child: const Text("保存颜色", style: TextStyle(fontSize: 12, color: Colors.white)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
                                        color: Colors.white,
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
                                        color: Colors.white,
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

                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("取消", style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isTitleEmpty ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _crystalBlue, // 晶蓝色
                            disabledBackgroundColor: Colors.grey.shade300,
                            disabledForegroundColor: Colors.grey.shade500,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                          child: const Text("保存", style: TextStyle(color: Colors.white)),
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
    );
  }

  Widget _buildSlider(String label, double value, Color color, ValueChanged<double> onChanged) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        Expanded(
          child: Slider(
            value: value,
            min: 0,
            max: 255,
            activeColor: color,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(value.toInt().toString(), style: const TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}

// 自定义 Painter 绘制文件夹 Tab
class _FolderTabPainter extends CustomPainter {
  final Color color;

  _FolderTabPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    // 左下角
    path.moveTo(0, size.height);
    // 左上角 (圆角)
    path.lineTo(0, 12);
    path.quadraticBezierTo(0, 0, 12, 0);
    // 右上角 (斜角 + 圆角)
    path.lineTo(size.width - 25, 0); // 留出斜角空间
    // 绘制斜坡圆角
    path.quadraticBezierTo(size.width - 15, 0, size.width - 10, 10); // 上端圆角
    path.lineTo(size.width - 5, size.height - 10); // 斜坡
    path.quadraticBezierTo(size.width, size.height, size.width + 10, size.height); // 下端圆角 (连接主体)
    
    // 闭合路径
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}