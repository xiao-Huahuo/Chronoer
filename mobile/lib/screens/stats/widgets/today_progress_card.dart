import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/stats_provider.dart';

class TodayProgressCard extends StatelessWidget {
  const TodayProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<StatsProvider>(context);
    final stats = provider.todayProgressStats;

    if (provider.isLoadingProgress) {
      return const Card(child: SizedBox(height: 200, child: Center(child: CircularProgressIndicator())));
    }

    if (stats == null) {
      return const Card(child: SizedBox(height: 200, child: Center(child: Text("暂无数据"))));
    }

    return Card(
      elevation: 0, // 去阴影
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0), // 增加内边距
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("今日完成进度", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: Stack(
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 60,
                      sections: [
                        _buildSection(stats.completed, Colors.green, "完成"),
                        _buildSection(stats.timeout, Colors.red, "超时"),
                        _buildSection(stats.ongoing, Colors.orange, "进行中"),
                        _buildSection(stats.deserted, Colors.grey, "放弃"),
                      ],
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "${(stats.completionRate * 100).toInt()}%",
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const Text("完成率", style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildLegend(Colors.green, "完成: ${stats.completed}"),
                _buildLegend(Colors.red, "超时: ${stats.timeout}"),
                _buildLegend(Colors.orange, "进行: ${stats.ongoing}"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  PieChartSectionData _buildSection(int value, Color color, String title) {
    return PieChartSectionData(
      color: color,
      value: value.toDouble(),
      title: value > 0 ? value.toString() : "",
      radius: 20,
      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), // 圆形图例
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}