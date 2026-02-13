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
  "去运动",
  "看电影",
];

class _TimeBlockListScreenState extends State<TimeBlockListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;
  bool _isExpanded = false;
  final GlobalKey _circleSectionKey = GlobalKey();
  
  final Stream<int> _hintStream = Stream.periodic(const Duration(seconds: 3), (count) {
    return count % _kSearchHints.length;
  }).asBroadcastStream();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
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

  Future<void> _toggleExpand() async {
    if (_isExpanded) {
      const double targetOffset = 192.0;
      if (_scrollController.offset > targetOffset) {
        await _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
    
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    
    final parallaxOffset = -_scrollOffset * 0.8; 
    
    final double bgHeight = screenHeight * 0.45;
    
    final fixedBackgroundHeight = statusBarHeight + 64 + 16; 

    return Scaffold(
      body: Stack(
        children: [
          // 1. 滚动背景 (底层)
          Positioned(
            top: parallaxOffset,
            left: 0,
            right: 0,
            child: ClipPath(
              clipper: WaveClipper(),
              child: Container(
                height: bgHeight,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, // 恢复斜向渐变
                    end: Alignment.bottomRight,
                    // 恢复主色系渐变 (青黄色系)
                    colors: [Color(0xFFD4FF80), Color(0xFF00E2DC), Color(0xFF002059)],
                  ),
                ),
              ),
            ),
          ),

          // 2. 固定背景 (上层)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: fixedBackgroundHeight / bgHeight,
                child: Container(
                  height: bgHeight,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, // 恢复斜向渐变
                      end: Alignment.bottomRight,
                      // 恢复主色系渐变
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
                  child: Consumer<TimeBlockProvider>(
                    builder: (context, provider, child) {
                      if (provider.isLoading && provider.blocks.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (provider.errorMessage != null) {
                        return Center(child: Text('出错了: ${provider.errorMessage}'));
                      }
                      
                      return CustomScrollView(
                        controller: _scrollController,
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
                                      _buildTab("待办", Icons.event_note_rounded, 1),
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
                          
                          const SliverToBoxAdapter(child: SizedBox(height: 80)),
                        ],
                      );
                    },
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
    // 根据 Tab 过滤数据
    List<TimeBlock> filteredBlocks = blocks;
    if (_tabController.index == 1) {
      filteredBlocks = blocks.where((b) => b.tag == "待办" || b.tag == "事件").toList();
    } else if (_tabController.index == 2) {
      filteredBlocks = blocks.where((b) => b.tag == "计划").toList();
    }

    final sortedBlocks = List<TimeBlock>.from(filteredBlocks);
    sortedBlocks.sort((a, b) {
      int getPriority(TimeStatus status) {
        if (status == TimeStatus.planning) return 0;
        if (status == TimeStatus.timeout) return 1;
        return 2;
      }
      return getPriority(a.status).compareTo(getPriority(b.status));
    });

    final int displayCount = _isExpanded ? sortedBlocks.length : (sortedBlocks.length > 8 ? 8 : sortedBlocks.length);
    final bool showExpandButton = sortedBlocks.length > 8;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double gridWidth = constraints.maxWidth - 32 - 32;
        final double itemWidth = (gridWidth - 48) / 4;
        final double itemHeight = itemWidth / 0.8; 
        
        const double mainAxisSpacing = 4.0;
        
        const double topPadding = 32.0; 
        const double bottomPadding = 16.0;
        const double buttonHeight = 30.0; 
        const double totalPadding = topPadding + bottomPadding + buttonHeight;

        final int rowCount = (displayCount / 4).ceil();
        
        final double contentHeight = rowCount * itemHeight + (rowCount > 0 ? (rowCount - 1) * mainAxisSpacing : 0);
        final double expandedHeight = contentHeight + totalPadding - 2;
        
        final int collapsedRows = rowCount <= 1 ? 1 : 2;
        final double collapsedContentHeight = collapsedRows * itemHeight + (collapsedRows > 0 ? (collapsedRows - 1) * mainAxisSpacing : 0);
        final double collapsedHeight = collapsedContentHeight + totalPadding - 2;

        final double targetHeight = _isExpanded ? expandedHeight : collapsedHeight;

        return AnimatedContainer(
          key: _circleSectionKey,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: targetHeight,
          margin: const EdgeInsets.symmetric(horizontal: 16),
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
          clipBehavior: Clip.hardEdge, 
          child: Stack(
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 32, 16, 16 + buttonHeight), 
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 4, 
                  childAspectRatio: 0.8,
                ),
                itemCount: displayCount,
                itemBuilder: (context, index) {
                  return _buildBlockCircleItem(sortedBlocks[index]);
                },
              ),
              if (showExpandButton) ...[
                Positioned(
                  bottom: 4,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: InkWell(
                      onTap: _toggleExpand,
                      borderRadius: BorderRadius.circular(15),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                          color: Colors.grey,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 16,
                  child: TextButton(
                    onPressed: _toggleExpand,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 20),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _isExpanded ? "回到预览 <" : "显示全部 >",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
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
          childCount: 50,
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
                      final inAnimation = Tween<Offset>(
                        begin: const Offset(0.0, 1.0),
                        end: Offset.zero,
                      ).animate(animation);
                      
                      final outAnimation = Tween<Offset>(
                        begin: const Offset(0.0, -1.0),
                        end: Offset.zero,
                      ).animate(animation);

                      if (child.key == ValueKey<int>(index)) {
                        return SlideTransition(
                          position: inAnimation,
                          child: FadeTransition(opacity: animation, child: child),
                        );
                      } else {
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
    // 统一使用青色 #00E2DC
    const unifiedColor = Color(0xFF00E2DC);
    // 内部文字颜色加深 (深青色)
    const deepTextColor = Color(0xFF00706D);
    
    // 解析日程颜色
    final blockColor = _parseColor(block.color);
    
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: unifiedColor.withOpacity(0.1), // 背景色也统一调整为青色淡化
            border: Border.all(color: unifiedColor, width: 4), // 边框颜色统一
          ),
          child: Center(
            child: Text(
              // 修改逻辑：优先使用标题的第一个字，如果标题为空则使用 tag 的第一个字，都为空显示 "?"
              block.title.isNotEmpty 
                  ? block.title[0] 
                  : (block.tag.isNotEmpty ? block.tag[0] : "?"),
              style: const TextStyle(
                color: deepTextColor, // 字体颜色加深
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          block.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
          decoration: BoxDecoration(
            color: block.status.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 新增：小圆点，显示日程颜色
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: blockColor,
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                block.status.label,
                style: TextStyle(fontSize: 9, color: block.status.color),
              ),
            ],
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