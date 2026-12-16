import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'services/storage_service.dart';
import 'pages/home_page.dart';
import 'pages/folders_page.dart';
import 'pages/tools_page.dart';
import 'pages/about_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService().init();
  runApp(const MemoryApp());
}

class MemoryApp extends StatelessWidget {
  const MemoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memory',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const MainScaffold(),
    );
  }
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  final GlobalKey<FoldersPageState> _foldersKey = GlobalKey();

  late final List<Widget> _pages = [
    const HomePage(),
    FoldersPage(key: _foldersKey),
    const ToolsPage(),
    const AboutPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.lightGreen.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() => _currentIndex = index);
              // 切换到分区页时刷新数据（导入等操作可能在其他页面发生）
              if (index == 1) {
                _foldersKey.currentState?.refresh();
              }
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.auto_awesome),
                label: '抽卡',
                activeIcon: Icon(Icons.auto_awesome),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.folder_outlined),
                label: '分区',
                activeIcon: Icon(Icons.folder),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.build_outlined),
                label: '工具',
                activeIcon: Icon(Icons.build),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings_outlined),
                label: '设置',
                activeIcon: Icon(Icons.settings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
