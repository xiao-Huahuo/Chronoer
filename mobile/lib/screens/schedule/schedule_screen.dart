import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/schedule_provider.dart';
import 'widgets/schedule_card.dart';
import 'schedule_detail_screen.dart'; // 引入详情页

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ScheduleProvider>(context, listen: false).fetchSchedules();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ScheduleProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (provider.errorMessage != null) {
          return Center(child: Text('出错了: ${provider.errorMessage}'));
        }

        if (provider.schedules.isEmpty) {
          return const Center(child: Text("暂无计划"));
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 16, bottom: 80),
          itemCount: provider.schedules.length,
          itemBuilder: (context, index) {
            return ScheduleCard(
              schedule: provider.schedules[index],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ScheduleDetailScreen(schedule: provider.schedules[index]),
                  ),
                ).then((_) {
                  // 返回时刷新列表
                  provider.fetchSchedules();
                });
              },
            );
          },
        );
      },
    );
  }
}