import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/stats_provider.dart';

class WorkTrendCard extends StatefulWidget {
  const WorkTrendCard({super.key});

  @override
  State<WorkTrendCard> createState() => _WorkTrendCardState();
}

class _WorkTrendCardState extends State<WorkTrendCard> {
  String _selectedRange = "week";

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<StatsProvider>(context);
    final stats = provider.workTrendStats;

    if (provider.isLoadingTrend) {
      return const Card(child: SizedBox(height: 250, child: Center(child: CircularProgressIndicator())));
    }

    if (stats == null) {
      return const Card(child: SizedBox(height: 250, child: Center(child: Text("暂无数据"))));
    }

    int interval = 1;
    if (_selectedRange == 'month') interval = 5;
    if (_selectedRange == 'quarter') interval = 15;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("工作时长趋势", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: _selectedRange,
                  underline: const SizedBox(), // 去掉下划线
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF00E2DC)),
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                  items: const [
                    DropdownMenuItem(value: "week", child: Text("近一周")),
                    DropdownMenuItem(value: "month", child: Text("近一月")),
                    DropdownMenuItem(value: "quarter", child: Text("近一季")),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedRange = val;
                      });
                      provider.fetchWorkTrendStats(rangeType: val);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  barGroups: stats.durations.asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value,
                          color: const Color(0xFF00E2DC), // 使用青色
                          width: _selectedRange == 'quarter' ? 4 : 12,
                          borderRadius: BorderRadius.circular(4),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: 12, // 假设最大12小时，作为背景
                            color: const Color(0xFFF5F7FA),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), // 隐藏左侧刻度，更极简
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < stats.dates.length) {
                            if (index % interval != 0) return const SizedBox.shrink();
                            
                            final date = stats.dates[index];
                            String label = date.substring(8);
                            if (_selectedRange == 'quarter') {
                              label = date.substring(5);
                            }

                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            );
                          }
                          return const Text("");
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4FF80).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "平均: ${stats.durationAverage}h",
                    style: const TextStyle(color: Color(0xFF002059), fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}