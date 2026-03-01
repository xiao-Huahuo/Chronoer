import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/time_block_provider.dart';
import '../../providers/sys_config_provider.dart'; // 引入 SysConfigProvider
import '../time_block/time_block_list_screen.dart';
import '../time_block/create_block_screen.dart';
import '../profile/profile_screen.dart';
import '../stats/stats_screen.dart';
import 'widgets/expandable_fab.dart';
import 'widgets/create_event_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // 登录成功进入主页后，立即获取系统配置
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SysConfigProvider>(context, listen: false).fetchConfig();
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _handleCreate(String type) async {
    if (type == "待办") { // 修改判断条件
      final result = await showDialog<bool>(
        context: context,
        builder: (context) => const CreateEventDialog(),
      );
      
      if (result == true) {
        if (!mounted) return;
        Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("待办已创建")));
      }
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CreateBlockScreen(initialTag: type),
        ),
      ).then((_) {
        Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      const TimeBlockListScreen(),
      const Scaffold(body: Center(child: Text("课程表 (开发中)"))),
      const StatsScreen(),
      const ProfileScreen(),
    ];
    
    if (_currentIndex >= pages.length) {
      _currentIndex = 0;
    }

    return Scaffold(
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 60),
            child: IndexedStack(
              index: _currentIndex,
              children: pages,
            ),
          ),
          
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildTabItem(0, Icons.calendar_today),
                  _buildTabItem(1, Icons.school),
                  const SizedBox(width: 48),
                  _buildTabItem(2, Icons.pie_chart),
                  _buildTabItem(3, Icons.person),
                ],
              ),
            ),
          ),

          Positioned(
            bottom: 0, 
            left: 0,
            right: 0,
            child: Center(
              child: ExpandableFab(
                distance: 100.0,
                children: [
                  ActionButton(
                    onPressed: () => _handleCreate("待办"), // 修改文案
                    icon: const Icon(Icons.event),
                    label: "待办", // 修改文案
                  ),
                  ActionButton(
                    onPressed: () => _handleCreate("计划"),
                    icon: const Icon(Icons.flag),
                    label: "计划",
                  ),
                  ActionButton(
                    onPressed: () => _handleCreate("课程"),
                    icon: const Icon(Icons.school),
                    label: "课程",
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, IconData icon) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? const Color(0xFF5858BC) : Colors.grey;
    
    return InkWell(
      onTap: () => _onTabTapped(index),
      borderRadius: BorderRadius.circular(30),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        child: Icon(icon, color: color, size: 26),
      ),
    );
  }
}