import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

class TimePickerSheet extends StatefulWidget {
  final DateTime? initialTime;
  final String title;
  final ValueChanged<DateTime?> onSave;

  const TimePickerSheet({
    super.key,
    this.initialTime,
    required this.title,
    required this.onSave,
  });

  @override
  State<TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<TimePickerSheet> {
  late DateTime _selectedDateTime;
  bool _showCalendar = true; // 默认显示日历

  @override
  void initState() {
    super.initState();
    _selectedDateTime = widget.initialTime ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = const Color(0xFF5858BC);

    return Container(
      height: MediaQuery.of(context).size.height * 0.6, // 稍微减小高度，因为去掉了底部选项
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // 1. 顶部栏 (取消 - 标题 - 保存)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("取消", style: TextStyle(color: Colors.grey, fontSize: 16)),
                ),
                Text(
                  widget.title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    widget.onSave(_selectedDateTime);
                    Navigator.pop(context);
                  },
                  child: Text("保存", style: TextStyle(color: themeColor, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),

          // 2. 日期和时间显示区域 (点击切换模式)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 日期显示
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _showCalendar = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _showCalendar ? themeColor.withOpacity(0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      DateFormat('yyyy年MM月dd日').format(_selectedDateTime),
                      style: TextStyle(
                        fontSize: 18,
                        color: _showCalendar ? themeColor : Colors.black,
                        fontWeight: _showCalendar ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // 时间显示
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _showCalendar = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: !_showCalendar ? themeColor.withOpacity(0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      DateFormat('HH:mm').format(_selectedDateTime),
                      style: TextStyle(
                        fontSize: 18,
                        color: !_showCalendar ? themeColor : Colors.black,
                        fontWeight: !_showCalendar ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. 主要选择区域 (日历 或 时间滚轮)
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _showCalendar ? _buildCalendar(themeColor) : _buildTimePicker(themeColor),
            ),
          ),
          
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Widget _buildCalendar(Color themeColor) {
    return CalendarDatePicker(
      initialDate: _selectedDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      onDateChanged: (date) {
        setState(() {
          // 保留时间，只更新日期
          _selectedDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            _selectedDateTime.hour,
            _selectedDateTime.minute,
          );
        });
      },
    );
  }

  Widget _buildTimePicker(Color themeColor) {
    return CupertinoDatePicker(
      mode: CupertinoDatePickerMode.time,
      initialDateTime: _selectedDateTime,
      use24hFormat: true,
      onDateTimeChanged: (dateTime) {
        setState(() {
          // 保留日期，只更新时间
          _selectedDateTime = DateTime(
            _selectedDateTime.year,
            _selectedDateTime.month,
            _selectedDateTime.day,
            dateTime.hour,
            dateTime.minute,
          );
        });
      },
    );
  }
}