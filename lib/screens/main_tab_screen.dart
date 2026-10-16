import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'progress_screen.dart';

class MainTabScreen extends StatefulWidget {
  final int initialIndex;

  const MainTabScreen({super.key, this.initialIndex = 0});

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onNavigateTab: _onTabSelected),
      const ExploreScreen(),
      ProgressScreen(onNavigateTab: _onTabSelected),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primaryPale,
          elevation: 0,
          destinations: const [
            NavigationDestination(
              icon: Text('🌱', style: TextStyle(fontSize: 20)),
              selectedIcon: Text('🌱', style: TextStyle(fontSize: 22)),
              label: 'Today',
            ),
            NavigationDestination(
              icon: Text('🔍', style: TextStyle(fontSize: 20)),
              selectedIcon: Text('🔍', style: TextStyle(fontSize: 22)),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Text('🪴', style: TextStyle(fontSize: 20)),
              selectedIcon: Text('🪴', style: TextStyle(fontSize: 22)),
              label: 'Growth',
            ),
          ],
        ),
      ),
    );
  }
}
