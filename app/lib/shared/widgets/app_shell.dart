import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final selectedIndex = _selectedIndexFor(location);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => _goToTab(context, index),
        destinations: const [
          NavigationDestination(
            selectedIcon: Icon(Icons.view_stream_rounded),
            icon: Icon(Icons.view_stream_outlined),
            label: '订阅',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.travel_explore_rounded),
            icon: Icon(Icons.travel_explore_outlined),
            label: '探索',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.person_rounded),
            icon: Icon(Icons.person_outline_rounded),
            label: '我的',
          ),
        ],
      ),
    );
  }

  int _selectedIndexFor(String location) {
    if (location.startsWith('/subscriptions')) {
      return 0;
    }
    if (location.startsWith('/explore')) {
      return 1;
    }
    if (location.startsWith('/profile')) {
      return 2;
    }
    return 0;
  }

  void _goToTab(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/subscriptions');
        return;
      case 1:
        context.go('/explore');
        return;
      case 2:
        context.go('/profile');
        return;
    }
  }
}
