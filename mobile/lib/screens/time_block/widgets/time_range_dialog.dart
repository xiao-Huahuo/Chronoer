import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'time_picker_sheet.dart';

class TimeRangeDialog extends StatefulWidget {
  final DateTime? initialStart;
  final DateTime? initialEnd;
  final bool initialHasAlarm; // 新增：初始闹钟状态
  final Function(DateTime?, DateTime?, bool) onSave; // 修改：增加 bool 参数

  const TimeRangeDialog({
    super.key,
    this.initialStart,
    this.initialEnd,
    this.initialHasAlarm = false, // 默认为 false
    required this.onSave,
  });

  @override
  State<TimeRangeDialog> createState() => _TimeRangeDialogState();
}

class _TimeRangeDialogState extends State<TimeRangeDialog> {
  DateTime? _startTime;
  DateTime? _endTime;
  bool _hasAlarm = false; // 新增：闹钟状态

  // 文件夹颜色配置 (变浅)
  // Body: Yellow 200
  final Color _folderBodyColor = const Color(0xFFFFF59D); 
  // Tab: Yellow 400 (比 Body 深)
  final Color _folderTabColor = const Color(0xFFFFEE58);  
  
  // 晶蓝色 #5858BC
  final Color _crystalBlue = const Color(0xFF5858BC);

  @override
  void initState() {
    super.initState();
    _startTime = widget.initialStart;
    _endTime = widget.initialEnd;
    _hasAlarm = widget.initialHasAlarm;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Stack(
        children: [
          // 1. 文件夹 Tab (左上角特征)
          Positioned(
            top: 0,
            left: 0,
            child: CustomPaint(
              size: const Size(120, 30),
              painter: _FolderTabPainter(color: _folderTabColor),
            ),
          ),
          
          // 2. 文件夹主体
          Container(
            margin: const EdgeInsets.only(top: 25),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24), 
            decoration: BoxDecoration(
              color: _folderBodyColor,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 标题
                const Center(
                  child: Text(
                    "设置起止时间", 
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                const SizedBox(height: 24),

                // 时间选择区域
                Row(
                  children: [
                    Expanded(
                      child: _buildTimeCard(
                        title: "开始时间",
                        time: _startTime,
                        onTap: () async {
                          await showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => TimePickerSheet(
                              title: "选择开始时间",
                              initialTime: _startTime,
                              onSave: (dateTime) {
                                setState(() {
                                  _startTime = dateTime;
                                  // 核心逻辑：如果设置了开始时间，且结束时间为空，则自动填充结束时间
                                  if (_startTime != null && _endTime == null) {
                                    _endTime = _startTime;
                                  }
                                  // 核心逻辑：如果设置了开始时间，且结束时间不为空但早于开始时间，则自动将结束时间修正为开始时间
                                  else if (_startTime != null && _endTime != null && _endTime!.isBefore(_startTime!)) {
                                    _endTime = _startTime;
                                  }
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.arrow_forward, size: 20, color: Colors.grey),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTimeCard(
                        title: "结束时间",
                        time: _endTime,
                        onTap: () async {
                          await showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => TimePickerSheet(
                              title: "选择结束时间",
                              initialTime: _endTime,
                              onSave: (dateTime) {
                                setState(() {
                                  _endTime = dateTime;
                                  // 核心逻辑：如果设置了结束时间，且早于开始时间，则自动将开始时间修正为结束时间
                                  if (_startTime != null && _endTime != null && _endTime!.isBefore(_startTime!)) {
                                    _startTime = _endTime;
                                  }
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 闹钟提醒复选框
                InkWell(
                  onTap: () {
                    setState(() {
                      _hasAlarm = !_hasAlarm;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _hasAlarm,
                            activeColor: _crystalBlue,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            onChanged: (val) {
                              setState(() {
                                _hasAlarm = val ?? false;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text("闹钟提醒", style: TextStyle(fontSize: 16)),
                        const Spacer(),
                        if (_hasAlarm)
                          const Icon(Icons.alarm, color: Colors.red, size: 20),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 按钮区域
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        // 清除时间并直接保存关闭 (同时清除闹钟)
                        widget.onSave(null, null, false);
                        Navigator.pop(context);
                      },
                      child: const Text("清除", style: TextStyle(color: Colors.red)),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("取消", style: TextStyle(color: Colors.grey)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        DateTime? finalStart = _startTime;
                        DateTime? finalEnd = _endTime;
                        
                        // 核心逻辑：如果只设置了开始时间，没设置结束时间，则默认结束时间 = 开始时间
                        if (finalStart != null && finalEnd == null) {
                          finalEnd = finalStart;
                        }

                        // 核心逻辑：如果结束时间早于开始时间，则自动将结束时间设置为开始时间
                        if (finalStart != null && finalEnd != null && finalEnd.isBefore(finalStart)) {
                           finalEnd = finalStart;
                        }
                        
                        widget.onSave(finalStart, finalEnd, _hasAlarm);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _crystalBlue,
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
        ],
      ),
    );
  }

  Widget _buildTimeCard({required String title, required DateTime? time, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(
              time != null 
                ? DateFormat('yyyy-MM-dd\nHH:mm').format(time) // 修改这里：显示年份
                : "未设置",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: time != null ? Colors.black : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 复用文件夹 Tab Painter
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