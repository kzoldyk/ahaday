import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../widgets/ios_components.dart';
import 'explore_screen.dart';
import 'feed_screen.dart';
import 'home_screen.dart';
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

  static const List<PillNavItem> _navItems = [
    PillNavItem(
      icon: CupertinoIcons.sun_max,
      activeIcon: CupertinoIcons.sun_max_fill,
      label: 'Today',
    ),
    PillNavItem(
      icon: CupertinoIcons.rectangle_stack,
      activeIcon: CupertinoIcons.rectangle_stack_fill,
      label: 'Feed',
    ),
    PillNavItem(
      icon: CupertinoIcons.search,
      activeIcon: CupertinoIcons.search_circle_fill,
      label: 'Explore',
    ),
    PillNavItem(
      icon: CupertinoIcons.leaf_arrow_circlepath,
      activeIcon: CupertinoIcons.leaf_arrow_circlepath,
      label: 'Growth',
    ),
  ];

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
    _onTabSelected(2);
  }

  void _openQuickReset() {
    Navigator.of(context).push(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => const FeedScreen(quickReset: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onSelectCategory: _openCategory,
        onStartFeed: () => _onTabSelected(1),
        onQuickReset: _openQuickReset,
        onOpenGrowth: () => _onTabSelected(3),
      ),
      FeedScreen(onDoneForToday: () => _onTabSelected(0)),
      ExploreScreen(categoryFilter: _exploreCategory),
      ProgressScreen(
        onNavigateTab: _onTabSelected,
        onOpenSaved: () => _openCategory('saved'),
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: FrostedPillNavBar(
        items: _navItems,
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
      ),
    );
  }
}
