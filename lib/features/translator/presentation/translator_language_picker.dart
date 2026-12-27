import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../domain/translator_language.dart';

/// Keys exposed for language picker widget tests.
abstract final class TranslatorLanguagePickerKeys {
  static const Key searchFieldKey = Key('translator-language-search');
  static const Key listKey = Key('translator-language-list');

  static Key optionKey(String code) => Key('translator-language-option-$code');
}

Future<TranslatorLanguage?> showTranslatorLanguagePicker(
  BuildContext context, {
  required String title,
  required bool includeAutoDetect,
  required List<TranslatorLanguage> recent,
  required List<TranslatorLanguage> frequent,
  required String selectedCode,
}) {
  return showModalBottomSheet<TranslatorLanguage>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      return FractionallySizedBox(
        heightFactor: 0.85,
        child: _TranslatorLanguagePickerSheet(
          title: title,
          includeAutoDetect: includeAutoDetect,
          recent: recent,
          frequent: frequent,
          selectedCode: selectedCode,
        ),
      );
    },
  );
}

class _TranslatorLanguagePickerSheet extends StatefulWidget {
  const _TranslatorLanguagePickerSheet({
    required this.title,
    required this.includeAutoDetect,
    required this.recent,
    required this.frequent,
    required this.selectedCode,
  });

  final String title;
  final bool includeAutoDetect;
  final List<TranslatorLanguage> recent;
  final List<TranslatorLanguage> frequent;
  final String selectedCode;

  @override
  State<_TranslatorLanguagePickerSheet> createState() =>
      _TranslatorLanguagePickerSheetState();
}

class _TranslatorLanguagePickerSheetState
    extends State<_TranslatorLanguagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _select(TranslatorLanguage language) {
    Navigator.of(context).pop(language);
  }

  Widget _sectionHeader(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.xs,
      ),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _languageTile(TranslatorLanguage language) {
    final theme = Theme.of(context);
    final selected = language.code == widget.selectedCode;
    final showNative =
        language.nativeName.isNotEmpty && language.nativeName != language.name;
    return ListTile(
      key: TranslatorLanguagePickerKeys.optionKey(language.code),
      selected: selected,
      selectedTileColor: theme.colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NexorRadii.medium),
      ),
      leading: language.isAutoDetect ? const Icon(Icons.auto_awesome) : null,
      title: Text(
        language.name,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      subtitle: showNative ? Text(language.nativeName) : null,
      trailing:
          selected ? Icon(Icons.check, color: theme.colorScheme.primary) : null,
      onTap: () => _select(language),
    );
  }

  List<Widget> _buildTiles() {
    final normalized = _query.trim().toLowerCase();
    if (normalized.isNotEmpty) {
      final results = TranslatorLanguages.search(
        _query,
        includeAutoDetect: widget.includeAutoDetect,
      );
      if (results.isEmpty) {
        return <Widget>[
          Padding(
            padding: const EdgeInsets.all(NexorSpacing.xl),
            child: Text(
              'No languages found.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ];
      }
      return <Widget>[
        for (final language in results) _languageTile(language),
      ];
    }

    final recent = widget.recent;
    final frequent = widget.frequent;
    final all = TranslatorLanguages.search(
      '',
      includeAutoDetect: widget.includeAutoDetect,
    );

    return <Widget>[
      if (recent.isNotEmpty) ...<Widget>[
        _sectionHeader(context, 'Recent'),
        for (final language in recent) _languageTile(language),
      ],
      if (frequent.isNotEmpty) ...<Widget>[
        _sectionHeader(context, 'Frequently used'),
        for (final language in frequent) _languageTile(language),
      ],
      _sectionHeader(context, 'All languages'),
      for (final language in all) _languageTile(language),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tiles = _buildTiles();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            NexorSpacing.lg,
            NexorSpacing.md,
            NexorSpacing.sm,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(widget.title, style: theme.textTheme.titleLarge),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            NexorSpacing.lg,
            NexorSpacing.sm,
            NexorSpacing.lg,
            NexorSpacing.xs,
          ),
          child: TextField(
            key: TranslatorLanguagePickerKeys.searchFieldKey,
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search languages',
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: TranslatorLanguagePickerKeys.listKey,
            padding: const EdgeInsets.only(bottom: NexorSpacing.xxxl),
            itemCount: tiles.length,
            itemBuilder: (context, index) => tiles[index],
          ),
        ),
      ],
    );
  }
}
