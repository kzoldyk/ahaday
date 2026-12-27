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
  final ValueNotifier<String> _exploreCategory = ValueNotifier<String>('all');

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _exploreCategory.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
  }

  void _openCategory(String category) {
    _exploreCategory.value = category;
    _onTabSelected(1);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onSelectCategory: _openCategory),
      ExploreScreen(categoryFilter: _exploreCategory),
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
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.primaryPale,
          elevation: 0,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            );
          }),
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
