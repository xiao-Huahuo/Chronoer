import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/time_block_provider.dart';
import '../time_block/time_block_list_screen.dart';
import '../time_block/create_block_screen.dart';
import '../profile/profile_screen.dart';
import '../stats/stats_screen.dart';
import 'widgets/expandable_fab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _handleCreate(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateBlockScreen(initialTag: type),
      ),
    ).then((_) {
      Provider.of<TimeBlockProvider>(context, listen: false).fetchBlocks();
    });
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
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      
      // 使用自定义的 Location，忽略 SnackBar
      floatingActionButtonLocation: const FixedCenterDockedFabLocation(),
      floatingActionButton: Transform.translate(
        offset: const Offset(0, 20),
        child: ExpandableFab(
          distance: 100.0,
          children: [
            ActionButton(
              onPressed: () => _handleCreate("事件"),
              icon: const Icon(Icons.event),
              label: "事件",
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
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        elevation: 10,
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: 40,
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
    );
  }

  Widget _buildTabItem(int index, IconData icon) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? const Color(0xFF00E2DC) : Colors.grey;
    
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

// 自定义 FAB 位置，不避让 SnackBar
class FixedCenterDockedFabLocation extends FloatingActionButtonLocation {
  const FixedCenterDockedFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX = (scaffoldGeometry.scaffoldSize.width - scaffoldGeometry.floatingActionButtonSize.width) / 2.0;
    // contentBottom 是 BottomNavigationBar 的顶部位置
    final double fabY = scaffoldGeometry.contentBottom - scaffoldGeometry.floatingActionButtonSize.height / 2.0;
    return Offset(fabX, fabY);
  }
}