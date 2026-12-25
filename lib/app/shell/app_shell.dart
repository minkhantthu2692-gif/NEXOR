import 'dart:async';

import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../features/documents/application/document_library_controller.dart';
import '../../features/documents/presentation/document_library_page.dart';
import '../../features/settings/application/settings_controller.dart';
import '../../features/settings/presentation/settings_page.dart';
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
  const AppShell({
    super.key,
    required this.settingsController,
    required this.documentLibraryController,
  });

  final SettingsController settingsController;
  final DocumentLibraryController documentLibraryController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppDestination _selectedDestination = AppDestination.home;

  void _selectDestination(int index) {
    setState(() {
      _selectedDestination = AppDestination.values[index];
    });
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(_selectedDestination.title),
      actions: [
        if (_selectedDestination == AppDestination.home)
          IconButton(
            tooltip: 'Refresh documents',
            onPressed: () =>
                unawaited(widget.documentLibraryController.refresh()),
            icon: const Icon(Icons.refresh),
          ),
      ],
    );
  }

  Widget _buildBody() {
    return IndexedStack(
      index: _selectedDestination.index,
      children: [
        DocumentLibraryPage(
          controller: widget.documentLibraryController,
        ),
        const PlaceholderPage(
          icon: Icons.folder_outlined,
          message: 'Projects will appear here once document features '
              'are authorized and implemented.',
        ),
        const PlaceholderPage(
          icon: Icons.document_scanner_outlined,
          message: 'Document and QR scanning will be added in a later '
              'authorized task.',
        ),
        SettingsPage(controller: widget.settingsController),
      ],
    );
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
