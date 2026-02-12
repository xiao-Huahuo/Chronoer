import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/stats_provider.dart';

class DailyDistributionCard extends StatelessWidget {
  const DailyDistributionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<StatsProvider>(context);
    final stats = provider.dailyStats;

    if (provider.isLoadingDaily) {
      return const Card(child: SizedBox(height: 250, child: Center(child: CircularProgressIndicator())));
    }

    if (stats == null) {
      return const Card(child: SizedBox(height: 250, child: Center(child: Text("暂无数据"))));
    }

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
            const Text("今日时间分布", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    labelColor: Colors.black,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Color(0xFF00E2DC), // 青色指示器
                    tabs: [
                      Tab(text: "时间块"),
                      Tab(text: "标签分类"),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 250,
                    child: TabBarView(
                      children: [
                        _buildBlocksChart(stats.blocks),
                        _buildTagsChart(stats.tags),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlocksChart(List<dynamic> blocks) {
    if (blocks.isEmpty) return const Center(child: Text("无数据"));
    return PieChart(
      PieChartData(
        sections: blocks.map((block) {
          return PieChartSectionData(
            color: _parseColor(block.color),
            value: block.duration.toDouble(),
            title: block.title,
            radius: 80,
            titleStyle: const TextStyle(fontSize: 10, color: Colors.white),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTagsChart(List<dynamic> tags) {
    if (tags.isEmpty) return const Center(child: Text("无数据"));
    return PieChart(
      PieChartData(
        sections: tags.map((tag) {
          return PieChartSectionData(
            color: Colors.primaries[tags.indexOf(tag) % Colors.primaries.length],
            value: tag.totalMinutes.toDouble(),
            title: "${tag.tag}\n${(tag.percentage * 100).toInt()}%",
            radius: 80,
            titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
          );
        }).toList(),
      ),
    );
  }

  Color _parseColor(String hexColor) {
    try {
      hexColor = hexColor.toUpperCase().replaceAll("#", "");
      if (hexColor.length == 6) {
        hexColor = "FF$hexColor";
      }
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return Colors.grey;
    }
  }
}