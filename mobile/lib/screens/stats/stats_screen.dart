import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/stats_provider.dart';
import 'widgets/daily_distribution_card.dart';
import 'widgets/work_trend_card.dart';
import 'widgets/today_progress_card.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<StatsProvider>(context, listen: false).refreshAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("数据统计")),
      body: RefreshIndicator(
        onRefresh: () => Provider.of<StatsProvider>(context, listen: false).refreshAll(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            TodayProgressCard(),
            SizedBox(height: 16),
            DailyDistributionCard(),
            SizedBox(height: 16),
            WorkTrendCard(),
            SizedBox(height: 32), // 底部留白
          ],
        ),
      ),
    );
  }
}