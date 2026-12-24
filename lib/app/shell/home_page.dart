import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your document workspace',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    'Import, read, extract, edit, and rebuild documents. '
                    'This foundation is intentionally minimal; features '
                    'will be added one authorized task at a time.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: NexorSpacing.lg),
                  FilledButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.add),
                    label: const Text('Import documents'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: NexorSpacing.xl),
          Text('Quick actions', style: theme.textTheme.titleLarge),
          const SizedBox(height: NexorSpacing.sm),
          const Wrap(
            spacing: NexorSpacing.sm,
            runSpacing: NexorSpacing.sm,
            children: [
              _ActionChip(icon: Icons.edit_note, label: 'Create'),
              _ActionChip(icon: Icons.auto_awesome, label: 'AI assistant'),
              _ActionChip(icon: Icons.document_scanner, label: 'Scanner'),
              _ActionChip(icon: Icons.translate, label: 'Translator'),
            ],
          ),
          const SizedBox(height: NexorSpacing.xxl),
          Text('Workspace', style: theme.textTheme.titleLarge),
          const SizedBox(height: NexorSpacing.sm),
          const Card(
            child: ListTile(
              leading: Icon(Icons.folder_outlined),
              title: Text('No documents yet'),
              subtitle: Text(
                'Document import and project management are planned features.',
              ),
            ),
          ),
          const SizedBox(height: NexorSpacing.lg),
          Text('Foundation status', style: theme.textTheme.titleMedium),
          const SizedBox(height: NexorSpacing.sm),
          const LinearProgressIndicator(value: null),
          const SizedBox(height: NexorSpacing.sm),
          Text(
            'Planning and architecture scaffold',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: () {},
    );
  }
}
