import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/add_expense/screens/add_expense_screen.dart';
import '../features/nudges/screens/nudges_screen.dart';
import '../features/analytics/screens/analytics_screen.dart';
import '../features/goals/screens/goals_screen.dart';
import '../features/spending_groups/screens/spending_groups_screen.dart';
import '../features/splits/screens/splits_screen.dart';
import '../features/profile/screens/profile_screen.dart';

const double _kWideBreakpoint = 800;
const double _kContentMaxWidth = 1100;

class _Destination {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _Destination(this.icon, this.activeIcon, this.label);
}

// Mobile bottom nav — 5 items
const _mobileDestinations = <_Destination>[
  _Destination(Icons.home_outlined, Icons.home, 'Home'),
  _Destination(Icons.chat_bubble_outline, Icons.chat_bubble, 'Nudges'),
  _Destination(Icons.add, Icons.add, 'Add'),
  _Destination(Icons.bar_chart_outlined, Icons.bar_chart, 'Analytics'),
  _Destination(Icons.gps_fixed_outlined, Icons.gps_fixed, 'Goals'),
];

// Desktop side nav — all screens
const _desktopDestinations = <_Destination>[
  _Destination(Icons.home_outlined, Icons.home, 'Home'),
  _Destination(Icons.chat_bubble_outline, Icons.chat_bubble, 'Nudges'),
  _Destination(Icons.add_circle_outline, Icons.add_circle, 'Add Expense'),
  _Destination(Icons.bar_chart_outlined, Icons.bar_chart, 'Analytics'),
  _Destination(Icons.gps_fixed_outlined, Icons.gps_fixed, 'Goals'),
  _Destination(Icons.folder_outlined, Icons.folder, 'Groups'),
  _Destination(Icons.call_split, Icons.call_split, 'Splits'),
];

const _allScreens = [
  DashboardScreen(),
  NudgesScreen(),
  AddExpenseScreen(),
  AnalyticsScreen(),
  GoalsScreen(),
  SpendingGroupsScreen(),
  SplitsScreen(),
];

class ShellNavigator extends InheritedWidget {
  final void Function(int index) navigateTo;
  const ShellNavigator({super.key, required this.navigateTo, required super.child});

  static ShellNavigator? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellNavigator>();

  @override
  bool updateShouldNotify(ShellNavigator old) => false;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _select(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _kWideBreakpoint;
    final content = IndexedStack(index: _currentIndex, children: _allScreens);

    if (isWide) {
      return ShellNavigator(
        navigateTo: _select,
        child: Scaffold(
          body: Row(
            children: [
              _SideNav(currentIndex: _currentIndex, onSelect: _select),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _kContentMaxWidth),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Mobile: only first 5 destinations in bottom nav, Groups/Splits not in nav
    return ShellNavigator(
      navigateTo: _select,
      child: Scaffold(
        body: content,
        bottomNavigationBar: _BottomNav(currentIndex: _currentIndex, onSelect: _select),
      ),
    );
  }
}

class _SideNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _SideNav({required this.currentIndex, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(4, 0)),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: const Icon(Icons.bolt, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text('Tracker',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            for (var i = 0; i < _desktopDestinations.length; i++)
              _SideNavItem(
                destination: _desktopDestinations[i],
                isActive: currentIndex == i,
                onTap: () => onSelect(i),
              ),
            const Spacer(),
            // Profile at the bottom of the side nav
            Padding(
              padding: const EdgeInsets.all(12),
              child: _SideNavItem(
                destination: const _Destination(Icons.person_outline, Icons.person, 'Profile'),
                isActive: false,
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  final _Destination destination;
  final bool isActive;
  final VoidCallback onTap;

  const _SideNavItem({required this.destination, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: isActive ? AppColors.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  isActive ? destination.activeIcon : destination.icon,
                  color: isActive ? AppColors.primary : AppColors.outline,
                  size: 22,
                ),
                const SizedBox(width: 16),
                Text(
                  destination.label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? AppColors.primary : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _BottomNav({required this.currentIndex, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < _mobileDestinations.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: _mobileDestinations[i].icon,
                    activeIcon: _mobileDestinations[i].activeIcon,
                    label: _mobileDestinations[i].label,
                    isActive: currentIndex == i,
                    onTap: () => onSelect(i),
                    isCenter: i == 2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final bool isCenter;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.isCenter = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isCenter) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Center(
            heightFactor: 1.0,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isActive ? AppColors.secondaryContainer : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                color: isActive ? AppColors.primary : Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColors.primary : AppColors.outline,
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? AppColors.primary : AppColors.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
