import 'package:flutter/material.dart';
import '../widgets/global_mini_player.dart';

/// Unified 6-tab application shell inspired by Bosalty with QuranHome in the
/// Mushaf slot, preserving tab scroll state via IndexedStack and docking
/// GlobalMiniPlayer above the navigation bar.
class MainShellScreen extends StatefulWidget {
  final List<Widget> pages;
  final int initialIndex;

  const MainShellScreen({
    super.key,
    required this.pages,
    this.initialIndex = 5, // Default to Mushaf / QuranHome tab
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: widget.pages,
            ),
          ),
          GlobalMiniPlayer(
            onTap: () => setState(() => _currentIndex = 3),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        indicatorColor: accent.withValues(alpha: 0.20),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'التركيز',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'السجل',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag_rounded),
            label: 'الأهداف',
          ),
          NavigationDestination(
            icon: Icon(Icons.radio_outlined),
            selectedIcon: Icon(Icons.radio_rounded),
            label: 'إذاعة',
          ),
          NavigationDestination(
            icon: Icon(Icons.wb_twilight_outlined),
            selectedIcon: Icon(Icons.wb_twilight_rounded),
            label: 'الأذكار',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'المصحف',
          ),
        ],
      ),
    );
  }
}
