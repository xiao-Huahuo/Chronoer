import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
// 移除 easy_refresh 引用，回退到 RefreshIndicator
// import 'package:easy_refresh/easy_refresh.dart'; 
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

// 图片资源列表
const List<String> _kImageAssets = [
  "36376967DAB68C7BA17E258F8CB5F5E3.jpg",
  "3CDC0B4B3F0314074B730E60CB0769DB.jpg",
  "6CC1C12F9326E08E1A0CD12077647F7C.jpg",
  "6E52DBF32D68F0F02E165BCA9358AE3C.jpg",
  "8B8C09CF6A13D87E394AE3BBB7841269.jpg",
  "9611F14E8F2C5E2696E035E9ADB7F97D.jpg",
  "B228980525004D7BB02C543AFF6FCE94.jpg",
  "C14BC43C3AC98C34447749F6A8EAC92C.jpg",
  "C544B99AE7D542267DFBC524C4E78FEC.jpg",
  "C9A1478462F1729CFF958A15185EF55B.jpg",
  "D73AD488ABD8788A7522ACED9433DCA2.jpg",
  "1E44D0D43C9CE1F021B7F4F90E1CEB6C.jpeg",
  "8F6487FD7E7473A85E02E245565818FE.jpeg",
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

  Future<void> _handleRefresh() async {
    await Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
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
                  color: Color(0xFF5858BC), // 纯晶蓝色背景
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
                    color: Color(0xFF5858BC), // 纯晶蓝色背景
                  ),
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Consumer<TimeBlockProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.blocks.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.errorMessage != null) {
                  return Center(child: Text('出错了: ${provider.errorMessage}'));
                }
                
                // 回退到 RefreshIndicator，因为 easy_refresh 依赖未生效
                return RefreshIndicator(
                  onRefresh: _handleRefresh,
                  color: const Color(0xFF5858BC),
                  backgroundColor: Colors.white,
                  displacement: 40, // 调整下拉距离
                  edgeOffset: 64, // 避开搜索框高度
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // 1. 搜索框 (吸顶)
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _SearchBoxHeaderDelegate(
                          child: _buildSearchBox(),
                        ),
                      ),

                      // 2. TabBar
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 0.0),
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
                  ),
                );
              },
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
        // 增加 itemHeight 以解决溢出问题
        final double itemHeight = itemWidth / 0.7; // 调整宽高比，增加高度
        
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
                  childAspectRatio: 0.7, // 对应调整宽高比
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
            // 确保索引不越界
            if (index >= _kImageAssets.length) return null;
            return _buildMediaCard(index);
          },
          childCount: _kImageAssets.length, // 使用实际图片数量
        ),
      ),
    );
  }

  Widget _buildMediaCard(int index) {
    final imageName = _kImageAssets[index];
    
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.grey[200],
              child: Image.asset(
                "assets/images/$imageName",
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(child: Icon(Icons.broken_image, color: Colors.grey));
                },
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Center(
                child: Text(
                  imageName, // 显示文件名
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                  textAlign: TextAlign.center,
                ),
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
    // 解析日程颜色
    final blockColor = _parseColor(block.color);
    
    return Column(
      children: [
        // 晶体磁贴
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            // 渐变背景：右上角到左下角，整体变浅
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.white,        // 升级为白色
                Color(0xFFE0F7FA),   // 原极浅青蓝
                Color(0xFF87CEFA),   // 原浅蓝色
                Color(0xFF5858BC),   // 原晶蓝色
              ],
              stops: [0.0, 0.3, 0.7, 1.0],
            ),
            // 形状：左下和右上直角，其他圆角
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.zero,
              bottomLeft: Radius.zero,
              bottomRight: Radius.circular(24),
            ),
            border: Border.all(color: Colors.white, width: 1.5), // 晶体边缘反光
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5858BC).withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // 右上角的小洞（日程颜色展示）
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: blockColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: blockColor.withOpacity(0.4),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                    border: Border.all(color: Colors.white, width: 1), // 增加一点内嵌感
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          block.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: block.status.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            block.status.label,
            style: TextStyle(fontSize: 9, color: block.status.color),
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

class _SearchBoxHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SearchBoxHeaderDelegate({required this.child});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: const Color(0xFF5858BC), // 保持背景色一致
      child: child,
    );
  }

  @override
  double get maxExtent => 64.0; // 32 (height) + 16 (top margin) + 16 (bottom margin)

  @override
  double get minExtent => 64.0;

  @override
  bool shouldRebuild(covariant _SearchBoxHeaderDelegate oldDelegate) {
    return true;
  }
}