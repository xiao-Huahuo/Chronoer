import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/time_block_provider.dart';
import 'providers/stats_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/sys_config_provider.dart'; // 引入 SysConfigProvider
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 初始化通知服务
  final notificationService = NotificationService();
  await notificationService.init();
  await notificationService.requestPermissions();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 定义自定义颜色
    const primaryColor = Color(0xFF00E2DC); // 青色
    const secondaryColor = Color(0xFFD4FF80); // 浅青黄
    const darkColor = Color(0xFF002059); // 深蓝
    const backgroundColor = Color(0xFFF5F7FA); // 极浅灰蓝背景

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TimeBlockProvider()),
        ChangeNotifierProvider(create: (_) => StatsProvider()),
        ChangeNotifierProvider(create: (_) => ScheduleProvider()),
        ChangeNotifierProvider(create: (_) => SysConfigProvider()), // 注册 SysConfigProvider
      ],
      child: MaterialApp(
        title: 'Chronoer',
        theme: ThemeData(
          useMaterial3: true,
          
          // 颜色方案
          colorScheme: ColorScheme.fromSeed(
            seedColor: primaryColor,
            primary: primaryColor,
            secondary: secondaryColor,
            surface: Colors.white,
            background: backgroundColor,
            onSurface: darkColor,
          ),
          
          scaffoldBackgroundColor: backgroundColor,
          
          // AppBar 主题
          appBarTheme: const AppBarTheme(
            backgroundColor: backgroundColor,
            foregroundColor: darkColor,
            elevation: 0,
            centerTitle: true,
            titleTextStyle: TextStyle(
              color: darkColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          // 按钮主题
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: darkColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          
          // 浮动按钮主题
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: secondaryColor,
            foregroundColor: darkColor,
            elevation: 0,
            shape: CircleBorder(),
          ),
          
          // 底部导航栏主题
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: secondaryColor,
            elevation: 0,
            labelTextStyle: WidgetStateProperty.all(
              const TextStyle(color: darkColor, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(color: darkColor);
              }
              return const IconThemeData(color: Colors.grey);
            }),
          ),
          
          // 输入框主题
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
        home: const AuthWrapper(),
        routes: {
          '/home': (context) => const HomeScreen(),
          '/login': (context) => const LoginScreen(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AuthProvider>(context, listen: false).checkAuth();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (auth.isAuthenticated) {
          // 登录成功后，加载系统设置
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Provider.of<SysConfigProvider>(context, listen: false).fetchConfig();
          });
          return const HomeScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}