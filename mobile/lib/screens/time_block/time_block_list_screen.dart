import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/time_block_provider.dart';
import '../../providers/sys_config_provider.dart'; // 引入 SysConfigProvider
import '../../models/time_block.dart';
import 'create_block_screen.dart';
import 'block_detail_screen.dart';
import 'widgets/wave_clipper.dart';
import 'widgets/time_picker_sheet.dart'; 
import 'widgets/time_range_dialog.dart'; 
import '../schedule/schedule_screen.dart'; 
import '../home/widgets/create_event_dialog.dart'; 

// 待办样式枚举
enum TodoStyle {
  list, // 清单样式
  banner, // 横幅模式
  grid, // 方块模式
}

// 样式名称映射
const Map<TodoStyle, String> todoStyleNames = {
  TodoStyle.list: '清单样式',
  TodoStyle.banner: '横幅模式',
  TodoStyle.grid: '方块模式',
};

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
      // 配置获取已在 HomeScreen/AuthWrapper 中处理，这里不需要重复获取，
      // 但为了保险起见（如直接跳转），可以保留或移除。
      // Provider.of<SysConfigProvider>(context, listen: false).fetchConfig();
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
    await Provider.of<SysConfigProvider>(context, listen: false).fetchConfig();
  }

  // 统一排序逻辑
  int _compareTimeBlocks(TimeBlock a, TimeBlock b) {
    int getStatusWeight(TimeStatus s) {
      switch (s) {
        case TimeStatus.planning: return 0;
        case TimeStatus.timeout: return 1;
        case TimeStatus.completed: return 2;
        case TimeStatus.deserted: return 3;
        default: return 4;
      }
    }
    int statusCompare = getStatusWeight(a.status).compareTo(getStatusWeight(b.status));
    if (statusCompare != 0) return statusCompare;

    if (a.timeFrom != null && b.timeFrom == null) return -1;
    if (a.timeFrom == null && b.timeFrom != null) return 1;
    if (a.timeFrom != null && b.timeFrom != null) {
      int timeCompare = a.timeFrom!.compareTo(b.timeFrom!);
      if (timeCompare != 0) return timeCompare;
    }

    String titleA = a.title;
    String titleB = b.title;

    if (titleA.isEmpty && titleB.isEmpty) return 0;
    if (titleA.isEmpty) return 1;
    if (titleB.isEmpty) return -1;

    int minLen = titleA.length < titleB.length ? titleA.length : titleB.length;

    for (int i = 0; i < minLen; i++) {
      String charA = titleA[i];
      String charB = titleB[i];

      if (charA == charB) continue;

      int getCharType(String char) {
        int code = char.codeUnitAt(0);
        if (code >= 48 && code <= 57) return 0; // 0-9
        if (code >= 97 && code <= 122) return 1; // a-z
        if (code >= 65 && code <= 90) return 2; // A-Z
        return 3; // Other
      }

      int typeA = getCharType(charA);
      int typeB = getCharType(charB);

      if (typeA != typeB) return typeA.compareTo(typeB);

      return charA.compareTo(charB);
    }

    return titleA.length.compareTo(titleB.length);
  }

  // 切换状态逻辑
  Future<void> _toggleBlockStatus(TimeBlock block) async {
    TimeStatus newStatus;
    
    if (block.status == TimeStatus.planning || block.status == TimeStatus.timeout) {
      newStatus = TimeStatus.completed;
    } else if (block.status == TimeStatus.completed || block.status == TimeStatus.deserted) {
      final now = DateTime.now();
      if (block.timeTo != null && block.timeTo!.isBefore(now)) {
        newStatus = TimeStatus.timeout;
      } else {
        newStatus = TimeStatus.planning;
      }
    } else {
      newStatus = TimeStatus.planning;
    }

    final success = await Provider.of<TimeBlockProvider>(context, listen: false)
        .editBlock(block.id!, {'status': newStatus.value});
        
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('更新状态失败')),
      );
    }
  }

  Future<void> _toggleBlockStatusWithAnimation(TimeBlock block) async {
    await Future.delayed(const Duration(milliseconds: 300));
    await _toggleBlockStatus(block);
  }

  Future<void> _discardBlock(TimeBlock block) async {
    final success = await Provider.of<TimeBlockProvider>(context, listen: false)
        .editBlock(block.id!, {'status': TimeStatus.deserted.value});
        
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('操作失败')),
      );
    }
  }

  Future<void> _pickTimeRange(TimeBlock block) async {
    await showDialog(
      context: context,
      builder: (context) {
        return TimeRangeDialog(
          initialStart: block.timeFrom,
          initialEnd: block.timeTo,
          initialHasAlarm: block.hasAlarm,
          onSave: (newStart, newEnd, hasAlarm) async {
            final updates = <String, dynamic>{
              'time_from': newStart?.toIso8601String(),
              'time_to': newEnd?.toIso8601String(),
              'has_alarm': hasAlarm,
            };

            if (newStart == null && newEnd == null && block.status == TimeStatus.timeout) {
              updates['status'] = TimeStatus.planning.value;
            }
            
            final provider = Provider.of<TimeBlockProvider>(context, listen: false);
            await provider.editBlock(block.id!, updates);
            
            if (mounted) {
              provider.fetchBlocks();
            }
          },
        );
      },
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return const _TodoSettingsDialog();
      },
    );
  }

  Future<void> _handleAddTodo() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const CreateEventDialog(),
    );
    
    if (result == true && mounted) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("待办已创建")));
    }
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
                  color: Color(0xFF5858BC),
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
                    color: Color(0xFF5858BC),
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
                
                return RefreshIndicator(
                  onRefresh: _handleRefresh,
                  color: const Color(0xFF5858BC),
                  backgroundColor: Colors.white,
                  displacement: 40,
                  edgeOffset: 64,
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
                                onTap: (index) {
                                  setState(() {}); 
                                },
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
                      
                      // 3. 内容区域 (根据 Tab 切换)
                      if (_tabController.index == 1)
                        _buildTodoListSliver(provider.blocks)
                      else if (_tabController.index == 2)
                        const SliverFillRemaining(
                          child: ScheduleScreen(),
                        )
                      else ...[
                        // 总览页面内容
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
                      
                      const SliverToBoxAdapter(child: SizedBox(height: 80)),
                    ],
                  ),
                );
              },
            ),
          ),

          // 3. 左侧滚动按钮
          Positioned(
            left: 16,
            bottom: 32,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ScrollButton(
                  icon: Icons.keyboard_double_arrow_up_rounded,
                  onTap: () {
                    if (_scrollController.hasClients) {
                      _scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                _ScrollButton(
                  icon: Icons.keyboard_double_arrow_down_rounded,
                  onTap: () {
                    if (_scrollController.hasClients) {
                      _scrollController.animateTo(
                        _scrollController.position.maxScrollExtent,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 待办列表 Sliver
  Widget _buildTodoListSliver(List<TimeBlock> blocks) {
    return Consumer<SysConfigProvider>(
      builder: (context, configProvider, _) {
        final config = configProvider.config;
        final todoStyleStr = config?.todoLayout ?? 'list';
        final showCompleted = config?.todoShowCompleted ?? false;

        TodoStyle todoStyle;
        switch (todoStyleStr) {
          case 'banner':
            todoStyle = TodoStyle.banner;
            break;
          case 'block': 
          case 'grid':
            todoStyle = TodoStyle.grid;
            break;
          case 'list':
          default:
            todoStyle = TodoStyle.list;
            break;
        }

        var todoBlocks = blocks.where((b) => b.tag != "计划" && b.tag != "课程").toList();
        
        if (!showCompleted) {
          todoBlocks = todoBlocks.where((b) => b.status != TimeStatus.completed && b.status != TimeStatus.deserted).toList();
        }
        
        todoBlocks.sort(_compareTimeBlocks);

        const double minItemHeight = 50.0;
        const int minItems = 5;
        final double minHeight = minItems * minItemHeight;

        Widget buildTodoContent() {
          switch (todoStyle) {
            case TodoStyle.list:
              return Column(
                mainAxisSize: MainAxisSize.min, 
                children: List.generate(todoBlocks.length, (i) {
                  final block = todoBlocks[i];
                  return _TodoItem(
                    block: block,
                    isLast: i == todoBlocks.length - 1,
                    onStatusToggle: () => _toggleBlockStatusWithAnimation(block),
                    onTimePick: () => _pickTimeRange(block),
                    onDiscard: () => _discardBlock(block),
                  );
                }),
              );
            case TodoStyle.banner:
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(todoBlocks.length, (i) {
                  final block = todoBlocks[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: _BannerTodoItem(block: block, onStatusToggle: () => _toggleBlockStatusWithAnimation(block), onTimePick: () => _pickTimeRange(block), onDiscard: () => _discardBlock(block)),
                  );
                }),
              );
            case TodoStyle.grid:
              final List<Widget> gridItems = [];
              for (int i = 0; i < todoBlocks.length; i += 2) {
                final List<Widget> rowItems = [];
                rowItems.add(Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 8, top: 8, bottom: 8),
                    child: _BannerTodoItem(block: todoBlocks[i], isGridItem: true, onStatusToggle: () => _toggleBlockStatusWithAnimation(todoBlocks[i]), onTimePick: () => _pickTimeRange(todoBlocks[i]), onDiscard: () => _discardBlock(todoBlocks[i])),
                  ),
                ));
                if (i + 1 < todoBlocks.length) {
                  rowItems.add(Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, right: 16, top: 8, bottom: 8),
                      child: _BannerTodoItem(block: todoBlocks[i + 1], isGridItem: true, onStatusToggle: () => _toggleBlockStatusWithAnimation(todoBlocks[i + 1]), onTimePick: () => _pickTimeRange(todoBlocks[i + 1]), onDiscard: () => _discardBlock(todoBlocks[i + 1])),
                    ),
                  ));
                } else {
                  rowItems.add(const Expanded(child: SizedBox()));
                }
                gridItems.add(Row(children: rowItems));
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: gridItems,
              );
          }
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == 0) {
                  return Stack(
                    clipBehavior: Clip.none, 
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        child: CustomPaint(
                          size: const Size(100, 24), 
                          painter: _TodoListTabPainter(),
                        ),
                      ),
                      
                      Positioned(
                        top: -14, 
                        right: 48, 
                        child: InkWell(
                          onTap: _handleAddTodo,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            child: const Icon(Icons.add, color: Colors.white, size: 28),
                          ),
                        ),
                      ),

                      Positioned(
                        top: -10, 
                        right: 16, 
                        child: InkWell(
                          onTap: _showSettingsDialog,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 24, 
                            height: 24,
                            alignment: Alignment.center,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(20, 20), 
                                  painter: _HexagonPainter(
                                    color: Colors.white, 
                                    style: PaintingStyle.stroke 
                                  ),
                                ),
                                Container(
                                  width: 8, 
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 1.5), 
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      
                      Container(
                        margin: const EdgeInsets.only(top: 20), 
                        constraints: BoxConstraints(minHeight: minHeight), 
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(12),
                            bottomLeft: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                            topLeft: Radius.zero, 
                          ),
                        ),
                        child: buildTodoContent(),
                      ),
                    ],
                  );
                }
                return null;
              },
              childCount: 1, 
            ),
          ),
        );
      },
    );
  }

  Widget _buildCircleSection(List<TimeBlock> blocks) {
    // 使用 Consumer 监听 SysConfigProvider 的变化
    return Consumer<SysConfigProvider>(
      builder: (context, configProvider, _) {
        final config = configProvider.config;
        final showCompletedOverview = config?.todoShowCompleted ?? false;

        // 根据 Tab 过滤数据
        List<TimeBlock> filteredBlocks = blocks;
        if (_tabController.index == 1) {
          filteredBlocks = blocks.where((b) => b.tag == "待办" || b.tag == "事件").toList();
        } else if (_tabController.index == 2) {
          filteredBlocks = blocks.where((b) => b.tag == "计划").toList();
        }

        // 根据开关过滤已完成/已废弃
        if (!showCompletedOverview) {
          filteredBlocks = filteredBlocks.where((b) => b.status != TimeStatus.completed && b.status != TimeStatus.deserted).toList();
        }

        final sortedBlocks = List<TimeBlock>.from(filteredBlocks);
        sortedBlocks.sort(_compareTimeBlocks);

        final int displayCount = _isExpanded ? sortedBlocks.length : (sortedBlocks.length > 8 ? 8 : sortedBlocks.length);
        final bool showExpandButton = sortedBlocks.length > 8;

        return LayoutBuilder(
          builder: (context, constraints) {
            final double gridWidth = constraints.maxWidth - 32 - 32;
            final double itemWidth = (gridWidth - 48) / 4;
            final double itemHeight = itemWidth / 0.7; 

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

            return Stack(
              clipBehavior: Clip.none, 
              children: [
                AnimatedContainer(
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
                          childAspectRatio: 0.7, 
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
                ),

                Positioned(
                  top: -9,
                  left: 36, 
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("显示已完成", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)), 
                      Transform.scale(
                        scale: 0.5, 
                        child: Switch(
                          value: showCompletedOverview,
                          activeColor: const Color(0xFF5858BC), 
                          activeTrackColor: const Color(0xFF5858BC).withOpacity(0.3),
                          inactiveThumbColor: Colors.grey,
                          inactiveTrackColor: Colors.grey.withOpacity(0.1),
                          onChanged: (val) {
                            // 直接调用 Provider 更新配置
                            configProvider.updateConfig(todoShowCompleted: val);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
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
            if (index >= _kImageAssets.length) return null;
            return _buildMediaCard(index);
          },
          childCount: _kImageAssets.length, 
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
                  imageName, 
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
    final blockColor = _parseColor(block.color);
    final isTimeout = block.status == TimeStatus.timeout;
    final titleColor = isTimeout ? Colors.red : Colors.black;

    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.white,        
                Color(0xFFE0F7FA),   
                Color(0xFF87CEFA),   
                Color(0xFF5858BC),   
              ],
              stops: [0.0, 0.3, 0.7, 1.0],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.zero,
              bottomLeft: Radius.zero,
              bottomRight: Radius.circular(24),
            ),
            border: Border.all(color: Colors.white, width: 1.5), 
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
                    border: Border.all(color: Colors.white, width: 1), 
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
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: titleColor,
          ),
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

class _TodoItem extends StatelessWidget {
  final TimeBlock block;
  final bool isLast;
  final VoidCallback onStatusToggle;
  final VoidCallback? onTimePick;
  final VoidCallback? onDiscard;

  const _TodoItem({
    required this.block,
    required this.isLast,
    required this.onStatusToggle,
    this.onTimePick,
    this.onDiscard,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = block.status == TimeStatus.completed || block.status == TimeStatus.deserted;
    final isTimeout = block.status == TimeStatus.timeout;
    final isDeserted = block.status == TimeStatus.deserted;

    Color titleColor = Colors.black;
    FontWeight titleWeight = FontWeight.w500;
    TextDecoration? decoration;

    if (isDone) {
      titleColor = Colors.grey;
      decoration = TextDecoration.lineThrough;
    } else if (isTimeout) {
      titleColor = Colors.red;
      titleWeight = FontWeight.bold;
    }

    final blockColor = _parseColor(block.color);
    const themeColor = Color(0xFF5858BC);

    Color statusColor;
    if (isDeserted) {
      statusColor = Colors.grey;
    } else if (isDone) {
      statusColor = themeColor;
    } else {
      statusColor = block.status.color;
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              _AnimatedCircleCheckbox(
                isDone: isDone,
                themeColor: themeColor,
                onTap: onStatusToggle,
              ),
              const SizedBox(width: 8), 

              Expanded(
                child: Text(
                  block.title,
                  style: TextStyle(
                    color: titleColor,
                    decoration: decoration,
                    decorationColor: Colors.grey, 
                    decorationThickness: 2.0, 
                    fontSize: 14,
                    fontWeight: titleWeight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(width: 8), 

              Container(
                width: 1,
                height: 16,
                color: Colors.black, 
                margin: const EdgeInsets.symmetric(horizontal: 4),
              ),

              const SizedBox(width: 4),

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isDone && onTimePick != null) ...[
                    _AlarmIcon(
                      hasTime: block.timeFrom != null || block.timeTo != null,
                      hasAlarm: block.hasAlarm, 
                      onTap: onTimePick!,
                    ),
                    const SizedBox(width: 2), 
                  ],

                  if (!isDone && onDiscard != null) ...[
                    _DeleteIcon(
                      onTap: onDiscard!,
                    ),
                    const SizedBox(width: 2), 
                  ],

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: statusColor, width: 1), 
                      borderRadius: BorderRadius.circular(8), 
                    ),
                    child: Text(
                      block.status.label,
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor, 
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: blockColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            color: Colors.black, 
            indent: 16,
            endIndent: 16,
            thickness: 1.5, 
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

class _BannerTodoItem extends StatelessWidget {
  final TimeBlock block;
  final bool isGridItem;
  final VoidCallback onStatusToggle;
  final VoidCallback onTimePick;
  final VoidCallback onDiscard;

  const _BannerTodoItem({
    required this.block,
    this.isGridItem = false,
    required this.onStatusToggle,
    required this.onTimePick,
    required this.onDiscard,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = block.status == TimeStatus.completed || block.status == TimeStatus.deserted;
    final isTimeout = block.status == TimeStatus.timeout;
    final isDeserted = block.status == TimeStatus.deserted;

    Color titleColor = Colors.black;
    FontWeight titleWeight = FontWeight.w500;
    TextDecoration? decoration;

    if (isDone) {
      titleColor = Colors.grey;
      decoration = TextDecoration.lineThrough;
    } else if (isTimeout) {
      titleColor = Colors.red;
      titleWeight = FontWeight.bold;
    }

    final blockColor = _parseColor(block.color);
    const themeColor = Color(0xFF5858BC);

    Color statusColor;
    if (isDeserted) {
      statusColor = Colors.grey;
    } else if (isDone) {
      statusColor = themeColor;
    } else {
      statusColor = block.status.color;
    }

    if (isGridItem) {
      return Container(
        height: 120,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AnimatedCircleCheckbox(
                  isDone: isDone,
                  themeColor: themeColor,
                  onTap: onStatusToggle,
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                block.title,
                style: TextStyle(
                  color: titleColor,
                  decoration: decoration,
                  decorationColor: Colors.grey,
                  decorationThickness: 2.0,
                  fontWeight: titleWeight,
                  fontSize: 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isDone)
                          InkWell(
                            onTap: onTimePick,
                            child: Stack(
                              children: [
                                Icon(
                                  Icons.alarm_rounded,
                                  size: 14,
                                  color: block.hasAlarm ? themeColor : Colors.grey,
                                ),
                                if (block.hasAlarm)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (!isDone)
                          const SizedBox(width: 3),

                        if (!isDone)
                          InkWell(
                            onTap: onDiscard,
                            child: const Icon(Icons.delete_outline_rounded, size: 14, color: Colors.grey),
                          ),
                        if (!isDone)
                          const SizedBox(width: 3),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            border: Border.all(color: statusColor, width: 1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            block.status.label,
                            style: TextStyle(
                              fontSize: 9,
                              color: statusColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: blockColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Row(
        children: [
          _AnimatedCircleCheckbox(
            isDone: isDone,
            themeColor: themeColor,
            onTap: onStatusToggle,
          ),
          const SizedBox(width: 8),

          Expanded(
            child: Text(
              block.title,
              style: TextStyle(
                color: titleColor,
                decoration: decoration,
                decorationColor: Colors.grey,
                decorationThickness: 2.0,
                fontSize: 14,
                fontWeight: titleWeight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          const SizedBox(width: 8),

          Container(
            width: 1,
            height: 16,
            color: Colors.black,
            margin: const EdgeInsets.symmetric(horizontal: 4),
          ),

          const SizedBox(width: 4),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isDone)
                InkWell(
                  onTap: onTimePick,
                  child: Stack(
                    children: [
                      Icon(
                        Icons.alarm_rounded,
                        size: 16,
                        color: block.hasAlarm ? themeColor : Colors.grey,
                      ),
                      if (block.hasAlarm)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.red,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (!isDone)
                const SizedBox(width: 4),

              if (!isDone)
                InkWell(
                  onTap: onDiscard,
                  child: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.grey),
                ),
              if (!isDone)
                const SizedBox(width: 4),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: statusColor, width: 1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  block.status.label,
                  style: TextStyle(
                    fontSize: 10,
                    color: statusColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: blockColor,
                ),
              ),
            ],
          ),
        ],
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
      return Colors.blue;
    }
  }
}

class _TodoSettingsDialog extends StatefulWidget {
  const _TodoSettingsDialog();

  @override
  State<_TodoSettingsDialog> createState() => _TodoSettingsDialogState();
}

class _TodoSettingsDialogState extends State<_TodoSettingsDialog> {
  @override
  Widget build(BuildContext context) {
    return Consumer<SysConfigProvider>(
      builder: (context, provider, _) {
        final config = provider.config;
        if (config == null) return const Center(child: CircularProgressIndicator());

        final showCompleted = config.todoShowCompleted;
        final todoStyleStr = config.todoLayout;
        
        TodoStyle todoStyle;
        switch (todoStyleStr) {
          case 'banner':
            todoStyle = TodoStyle.banner;
            break;
          case 'block':
          case 'grid':
            todoStyle = TodoStyle.grid;
            break;
          case 'list':
          default:
            todoStyle = TodoStyle.list;
            break;
        }

        final previewBlockOngoing = TimeBlock(
          id: -1,
          title: "去超市买菜",
          content: "",
          comment: "",
          tag: "待办",
          color: "#3498db",
          status: TimeStatus.planning,
          hasAlarm: true,
          timeFrom: DateTime.now(),
        );

        final previewBlockCompleted = TimeBlock(
          id: -2,
          title: "取快递",
          content: "",
          comment: "",
          tag: "待办",
          color: "#2ecc71",
          status: TimeStatus.completed,
        );

        final previewBlockThird = TimeBlock(
          id: -3,
          title: "完成作业",
          content: "",
          comment: "",
          tag: "待办",
          color: "#e74c3c",
          status: TimeStatus.planning,
          hasAlarm: false,
          timeFrom: DateTime.now(),
        );

        Widget buildPreview() {
          switch (todoStyle) {
            case TodoStyle.list:
              return Column(
                children: [
                  _TodoItem(
                    block: previewBlockOngoing,
                    isLast: !showCompleted, 
                    onStatusToggle: () {}, 
                    onTimePick: () {},
                    onDiscard: () {},
                  ),
                  if (showCompleted)
                    _TodoItem(
                      block: previewBlockCompleted,
                      isLast: true,
                      onStatusToggle: () {},
                      onTimePick: null, 
                      onDiscard: null, 
                    ),
                ],
              );
            case TodoStyle.banner:
              return Column(
                children: [
                  _BannerTodoItem(block: previewBlockOngoing, onStatusToggle: () {}, onTimePick: () {}, onDiscard: () {}),
                  if (showCompleted)
                    _BannerTodoItem(block: previewBlockCompleted, onStatusToggle: () {}, onTimePick: () {}, onDiscard: () {}),
                ],
              );
            case TodoStyle.grid:
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _BannerTodoItem(block: previewBlockOngoing, isGridItem: true, onStatusToggle: () {}, onTimePick: () {}, onDiscard: () {})),
                        const SizedBox(width: 8),
                        Expanded(child: _BannerTodoItem(block: previewBlockThird, isGridItem: true, onStatusToggle: () {}, onTimePick: () {}, onDiscard: () {})),
                    ],
                  ),
                  if (showCompleted)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _BannerTodoItem(block: previewBlockCompleted, onStatusToggle: () {}, onTimePick: () {}, onDiscard: () {}),
                    ),
                ],
              );
          }
        }

        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "待办插件设置",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                const Text("待办样貌", style: TextStyle(fontSize: 14, color: Colors.grey)),
                const SizedBox(height: 8),

                Row(
                  children: TodoStyle.values.map((style) {
                    final isSelected = todoStyle == style;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          String newLayout;
                          switch (style) {
                            case TodoStyle.banner:
                              newLayout = 'banner';
                              break;
                            case TodoStyle.grid:
                              newLayout = 'grid'; 
                              break;
                            case TodoStyle.list:
                            default:
                              newLayout = 'list';
                              break;
                          }
                          provider.updateConfig(todoLayout: newLayout);
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF5858BC) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            todoStyleNames[style]!, 
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200, width: 1),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: buildPreview(),
                ),

                const SizedBox(height: 12),
                const Divider(),

                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "显示已完成待办",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      Transform.scale(
                        scale: 0.6, 
                        child: Switch(
                          value: showCompleted,
                          activeColor: const Color(0xFF5858BC),
                          onChanged: (val) {
                            provider.updateConfig(todoShowCompleted: val);
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("关闭", style: TextStyle(color: Color(0xFF5858BC))),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TodoListTabPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, 12);
    path.quadraticBezierTo(0, 0, 12, 0);
    path.lineTo(size.width - 25, 0); 
    path.quadraticBezierTo(size.width - 15, 0, size.width - 10, 10); 
    path.lineTo(size.width - 5, size.height - 10); 
    path.quadraticBezierTo(size.width, size.height, size.width + 10, size.height); 

    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HexagonPainter extends CustomPainter {
  final Color color;
  final PaintingStyle style;

  _HexagonPainter({required this.color, this.style = PaintingStyle.fill}); 

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = style
      ..strokeWidth = 2; 
    
    final path = Path();
    final w = size.width;
    final h = size.height;
    final centerX = w / 2;
    final centerY = h / 2;
    final radius = w / 2;
    const double cornerRadius = 1.0; 

    final List<Offset> points = [];
    for (int i = 0; i < 6; i++) {
      double angle = (60 * i - 30) * math.pi / 180;
      points.add(Offset(
        centerX + radius * math.cos(angle),
        centerY + radius * math.sin(angle),
      ));
    }

    for (int i = 0; i < 6; i++) {
      Offset current = points[i];
      Offset next = points[(i + 1) % 6];
      Offset prev = points[(i - 1 + 6) % 6];

      Offset toPrev = prev - current;
      double distPrev = toPrev.distance;
      Offset vecPrev = toPrev / distPrev;

      Offset toNext = next - current;
      double distNext = toNext.distance;
      Offset vecNext = toNext / distNext;

      Offset start = current + vecPrev * cornerRadius;
      Offset end = current + vecNext * cornerRadius;

      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(current.dx, current.dy, end.dx, end.dy);
    }
    path.close();
    
    canvas.drawPath(path, paint);
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SearchBoxHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SearchBoxHeaderDelegate({required this.child});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: const Color(0xFF5858BC), 
      child: child,
    );
  }

  @override
  double get maxExtent => 64.0; 

  @override
  double get minExtent => 64.0;

  @override
  bool shouldRebuild(covariant _SearchBoxHeaderDelegate oldDelegate) {
    return true;
  }
}

class _DeleteIcon extends StatefulWidget {
  final VoidCallback onTap;

  const _DeleteIcon({required this.onTap});

  @override
  State<_DeleteIcon> createState() => _DeleteIconState();
}

class _DeleteIconState extends State<_DeleteIcon> {
  bool _isActive = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        setState(() {
          _isActive = true;
        });
        await Future.delayed(const Duration(milliseconds: 150));
        if (mounted) {
          setState(() {
            _isActive = false;
          });
          widget.onTap();
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(2.0), 
        child: Icon(
          Icons.delete_outline_rounded,
          size: 16,
          color: _isActive ? Colors.red : Colors.grey[400],
        ),
      ),
    );
  }
}

class _AlarmIcon extends StatelessWidget {
  final bool hasTime;
  final bool hasAlarm; 
  final VoidCallback onTap;

  const _AlarmIcon({
    required this.hasTime,
    required this.hasAlarm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.alarm_rounded,
              size: 16,
              color: hasTime ? const Color(0xFF5858BC) : Colors.grey[300],
            ),
            if (hasAlarm)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScrollButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ScrollButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.9),
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Icon(icon, color: const Color(0xFF5858BC), size: 24),
        ),
      ),
    );
  }
}

class _AnimatedCircleCheckbox extends StatefulWidget {
  final bool isDone;
  final Color themeColor;
  final VoidCallback onTap;

  const _AnimatedCircleCheckbox({
    required this.isDone,
    required this.themeColor,
    required this.onTap,
  });

  @override
  State<_AnimatedCircleCheckbox> createState() => _AnimatedCircleCheckboxState();
}

class _AnimatedCircleCheckboxState extends State<_AnimatedCircleCheckbox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: widget.themeColor,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(_AnimatedCircleCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isDone != oldWidget.isDone) {
      if (widget.isDone) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return GestureDetector(
          onTap: widget.onTap,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              width: 16, 
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.isDone ? widget.themeColor : Colors.black,
                  width: 1.5,
                ),
                color: widget.isDone ? widget.themeColor : Colors.transparent,
              ),
              child: widget.isDone
                  ? const Icon(Icons.check, size: 10, color: Colors.white)
                  : null,
            ),
          ),
        );
      },
    );
  }
}