import 'package:flutter/material.dart';
import '../../../models/schedule.dart';

class ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final VoidCallback? onTap;

  const ScheduleCard({
    super.key,
    required this.schedule,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 屏幕宽度
    final screenWidth = MediaQuery.of(context).size.width;
    // 卡片宽度 = 屏幕宽度 - 边距 (假设左右各16)
    final cardWidth = screenWidth - 32;
    // 卡片高度 = 宽度的 2/3
    final cardHeight = cardWidth * (2 / 3);

    // 获取第一个规则 (如果没有则显示默认信息)
    final firstRule = schedule.rules.isNotEmpty ? schedule.rules.first : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: cardWidth,
        height: cardHeight,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // 1. 左上角标题和 Tag (使用 Column 布局)
            Positioned(
              top: 16, // 上移: 24 -> 16
              left: 24,
              right: 24, // 限制宽度，防止溢出
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 标题
                  Text(
                    schedule.title,
                    style: const TextStyle(
                      fontSize: 28, 
                      color: Colors.black87,
                      fontFamily: 'Microsoft YaHei', 
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4), // 减小间距: 8 -> 4
                  // Tag (移到标题下方)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      schedule.tag,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ),
                ],
              ),
            ),

            // 2. 内嵌圆角矩形 (展示第一个日程条)
            // 位置: top 1/3 到 bottom 1/12 (向下拉伸)
            Positioned(
              top: cardHeight / 2.8, // 下移内嵌栏: 1/3 -> 1/2.8 (约 0.357)
              bottom: cardHeight / 12, 
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  // 变浅一点的晶蓝色
                  color: const Color(0xFF7B7BCE), 
                  borderRadius: BorderRadius.circular(16),
                ),
                child: firstRule != null ? _buildRuleContent(firstRule) : _buildEmptyContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRuleContent(ScheduleRule rule) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 规则标题
        Text(
          rule.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        // 规则内容
        Expanded(
          child: Text(
            rule.content,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // 底部小字 (循环方式 + 时间)
        Row(
          children: [
            Icon(Icons.repeat, size: 12, color: Colors.white.withOpacity(0.7)),
            const SizedBox(width: 4),
            Text(
              "${rule.cycleDisplay} • ${rule.timeDisplay}",
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyContent() {
    return Center(
      child: Text(
        "暂无规则",
        style: TextStyle(
          color: Colors.white.withOpacity(0.6),
          fontSize: 16,
        ),
      ),
    );
  }
}