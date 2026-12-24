import 'package:flutter/material.dart';

import 'home_page.dart';
import 'placeholder_page.dart';

enum AppDestination {
  home(
    label: 'Home',
    title: 'NEXOR',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  projects(
    label: 'Projects',
    title: 'Projects',
    icon: Icons.folder_outlined,
    selectedIcon: Icons.folder,
  ),
  scanner(
    label: 'Scanner',
    title: 'Scanner',
    icon: Icons.document_scanner_outlined,
    selectedIcon: Icons.document_scanner,
  ),
  settings(
    label: 'Settings',
    title: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  );

  const AppDestination({
    required this.label,
    required this.title,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppDestination _selectedDestination = AppDestination.home;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedDestination.title),
        actions: [
          if (_selectedDestination == AppDestination.home)
            IconButton(
              tooltip: 'Search',
              onPressed: () {},
              icon: const Icon(Icons.search),
            ),
        ],
      ),
      body: IndexedStack(
        index: _selectedDestination.index,
        children: const [
          HomePage(),
          PlaceholderPage(
            icon: Icons.folder_outlined,
            message: 'Projects will appear here once document features '
                'are authorized and implemented.',
          ),
          PlaceholderPage(
            icon: Icons.document_scanner_outlined,
            message: 'Document and QR scanning will be added in a later '
                'authorized task.',
          ),
          PlaceholderPage(
            icon: Icons.settings_outlined,
            message: 'Theme, storage, and AI settings will be added in '
                'later authorized tasks.',
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedDestination.index,
        onDestinationSelected: (index) {
          setState(() {
            _selectedDestination = AppDestination.values[index];
          });
        },
        destinations: [
          for (final destination in AppDestination.values)
            NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}
