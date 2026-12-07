import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/screens/home_screen.dart';
import 'package:garbage_collection_app/screens/navigation/profile_screen.dart';
import 'package:garbage_collection_app/screens/navigation_views/recycle_screen.dart';
import 'package:garbage_collection_app/screens/subscription/scheduled_pickups_screen.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:google_fonts/google_fonts.dart';

class BottomNavigationBarWidget extends StatefulWidget {
  const BottomNavigationBarWidget({super.key});

  @override
  State<BottomNavigationBarWidget> createState() =>
      _BottomNavigationBarWidgetState();
}

class _BottomNavigationBarWidgetState extends State<BottomNavigationBarWidget> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return _buildNavigation(context);
  }

  Widget _buildNavigation(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final destinations = <_NavigationDestination>[
      const _NavigationDestination(
        screen: HomeScreen(),
        label: 'Home',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
      ),
      const _NavigationDestination(
        screen: RecycleScreen(),
        label: 'Recycle',
        icon: Icons.recycling_outlined,
        selectedIcon: Icons.recycling,
      ),
      const _NavigationDestination(
        screen: ProfileScreen(),
        label: 'Profile',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
      const _NavigationDestination(
        screen: ScheduledPickupsScreen(),
        label: 'Schedule',
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month,
      ),
      _NavigationDestination(
        screen: const SizedBox.shrink(),
        label: 'Log out',
        icon: Icons.logout_outlined,
        selectedIcon: Icons.logout,
        onSelected: _confirmLogout,
      ),
    ];
    final selectedIndex = _selectedIndex < destinations.length
        ? _selectedIndex
        : 0;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 800) {
            return destinations[selectedIndex].screen;
          }

          return Row(
            children: [
              NavigationRail(
                extended: constraints.maxWidth >= 1200,
                backgroundColor: colors.surface,
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) =>
                    _selectDestination(index, destinations),
                selectedIconTheme: IconThemeData(color: AppColors.orange),
                unselectedIconTheme: IconThemeData(color: Colors.grey[500]),
                selectedLabelTextStyle: GoogleFonts.nunito(
                  color: AppColors.orange,
                  fontWeight: FontWeight.w700,
                ),
                destinations: destinations.map((destination) {
                  return NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: Text(destination.label),
                  );
                }).toList(),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colors.outlineVariant,
              ),
              Expanded(child: destinations[selectedIndex].screen),
            ],
          );
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (MediaQuery.sizeOf(context).width >= 800) {
            return const SizedBox.shrink();
          }

          return BottomNavigationBar(
            currentIndex: selectedIndex,
            onTap: (index) => _selectDestination(index, destinations),
            type: BottomNavigationBarType.fixed,
            backgroundColor: colors.surface,
            selectedItemColor: AppColors.orange,
            unselectedItemColor: Colors.grey[500],
            selectedLabelStyle: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            items: destinations.map((destination) {
              return BottomNavigationBarItem(
                icon: Icon(destination.icon),
                activeIcon: Icon(destination.selectedIcon),
                label: destination.label,
              );
            }).toList(),
          );
        },
      ),
    );
  }

  void _selectDestination(
    int index,
    List<_NavigationDestination> destinations,
  ) {
    final onSelected = destinations[index].onSelected;
    if (onSelected != null) {
      onSelected();
      return;
    }
    setState(() => _selectedIndex = index);
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await AccountService().logout();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to log out: $error')));
    }
  }
}

class _NavigationDestination {
  final Widget screen;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final VoidCallback? onSelected;

  const _NavigationDestination({
    required this.screen,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.onSelected,
  });
}
