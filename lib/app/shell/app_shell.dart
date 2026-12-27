import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/design_system.dart';
import '../../features/documents/application/document_library_controller.dart';
import '../../features/settings/application/settings_controller.dart';

enum AppDestination {
  home(
    label: 'Home',
    title: 'NEXOR',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  translator(
    label: 'Translator',
    title: 'Translator',
    icon: Icons.translate_outlined,
    selectedIcon: Icons.translate,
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

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.settingsController,
    required this.documentLibraryController,
  });

  final StatefulNavigationShell navigationShell;
  final SettingsController settingsController;
  final DocumentLibraryController documentLibraryController;

  AppDestination get _selectedDestination {
    return AppDestination.values[navigationShell.currentIndex];
  }

  void _selectDestination(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(_selectedDestination.title),
      actions: [
        if (_selectedDestination == AppDestination.home)
          IconButton(
            tooltip: 'Refresh documents',
            onPressed: () => unawaited(documentLibraryController.refresh()),
            icon: const Icon(Icons.refresh),
          ),
      ],
    );
  }

  Widget _buildBody() {
    return navigationShell;
  }

  Widget _buildCompactLayout() {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedDestination.index,
        onDestinationSelected: _selectDestination,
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

  Widget _buildExpandedLayout() {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Row(
        children: [
          SafeArea(
            top: false,
            child: NavigationRail(
              selectedIndex: _selectedDestination.index,
              onDestinationSelected: _selectDestination,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final destination in AppDestination.values)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: Text(destination.label),
                  ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (NexorBreakpoints.isCompact(constraints.maxWidth)) {
          return _buildCompactLayout();
        }
        return _buildExpandedLayout();
      },
    );
  }
}
