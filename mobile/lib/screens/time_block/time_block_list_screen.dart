import 'dart:async';
import 'dart:math' as math;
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
import 'widgets/time_picker_sheet.dart'; // 引入新组件
import 'widgets/time_range_dialog.dart'; // 引入新的时间范围选择对话框
import '../schedule/schedule_screen.dart'; // 引入 ScheduleScreen
import '../home/widgets/create_event_dialog.dart'; // 引入创建待办对话框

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
  
  // 新增：控制是否显示已完成待办
  bool _showCompleted = true;
  
  // 新增：控制总览页是否显示已完成
  bool _showCompletedOverview = false;
  
  // 新增：待办样式
  TodoStyle _todoStyle = TodoStyle.list;
  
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

  // 统一排序逻辑
  int _compareTimeBlocks(TimeBlock a, TimeBlock b) {
    // 1. 状态排序
    // 顺序: 进行中 > 超时 > 已完成 > 已废弃 > 未知
    // 对应 TimeStatus 值: planning(1), timeout(4), completed(2), deserted(3), none(0)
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

    // 2. 开始时间排序
    // 有开始时间 > 无限时
    if (a.timeFrom != null && b.timeFrom == null) return -1;
    if (a.timeFrom == null && b.timeFrom != null) return 1;
    if (a.timeFrom != null && b.timeFrom != null) {
      int timeCompare = a.timeFrom!.compareTo(b.timeFrom!);
      if (timeCompare != 0) return timeCompare;
    }

    // 3. 字母排序 (逐字符比较)
    // 数字 0~9 > 小写 a~z > 大写 A~Z > 其他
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
      
      // 同类型，直接比较字符编码
      return charA.compareTo(charB);
    }
    
    // 如果前缀都相同，长度短的排前面
    return titleA.length.compareTo(titleB.length);
  }

  // 切换状态逻辑
  Future<void> _toggleBlockStatus(TimeBlock block) async {
    TimeStatus newStatus;
    
    if (block.status == TimeStatus.planning || block.status == TimeStatus.timeout) {
      // 计划中/超时 -> 已完成
      newStatus = TimeStatus.completed;
    } else if (block.status == TimeStatus.completed || block.status == TimeStatus.deserted) {
      // 已完成/已废弃 -> 根据时间判断是计划中还是超时
      final now = DateTime.now();
      if (block.timeTo != null && block.timeTo!.isBefore(now)) {
        newStatus = TimeStatus.timeout;
      } else {
        newStatus = TimeStatus.planning;
      }
    } else {
      // 其他情况（如未知），默认转为计划中
      newStatus = TimeStatus.planning;
    }

    // 调用 Provider 更新状态
    final success = await Provider.of<TimeBlockProvider>(context, listen: false)
        .editBlock(block.id!, {'status': newStatus.value});
        
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('更新状态失败')),
      );
    }
  }

  // 带动画的切换状态
  Future<void> _toggleBlockStatusWithAnimation(TimeBlock block) async {
    // 等待动画完成（300ms）
    await Future.delayed(const Duration(milliseconds: 300));
    // 动画完成后更新状态
    await _toggleBlockStatus(block);
  }

  // 废弃待办
  Future<void> _discardBlock(TimeBlock block) async {
    final success = await Provider.of<TimeBlockProvider>(context, listen: false)
        .editBlock(block.id!, {'status': TimeStatus.deserted.value});
        
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('操作失败')),
      );
    }
  }



  // 设置起止时间 (使用新的 TimeRangeDialog)
  Future<void> _pickTimeRange(TimeBlock block) async {
    await showDialog(
      context: context,
      builder: (context) {
        return TimeRangeDialog(
          initialStart: block.timeFrom,
          initialEnd: block.timeTo,
          initialHasAlarm: block.hasAlarm, // 传递初始闹钟状态
          onSave: (newStart, newEnd, hasAlarm) async { // 接收闹钟状态
            // 准备更新数据
            final updates = <String, dynamic>{
              'time_from': newStart?.toIso8601String(),
              'time_to': newEnd?.toIso8601String(),
              'has_alarm': hasAlarm, // 更新闹钟状态
            };

            // 如果清除了时间，且当前状态是超时，则重置为计划中
            if (newStart == null && newEnd == null && block.status == TimeStatus.timeout) {
              updates['status'] = TimeStatus.planning.value;
            }
            
            final provider = Provider.of<TimeBlockProvider>(context, listen: false);
            await provider.editBlock(block.id!, updates);
            
            // 强制刷新列表，以获取后端计算后的最新状态 (如超时变进行中)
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
        return _TodoSettingsDialog(
          initialShowCompleted: _showCompleted,
          initialTodoStyle: _todoStyle,
          onShowCompletedChanged: (val) {
            setState(() {
              _showCompleted = val;
            });
          },
          onTodoStyleChanged: (style) {
            setState(() {
              _todoStyle = style;
            });
          },
        );
      },
    );
  }

  // 新增：处理添加待办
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
                                onTap: (index) {
                                  setState(() {}); // 触发 rebuild 以切换页面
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
                        // 待办页面内容
                        _buildTodoListSliver(provider.blocks)
                      else if (_tabController.index == 2)
                        // 计划页面内容 (替换为 ScheduleScreen)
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

  // 新增：待办列表 Sliver
  Widget _buildTodoListSliver(List<TimeBlock> blocks) {
    // 过滤出待办事项 (包含 "待办" 和 "事件")
    var todoBlocks = blocks.where((b) => b.tag != "计划" && b.tag != "课程").toList();
    
    // 过滤已完成 (如果开关关闭)
    if (!_showCompleted) {
      todoBlocks = todoBlocks.where((b) => b.status != TimeStatus.completed && b.status != TimeStatus.deserted).toList();
    }
    
    // 应用统一排序逻辑
    todoBlocks.sort(_compareTimeBlocks);

    // 最小高度逻辑：至少显示 5 个 item 的高度
    // 假设每个 item 高度约 50 (padding 12*2 + content 20 + divider 1)
    const double minItemHeight = 50.0;
    const int minItems = 5;
    final double minHeight = minItems * minItemHeight;

    // 根据样式构建待办列表内容
    Widget buildTodoContent() {
      switch (_todoStyle) {
        case TodoStyle.list:
          return Column(
            mainAxisSize: MainAxisSize.min, // 关键：适应内容高度，防止无限高度错误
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
                child: _buildBannerTodoItem(block),
              );
            }),
          );
        case TodoStyle.grid:
          // 处理网格布局，每两行显示两个项目
          final List<Widget> gridItems = [];
          for (int i = 0; i < todoBlocks.length; i += 2) {
            final List<Widget> rowItems = [];
            rowItems.add(Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 8, top: 8, bottom: 8),
                child: _buildBannerTodoItem(todoBlocks[i], isGridItem: true),
              ),
            ));
            if (i + 1 < todoBlocks.length) {
              rowItems.add(Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, right: 16, top: 8, bottom: 8),
                  child: _buildBannerTodoItem(todoBlocks[i + 1], isGridItem: true),
                ),
              ));
            } else {
              // 如果是奇数个，添加一个空的Expanded来保持布局平衡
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
            // 待办区容器
            if (index == 0) {
              return Stack(
                clipBehavior: Clip.none, // 允许子组件溢出 (为了开关往上移)
                children: [
                  // 文件夹 Tab (左上角特征)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: CustomPaint(
                      size: const Size(100, 24), // 降低高度 30 -> 24
                      painter: _TodoListTabPainter(),
                    ),
                  ),
                  
                  // 右上角：加号按钮 (新增)
                  Positioned(
                    top: -14, // 稍微上移以对齐中心
                    right: 48, // 靠近齿轮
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

                  // 右上角：设置齿轮 (六边形线框 + 圆环)
                  Positioned(
                    top: -10, // 微调 top
                    right: 16, // 向左偏移
                    child: InkWell(
                      onTap: _showSettingsDialog,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 24, // 缩小尺寸
                        height: 24,
                        alignment: Alignment.center,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // 绘制六边形线框 (圆角)
                            CustomPaint(
                              size: const Size(20, 20), // 缩小尺寸
                              painter: _HexagonPainter(
                                color: Colors.white, 
                                style: PaintingStyle.stroke 
                              ),
                            ),
                            // 中间的圆环
                            Container(
                              width: 8, // 缩小: 12 -> 8
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5), // 圆环
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // 文件夹主体
                  Container(
                    margin: const EdgeInsets.only(top: 20), // 留出 Tab 高度 25 -> 20
                    constraints: BoxConstraints(minHeight: minHeight), // 最小高度限制
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(12),
                        bottomLeft: Radius.circular(12),
                        bottomRight: Radius.circular(12),
                        topLeft: Radius.zero, 
                      ),
                      // 宽度与附属功能区一致 (由 margin: 16 控制)
                    ),
                    child: buildTodoContent(),
                  ),
                ],
              );
            }
            return null;
          },
          childCount: 1, // 作为一个整体容器返回
        ),
      ),
    );
  }

  // 构建横幅样式的待办项
  Widget _buildBannerTodoItem(TimeBlock block, {bool isGridItem = false}) {
    final isDone = block.status == TimeStatus.completed || block.status == TimeStatus.deserted;
    final isTimeout = block.status == TimeStatus.timeout;
    final isDeserted = block.status == TimeStatus.deserted;
    final blockColor = _parseColor(block.color);

    // 主题色
    const themeColor = Color(0xFF5858BC);

    // 状态颜色逻辑
    Color statusColor;
    if (isDeserted) {
      statusColor = Colors.grey;
    } else if (isDone) {
      statusColor = themeColor;
    } else {
      statusColor = block.status.color;
    }

    // 方块模式布局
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
            // 上层：最左边放圆形复选框
            Row(
              children: [
                _AnimatedCircleCheckbox(
                  isDone: isDone,
                  themeColor: themeColor,
                  onTap: () => _toggleBlockStatusWithAnimation(block),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 8),
            // 中层：放标题
            Expanded(
              child: Text(
                block.title,
                style: TextStyle(
                  color: isDone ? Colors.grey : (isTimeout ? Colors.red : Colors.black87),
                  decoration: isDone ? TextDecoration.lineThrough : null,
                  fontWeight: isTimeout ? FontWeight.bold : FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            // 下层：左边放闹钟、垃圾桶、状态和颜色点
            Row(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 已完成或者已废弃的待办不需要显示钟和垃圾桶
                    if (!isDone) ...[
                      InkWell(
                        onTap: () => _pickTimeRange(block),
                        child: Stack(
                          children: [
                            Icon(
                              Icons.alarm_rounded,
                              size: 16,
                              color: block.hasAlarm ? themeColor : Colors.grey,
                            ),
                            // 有闹钟就加红点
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
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () => _discardBlock(block),
                        child: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.grey),
                      ),
                      const SizedBox(width: 4),
                    ],
                    // 状态文字 + 颜色框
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
                    // 颜色圆点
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
          ],
        ),
      );
    }

    // 横幅模式使用原来的布局
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          // 左侧圆形 - 只有点击这里才完成待办
          _AnimatedCircleCheckbox(
            isDone: isDone,
            themeColor: themeColor,
            onTap: () => _toggleBlockStatusWithAnimation(block),
          ),
          const SizedBox(width: 12),
          // 标题
          Expanded(
            child: Text(
              block.title,
              style: TextStyle(
                color: isDone ? Colors.grey : (isTimeout ? Colors.red : Colors.black87),
                decoration: isDone ? TextDecoration.lineThrough : null,
                fontWeight: isTimeout ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
          // 右侧图标
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 已完成或者已废弃的待办不需要显示钟和垃圾桶
              if (!isDone) ...[
                InkWell(
                  onTap: () => _pickTimeRange(block),
                  child: Stack(
                    children: [
                      Icon(
                        Icons.alarm_rounded,
                        size: 16,
                        color: block.hasAlarm ? themeColor : Colors.grey,
                      ),
                      // 有闹钟就加红点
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
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => _discardBlock(block),
                  child: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.grey),
                ),
                const SizedBox(width: 4),
              ],
              // 状态文字 + 颜色框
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
              // 颜色圆点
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

  Widget _buildCircleSection(List<TimeBlock> blocks) {
    // 根据 Tab 过滤数据
    List<TimeBlock> filteredBlocks = blocks;
    if (_tabController.index == 1) {
      filteredBlocks = blocks.where((b) => b.tag == "待办" || b.tag == "事件").toList();
    } else if (_tabController.index == 2) {
      filteredBlocks = blocks.where((b) => b.tag == "计划").toList();
    }
    
    // 新增：根据开关过滤已完成/已废弃
    if (!_showCompletedOverview) {
      filteredBlocks = filteredBlocks.where((b) => b.status != TimeStatus.completed && b.status != TimeStatus.deserted).toList();
    }

    final sortedBlocks = List<TimeBlock>.from(filteredBlocks);
    // 应用统一排序逻辑
    sortedBlocks.sort(_compareTimeBlocks);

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

        return Stack(
          clipBehavior: Clip.none, // 允许开关溢出
          children: [
            // 晶体块容器 (放在底层)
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
            ),

            // 开关 (放在顶层，确保可点击)
            Positioned(
              top: -9,
              left: 36, // 调整左边距
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("显示已完成", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)), // 字体 12, 颜色 grey
                  Transform.scale(
                    scale: 0.5, // 修改这里：从 0.6 改为 0.5
                    child: Switch(
                      value: _showCompletedOverview,
                      activeColor: const Color(0xFF5858BC), // 主题色
                      activeTrackColor: const Color(0xFF5858BC).withOpacity(0.3),
                      inactiveThumbColor: Colors.grey,
                      inactiveTrackColor: Colors.grey.withOpacity(0.1),
                      onChanged: (val) {
                        setState(() {
                          _showCompletedOverview = val;
                        });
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
    
    // 判断超时状态
    final isTimeout = block.status == TimeStatus.timeout;
    
    // 标题颜色
    final titleColor = isTimeout ? Colors.red : Colors.black;
    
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

// 提取的待办事项 Widget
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

    // 标题样式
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

    // 主题色
    const themeColor = Color(0xFF5858BC);

    // 状态颜色逻辑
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
              // 左侧小圆形 (黑色边框，带动画)
              _AnimatedCircleCheckbox(
                isDone: isDone,
                themeColor: themeColor,
                onTap: onStatusToggle,
              ),
              const SizedBox(width: 8), // 调整间距

              // 标题 (使用 Expanded 占据剩余空间)
              Expanded(
                child: Text(
                  block.title,
                  style: TextStyle(
                    color: titleColor,
                    decoration: decoration,
                    decorationColor: Colors.grey, // 显式设置删除线颜色
                    decorationThickness: 2.0, // 加粗删除线
                    fontSize: 14,
                    fontWeight: titleWeight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(width: 8), // 标题和右侧的间距

              // 分隔符 "|" (黑色)
              Container(
                width: 1,
                height: 16,
                color: Colors.black, // 黑色分隔符
                margin: const EdgeInsets.symmetric(horizontal: 4),
              ),
              
              const SizedBox(width: 4),

              // 右侧状态和颜色点 (不使用 Expanded，自然撑开)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 闹钟图标 (仅在未完成/未废弃时显示)
                  if (!isDone && onTimePick != null) ...[
                    _AlarmIcon(
                      hasTime: block.timeFrom != null || block.timeTo != null,
                      hasAlarm: block.hasAlarm, // 传递闹钟状态
                      onTap: onTimePick!,
                    ),
                    const SizedBox(width: 2), // 减小间距 4 -> 2
                  ],

                  // 垃圾桶图标 (仅在未完成/未废弃时显示)
                  if (!isDone && onDiscard != null) ...[
                    _DeleteIcon(
                      onTap: onDiscard!,
                    ),
                    const SizedBox(width: 2), // 减小间距 4 -> 2
                  ],

                  // 状态文字 + 颜色框
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: statusColor, width: 1), // 使用计算后的颜色
                      borderRadius: BorderRadius.circular(8), // 运动场圆角
                    ),
                    child: Text(
                      block.status.label,
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor, // 使用计算后的颜色
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // 颜色圆点 (保留)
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
        // 分割线 (最后一行不显示)
        if (!isLast)
          const Divider(
            height: 1,
            color: Colors.black, // 黑线隔开
            indent: 16,
            endIndent: 16,
            thickness: 1.5, // 加粗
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

// 待办插件设置对话框
class _TodoSettingsDialog extends StatefulWidget {
  final bool initialShowCompleted;
  final TodoStyle initialTodoStyle;
  final ValueChanged<bool> onShowCompletedChanged;
  final ValueChanged<TodoStyle> onTodoStyleChanged;

  const _TodoSettingsDialog({
    required this.initialShowCompleted,
    required this.initialTodoStyle,
    required this.onShowCompletedChanged,
    required this.onTodoStyleChanged,
  });

  @override
  State<_TodoSettingsDialog> createState() => _TodoSettingsDialogState();
}

class _TodoSettingsDialogState extends State<_TodoSettingsDialog> {
  late bool _showCompleted;
  late TodoStyle _todoStyle;

  @override
  void initState() {
    super.initState();
    _showCompleted = widget.initialShowCompleted;
    _todoStyle = widget.initialTodoStyle;
  }

  @override
  Widget build(BuildContext context) {
    // 模拟数据用于预览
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

    // 根据样式构建预览
    Widget buildPreview() {
      switch (_todoStyle) {
        case TodoStyle.list:
          return Column(
            children: [
              _TodoItem(
                block: previewBlockOngoing,
                isLast: !_showCompleted, // 如果不显示已完成，这就是最后一个
                onStatusToggle: () {}, // 预览模式不响应
                onTimePick: () {},
                onDiscard: () {},
              ),
              if (_showCompleted)
                _TodoItem(
                  block: previewBlockCompleted,
                  isLast: true,
                  onStatusToggle: () {},
                  onTimePick: null, // 已完成不显示闹钟
                  onDiscard: null, // 已完成不显示删除
                ),
            ],
          );
        case TodoStyle.banner:
          return Column(
            children: [
              _buildBannerTodoItem(previewBlockOngoing),
              if (_showCompleted)
                _buildBannerTodoItem(previewBlockCompleted),
            ],
          );
        case TodoStyle.grid:
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildBannerTodoItem(previewBlockOngoing, isGridItem: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildBannerTodoItem(previewBlockThird, isGridItem: true)),
                ],
              ),
              if (_showCompleted)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _buildBannerTodoItem(previewBlockCompleted),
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
            
            // 样式选择器
            Row(
              children: TodoStyle.values.map((style) {
                final isSelected = _todoStyle == style;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _todoStyle = style;
                      });
                      widget.onTodoStyleChanged(style);
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF5858BC) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        todoStyleNames[style]!, // todoStyleNames 已在外部定义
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
            
            // 预览区域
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
            
            // 开关区域 (自定义布局)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 左侧文字：缩小，靠左
                  const Text(
                    "显示已完成待办", 
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  // 右侧开关：缩小，靠右
                  Transform.scale(
                    scale: 0.6, // 缩小一倍 (0.6 左右比较合适，太小看不清)
                    child: Switch(
                      value: _showCompleted,
                      activeColor: const Color(0xFF5858BC),
                      onChanged: (val) {
                        setState(() {
                          _showCompleted = val;
                        });
                        widget.onShowCompletedChanged(val);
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
  }

  // 构建横幅样式的待办项
  Widget _buildBannerTodoItem(TimeBlock block, {bool isGridItem = false}) {
    final isDone = block.status == TimeStatus.completed || block.status == TimeStatus.deserted;
    final isTimeout = block.status == TimeStatus.timeout;
    final isDeserted = block.status == TimeStatus.deserted;

    // 标题样式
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

    // 主题色
    const themeColor = Color(0xFF5858BC);

    // 状态颜色逻辑
    Color statusColor;
    if (isDeserted) {
      statusColor = Colors.grey;
    } else if (isDone) {
      statusColor = themeColor;
    } else {
      statusColor = block.status.color;
    }

    // 方块模式布局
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
            // 上层：最左边放圆形复选框
            Row(
              children: [
                _AnimatedCircleCheckbox(
                  isDone: isDone,
                  themeColor: themeColor,
                  onTap: () {},
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 8),
            // 中层：放标题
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
            // 下层：左边放闹钟、垃圾桶、状态和颜色点
            Row(
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 闹钟图标 (仅在未完成/未废弃时显示)
                        if (!isDone)
                          InkWell(
                            onTap: () {},
                            child: Stack(
                              children: [
                                Icon(
                                  Icons.alarm_rounded,
                                  size: 14,
                                  color: block.hasAlarm ? themeColor : Colors.grey,
                                ),
                                // 有闹钟就加红点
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

                        // 垃圾桶图标 (仅在未完成/未废弃时显示)
                        if (!isDone)
                          InkWell(
                            onTap: () {},
                            child: const Icon(Icons.delete_outline_rounded, size: 14, color: Colors.grey),
                          ),
                        if (!isDone)
                          const SizedBox(width: 3),

                        // 状态文字 + 颜色框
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
                        // 颜色圆点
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

    // 横幅模式使用现代布局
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
          // 左侧小圆形 (黑色边框，带动画)
          _AnimatedCircleCheckbox(
            isDone: isDone,
            themeColor: themeColor,
            onTap: () {},
          ),
          const SizedBox(width: 8),

          // 标题 (使用 Expanded 占据剩余空间)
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

          // 分隔符 "|" (黑色)
          Container(
            width: 1,
            height: 16,
            color: Colors.black,
            margin: const EdgeInsets.symmetric(horizontal: 4),
          ),
          
          const SizedBox(width: 4),

          // 右侧状态和颜色点
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 闹钟图标 (仅在未完成/未废弃时显示)
              if (!isDone)
                InkWell(
                  onTap: () {},
                  child: Stack(
                    children: [
                      Icon(
                        Icons.alarm_rounded,
                        size: 16,
                        color: block.hasAlarm ? themeColor : Colors.grey,
                      ),
                      // 有闹钟就加红点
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

              // 垃圾桶图标 (仅在未完成/未废弃时显示)
              if (!isDone)
                InkWell(
                  onTap: () {},
                  child: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.grey),
                ),
              if (!isDone)
                const SizedBox(width: 4),

              // 状态文字 + 颜色框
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
              // 颜色圆点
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

  // 解析颜色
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

// 待办列表 Tab Painter
class _TodoListTabPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path();
    // 左下角
    path.moveTo(0, size.height);
    // 左上角 (圆角)
    path.lineTo(0, 12);
    path.quadraticBezierTo(0, 0, 12, 0);
    // 右上角 (斜角 + 圆角)
    path.lineTo(size.width - 25, 0); // 留出斜角空间
    // 绘制斜坡圆角
    path.quadraticBezierTo(size.width - 15, 0, size.width - 10, 10); // 上端圆角
    path.lineTo(size.width - 5, size.height - 10); // 斜坡
    path.quadraticBezierTo(size.width, size.height, size.width + 10, size.height); // 下端圆角 (连接主体)
    
    // 闭合路径
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 六边形 Painter (实心)
class _HexagonPainter extends CustomPainter {
  final Color color;
  final PaintingStyle style;

  _HexagonPainter({required this.color, this.style = PaintingStyle.fill}); // 改为 fill

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = style
      ..strokeWidth = 2; // 增加线宽
    
    final path = Path();
    final w = size.width;
    final h = size.height;
    final centerX = w / 2;
    final centerY = h / 2;
    final radius = w / 2;
    const double cornerRadius = 1.0; // 修改这里：3.0 -> 1.0

    final List<Offset> points = [];
    for (int i = 0; i < 6; i++) {
      double angle = (60 * i - 30) * math.pi / 180;
      points.add(Offset(
        centerX + radius * math.cos(angle),
        centerY + radius * math.sin(angle),
      ));
    }

    // 绘制圆角路径
    for (int i = 0; i < 6; i++) {
      Offset current = points[i];
      Offset next = points[(i + 1) % 6];
      Offset prev = points[(i - 1 + 6) % 6];

      // 计算控制点方向向量
      Offset toPrev = prev - current;
      double distPrev = toPrev.distance;
      Offset vecPrev = toPrev / distPrev;

      Offset toNext = next - current;
      double distNext = toNext.distance;
      Offset vecNext = toNext / distNext;

      // 起点和终点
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
        padding: const EdgeInsets.all(2.0), // 4.0 -> 2.0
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
  final bool hasAlarm; // 新增：是否开启闹钟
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
              // 如果有时间，显示晶蓝色；否则显示浅灰色
              color: hasTime ? const Color(0xFF5858BC) : Colors.grey[300],
            ),
            // 红点逻辑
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

// 带动画效果的圆形复选框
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
              width: 16, // 与清单模式一致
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