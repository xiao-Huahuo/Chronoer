import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/time_block_provider.dart';
import '../../models/time_block.dart';
import 'create_block_screen.dart';
import 'block_detail_screen.dart';
import 'widgets/wave_clipper.dart';

class TimeBlockListScreen extends StatefulWidget {
  const TimeBlockListScreen({super.key});

  @override
  State<TimeBlockListScreen> createState() => _TimeBlockListScreenState();
}

const List<String> _kSearchHints = [
  "点击搜索日程",
  "近期有哪些计划?",
  "取包裹",
];

class _TimeBlockListScreenState extends State<TimeBlockListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  double _scrollOffset = 0.0;
  
  final Stream<int> _hintStream = Stream.periodic(const Duration(seconds: 3), (count) {
    return count % _kSearchHints.length;
  }).asBroadcastStream();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildTab(String text, IconData icon, int index) {
    final isSelected = _tabController.index == index;
    final color = isSelected ? Colors.white : Colors.white.withOpacity(0.6);
    
    return Tab(
      height: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 44),
          const SizedBox(height: 2),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
            child: Text(text),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final parallaxOffset = -_scrollOffset * 0.8;
    
    final fixedBackgroundHeight = statusBarHeight + 16 + 16; 

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: parallaxOffset,
            left: 0,
            right: 0,
            child: ClipPath(
              clipper: WaveClipper(),
              child: Container(
                height: screenHeight * 0.35,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xFFD4FF80), Color(0xFF00E2DC), Color(0xFF002059)],
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: fixedBackgroundHeight / (screenHeight * 0.35),
                child: Container(
                  height: screenHeight * 0.35,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xFFD4FF80), Color(0xFF00E2DC), Color(0xFF002059)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                _buildSearchBox(),
                
                Expanded(
                  child: NotificationListener<ScrollUpdateNotification>(
                    onNotification: (notification) {
                      setState(() {
                        _scrollOffset = notification.metrics.pixels;
                      });
                      return false;
                    },
                    child: Consumer<TimeBlockProvider>(
                      builder: (context, provider, child) {
                        if (provider.isLoading && provider.blocks.isEmpty) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (provider.errorMessage != null) {
                          return Center(child: Text('出错了: ${provider.errorMessage}'));
                        }
                        
                        return CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 16.0),
                                child: AnimatedBuilder(
                                  animation: _tabController,
                                  builder: (context, child) {
                                    return TabBar(
                                      controller: _tabController,
                                      indicator: const UnderlineTabIndicator(
                                        borderSide: BorderSide(color: Colors.white, width: 2.0),
                                        insets: EdgeInsets.symmetric(horizontal: 40.0),
                                      ),
                                      dividerColor: Colors.transparent,
                                      labelPadding: const EdgeInsets.symmetric(horizontal: 16.0),
                                      isScrollable: false,
                                      tabs: [
                                        _buildTab("总览", Icons.dashboard_rounded, 0),
                                        _buildTab("事件", Icons.event_note_rounded, 1),
                                        _buildTab("计划", Icons.flag_rounded, 2),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                            
                            SliverToBoxAdapter(
                              child: Container(
                                height: 80,
                                margin: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.withOpacity(0.1)),
                                ),
                                child: const Center(child: Text("附属功能区", style: TextStyle(color: Colors.grey))),
                              ),
                            ),
                            
                            SliverToBoxAdapter(
                              child: _buildCircleSection(provider.blocks),
                            ),
                            
                            _buildMediaGridSliver(),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleSection(List<TimeBlock> blocks) {
    const double itemHeight = 120;
    const double sectionHeight = itemHeight * 2 + 16;

    return Container(
      height: sectionHeight,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Stack(
        children: [
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.6,
            ),
            itemCount: blocks.length > 8 ? 8 : blocks.length,
            itemBuilder: (context, index) {
              return _buildBlockCircleItem(blocks[index]);
            },
          ),
          Positioned(
            top: 0,
            right: 0,
            child: TextButton(
              onPressed: () {},
              child: const Text("显示全部 >", style: TextStyle(color: Colors.grey)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaGridSliver() {
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200.0,
          mainAxisSpacing: 10.0,
          crossAxisSpacing: 10.0,
          childAspectRatio: 0.66,
        ),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) {
            return _buildMediaCard(index);
          },
          childCount: 20,
        ),
      ),
    );
  }

  Widget _buildMediaCard(int index) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.grey[200],
              child: const Center(child: Icon(Icons.image, size: 40, color: Colors.grey)),
            ),
          ),
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                "这是卡片 $index 的描述文字...",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("跳转搜索页")));
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 32,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Expanded(
              child: StreamBuilder<int>(
                stream: _hintStream,
                initialData: 0,
                builder: (context, snapshot) {
                  final index = snapshot.data ?? 0;
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    transitionBuilder: (Widget child, Animation<double> animation) {
                      // 进场：从下往上 (0, 1) -> (0, 0)
                      final inAnimation = Tween<Offset>(
                        begin: const Offset(0.0, 1.0),
                        end: Offset.zero,
                      ).animate(animation);
                      
                      // 退场：从中间往上 (0, 0) -> (0, -1)
                      // 注意：退场时 animation 是从 1 到 0。
                      // 我们需要一个从 0 到 -1 的动画，当 animation 从 1 到 0 时播放。
                      // Tween(begin: (0, -1), end: (0, 0))
                      final outAnimation = Tween<Offset>(
                        begin: const Offset(0.0, -1.0),
                        end: Offset.zero,
                      ).animate(animation);

                      if (child.key == ValueKey<int>(index)) {
                        // 新元素进场
                        return SlideTransition(
                          position: inAnimation,
                          child: FadeTransition(opacity: animation, child: child),
                        );
                      } else {
                        // 旧元素退场
                        return SlideTransition(
                          position: outAnimation,
                          child: FadeTransition(opacity: animation, child: child),
                        );
                      }
                    },
                    child: Text(
                      _kSearchHints[index],
                      key: ValueKey<int>(index),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  );
                },
              ),
            ),
            Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: const Color(0xFF5858BC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.search, color: Colors.white, size: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockCircleItem(TimeBlock block) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _parseColor(block.color).withOpacity(0.2),
            border: Border.all(color: _parseColor(block.color), width: 2),
          ),
          child: Center(
            child: Text(
              block.tag.isNotEmpty ? block.tag[0] : "?",
              style: TextStyle(
                color: _parseColor(block.color),
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          block.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: block.status.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            block.status.label,
            style: TextStyle(fontSize: 10, color: block.status.color),
          ),
        ),
      ],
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
      return Colors.blue;
    }
  }
}