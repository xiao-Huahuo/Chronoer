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

    // 根据选择的范围动态调整 X 轴标签间隔
    int interval = 1;
    if (_selectedRange == 'month') interval = 5;
    if (_selectedRange == 'quarter') interval = 15;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("工作时长趋势", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: _selectedRange,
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
                          color: Colors.blue,
                          width: _selectedRange == 'quarter' ? 4 : 12, // 数据多时柱子变细
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1, // 必须设为1，否则 getTitlesWidget 不会被每个点调用
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < stats.dates.length) {
                            // 动态间隔显示
                            if (index % interval != 0) {
                              return const SizedBox.shrink();
                            }
                            
                            final date = stats.dates[index];
                            // 如果是跨年/跨月，可能需要显示月份，这里简单处理只显示日
                            // 优化：如果是 quarter，显示 "MM-dd"
                            String label = date.substring(8); // "dd"
                            if (_selectedRange == 'quarter') {
                              label = date.substring(5); // "MM-dd"
                            }

                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(label, style: const TextStyle(fontSize: 10)),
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
            const SizedBox(height: 8),
            Text("平均时长: ${stats.durationAverage} 小时", style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}