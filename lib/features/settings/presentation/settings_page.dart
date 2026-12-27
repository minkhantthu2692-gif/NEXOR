import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/color_palettes.dart';
import '../../../design_system/design_system.dart';
import '../../ai/application/ai_configuration_controller.dart';
import '../../ai/presentation/ai_settings_section.dart';
import '../application/settings_controller.dart';
import '../domain/app_settings.dart';
import '../domain/settings_exceptions.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    required this.aiController,
    this.dynamicColorAvailable = false,
  });

  final SettingsController controller;
  final AiConfigurationController aiController;
  final bool dynamicColorAvailable;

  static const Key themeModeSelectorKey = Key('settings-theme-mode-selector');
  static const Key dynamicColorSwitchKey = Key('settings-dynamic-color-switch');
  static const Key customColorSwitchKey = Key('settings-custom-color-switch');
  static const Key customColorPreviewKey = Key('settings-custom-color-preview');
  static const Key paletteSectionKey = Key('settings-palette-section');
  static const Key paletteListKey = Key('settings-palette-list');
  static const Key hapticsSwitchKey = Key('settings-haptics-switch');
  static const Key animationsSwitchKey = Key('settings-animations-switch');
  static const Key translatorLimitTileKey =
      Key('settings-translator-limit-tile');
  static const Key translatorLimitFieldKey =
      Key('settings-translator-limit-field');
  static const Key translatorLimitSaveKey =
      Key('settings-translator-limit-save');
  static const Key translatorLimitCancelKey =
      Key('settings-translator-limit-cancel');
  static const Key retryButtonKey = Key('settings-retry-button');
  static const Key resetButtonKey = Key('settings-reset-button');

  static Key paletteRowKey(String paletteId) =>
      Key('settings-palette-row-$paletteId');

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSettingsChanged);
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSettingsChanged);
      widget.controller.addListener(_onSettingsChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return SafeArea(
      child: switch (controller.status) {
        SettingsStatus.loading => const _SettingsLoadingView(),
        SettingsStatus.error => _SettingsLoadErrorView(
            error: controller.loadError,
            saveError: controller.saveError,
            isBusy: controller.isSaving,
            onRetry: () => unawaited(controller.load()),
            onReset: () => unawaited(controller.resetToDefaults()),
          ),
        SettingsStatus.ready => _SettingsContent(
            controller: controller,
            aiController: widget.aiController,
            dynamicColorAvailable: widget.dynamicColorAvailable,
          ),
      },
    );
  }
}

class _SettingsLoadingView extends StatelessWidget {
  const _SettingsLoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: NexorSpacing.md),
          Text('Loading settings…', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _SettingsLoadErrorView extends StatelessWidget {
  const _SettingsLoadErrorView({
    required this.error,
    required this.saveError,
    required this.isBusy,
    required this.onRetry,
    required this.onReset,
  });

  final SettingsException? error;
  final SettingsException? saveError;
  final bool isBusy;
  final VoidCallback onRetry;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(NexorSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 40,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: NexorSpacing.md),
                  Text(
                    "Couldn't load settings",
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    _describeLoadError(error),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (saveError != null) ...[
                    const SizedBox(height: NexorSpacing.md),
                    Text(
                      "Couldn't reset settings. Check local storage and try "
                      'again.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: NexorSpacing.xl),
                  Wrap(
                    spacing: NexorSpacing.sm,
                    runSpacing: NexorSpacing.sm,
                    children: [
                      FilledButton.icon(
                        key: SettingsPage.retryButtonKey,
                        onPressed: isBusy ? null : onRetry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                      OutlinedButton.icon(
                        key: SettingsPage.resetButtonKey,
                        onPressed: isBusy ? null : onReset,
                        icon: const Icon(Icons.restore),
                        label: const Text('Reset to defaults'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.controller,
    required this.aiController,
    required this.dynamicColorAvailable,
  });

  final SettingsController controller;
  final AiConfigurationController aiController;
  final bool dynamicColorAvailable;

  Future<void> _editTranslatorLimit(BuildContext context) async {
    final value = await showDialog<int>(
      context: context,
      builder: (context) => _TranslatorLimitDialog(
        initialValue: controller.settings.translatorInputLimit,
      ),
    );
    if (value != null) {
      await controller.setTranslatorInputLimit(value);
    }
  }

  double _themeSelectorHeight(BuildContext context, TextStyle? labelStyle) {
    final size = MediaQuery.sizeOf(context);
    final shortestSide = math.min(size.width, size.height);
    final scaledForDevice = 50 + (shortestSide - 360) * 0.04;
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(labelStyle?.fontSize ?? 14) *
            (labelStyle?.height ?? 1.43);
    final accessibleHeight = lineHeight + NexorSpacing.xxl;
    return math.max(scaledForDevice.clamp(48.0, 60.0), accessibleHeight);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = controller.settings;
    final isBusy = controller.isSaving;
    final selectedPalette = ColorPalettes.byId(settings.customColorPaletteId);
    final sectionStyle = theme.textTheme.titleSmall?.copyWith(
      color: colorScheme.primary,
      fontWeight: FontWeight.w600,
    );
    final selectorLabelStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final selectorHeight = _themeSelectorHeight(context, selectorLabelStyle);
    final selectorLineHeight = MediaQuery.textScalerOf(context)
            .scale(selectorLabelStyle?.fontSize ?? 14) *
        (selectorLabelStyle?.height ?? 1.43);
    final selectorVerticalPadding = math.max(
      NexorSpacing.xs,
      (selectorHeight - selectorLineHeight) / 2,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.xxxl,
      ),
      children: [
        if (controller.saveError != null) ...[
          const _SaveErrorBanner(),
          const SizedBox(height: NexorSpacing.lg),
        ],
        Text('Appearance', style: sectionStyle),
        const SizedBox(height: NexorSpacing.sm),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(NexorSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Theme', style: theme.textTheme.titleMedium),
                    const SizedBox(height: NexorSpacing.xs),
                    Text(
                      'Choose how NEXOR looks. System follows your device '
                      'appearance.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: NexorSpacing.md),
                    SegmentedButton<AppThemeMode>(
                      key: SettingsPage.themeModeSelectorKey,
                      expandedInsets: EdgeInsets.zero,
                      style: SegmentedButton.styleFrom(
                        minimumSize: Size.fromHeight(selectorHeight),
                        padding: EdgeInsets.symmetric(
                          horizontal: NexorSpacing.xs,
                          vertical: selectorVerticalPadding,
                        ),
                        textStyle: selectorLabelStyle,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(NexorRadii.large),
                        ),
                      ),
                      segments: const <ButtonSegment<AppThemeMode>>[
                        ButtonSegment(
                          value: AppThemeMode.system,
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: AppThemeMode.light,
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: AppThemeMode.dark,
                          label: Text('Dark'),
                        ),
                      ],
                      selected: <AppThemeMode>{settings.themeMode},
                      showSelectedIcon: false,
                      onSelectionChanged: isBusy
                          ? null
                          : (selection) {
                              if (selection.isEmpty) {
                                return;
                              }
                              unawaited(
                                controller.setThemeMode(selection.first),
                              );
                            },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: SettingsPage.dynamicColorSwitchKey,
                title: const Text('Dynamic color'),
                subtitle: Text(
                  dynamicColorAvailable
                      ? 'Use colors from your wallpaper.'
                      : 'Uses wallpaper colors on Android 12 and newer. '
                          'Not available on this device.',
                ),
                value: dynamicColorAvailable && settings.dynamicColorEnabled,
                onChanged: isBusy || !dynamicColorAvailable
                    ? null
                    : (value) => unawaited(
                          controller.setDynamicColorEnabled(value),
                        ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: NexorSpacing.lg,
                ),
              ),
              const Divider(height: 1),
              _CustomColorSwitchTile(
                palette: selectedPalette,
                enabled: settings.customColorEnabled,
                dynamicColorActive:
                    dynamicColorAvailable && settings.dynamicColorEnabled,
                isBusy: isBusy,
                onChanged: (value) => unawaited(
                  controller.setCustomColorEnabled(value),
                ),
              ),
              AnimatedSize(
                key: SettingsPage.paletteSectionKey,
                duration: NexorMotion.slow,
                curve: NexorMotion.standard,
                alignment: Alignment.topCenter,
                child: settings.customColorEnabled
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Divider(height: 1),
                          _PaletteSelector(
                            selectedPaletteId: settings.customColorPaletteId,
                            enabled: !isBusy,
                            onSelected: (palette) => unawaited(
                              controller.setCustomColorPaletteId(palette.id),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        const SizedBox(height: NexorSpacing.xxl),
        Text('Feedback & motion', style: sectionStyle),
        const SizedBox(height: NexorSpacing.sm),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile(
                key: SettingsPage.hapticsSwitchKey,
                title: const Text('Haptic feedback'),
                subtitle: const Text(
                  'Saved preference for vibration feedback on supported '
                  'actions.',
                ),
                value: settings.hapticsEnabled,
                onChanged: isBusy
                    ? null
                    : (value) => unawaited(
                          controller.setHapticsEnabled(value),
                        ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: NexorSpacing.lg,
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: SettingsPage.animationsSwitchKey,
                title: const Text('Animations'),
                subtitle: const Text(
                  'Saved preference for motion and transition effects.',
                ),
                value: settings.animationsEnabled,
                onChanged: isBusy
                    ? null
                    : (value) => unawaited(
                          controller.setAnimationsEnabled(value),
                        ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: NexorSpacing.lg,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: NexorSpacing.xxl),
        Text('Translator', style: sectionStyle),
        const SizedBox(height: NexorSpacing.sm),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            key: SettingsPage.translatorLimitTileKey,
            leading: const Icon(Icons.translate),
            title: const Text('Translation input limit'),
            subtitle: const Text(
              'Maximum characters sent in one translation. Default is 6,000.',
            ),
            trailing: Text(
              _formatCharacterLimit(settings.translatorInputLimit),
              style: theme.textTheme.labelLarge,
            ),
            onTap: isBusy ? null : () => _editTranslatorLimit(context),
          ),
        ),
        const SizedBox(height: NexorSpacing.xxl),
        AiSettingsSection(controller: aiController),
        const SizedBox(height: NexorSpacing.xxl),
        Text(
          'Settings are saved on this device.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _CustomColorSwitchTile extends StatelessWidget {
  const _CustomColorSwitchTile({
    required this.palette,
    required this.enabled,
    required this.dynamicColorActive,
    required this.isBusy,
    required this.onChanged,
  });

  final ColorPalette palette;
  final bool enabled;
  final bool dynamicColorActive;
  final bool isBusy;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final subtitle = dynamicColorActive
        ? 'Dynamic color is active. ${palette.name} applies when it is off.'
        : enabled
            ? 'Using the ${palette.name} palette.'
            : 'Selected: ${palette.name}. Turn on to choose a palette.';
    return SwitchListTile(
      key: SettingsPage.customColorSwitchKey,
      secondary: _PaletteSplitCircle(
        key: SettingsPage.customColorPreviewKey,
        palette: palette,
        size: 32,
      ),
      title: const Text('Custom color'),
      subtitle: Text(subtitle),
      value: enabled,
      onChanged: isBusy ? null : onChanged,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: NexorSpacing.lg,
      ),
    );
  }
}

class _PaletteSelector extends StatelessWidget {
  const _PaletteSelector({
    required this.selectedPaletteId,
    required this.enabled,
    required this.onSelected,
  });

  final String selectedPaletteId;
  final bool enabled;
  final ValueChanged<ColorPalette> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.md,
        NexorSpacing.lg,
        NexorSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Built-in palettes',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: NexorSpacing.sm),
          ListView.separated(
            key: SettingsPage.paletteListKey,
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: ColorPalettes.builtIn.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: NexorSpacing.xxs),
            itemBuilder: (context, index) {
              final palette = ColorPalettes.builtIn[index];
              return _PaletteRow(
                palette: palette,
                selected: palette.id == selectedPaletteId,
                enabled: enabled,
                onTap: () => onSelected(palette),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
    required this.palette,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final ColorPalette palette;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ListTile(
      key: SettingsPage.paletteRowKey(palette.id),
      selected: selected,
      selectedTileColor: colorScheme.primaryContainer,
      tileColor: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NexorRadii.large),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: NexorSpacing.md,
      ),
      horizontalTitleGap: NexorSpacing.md,
      leading: _PaletteSplitCircle(palette: palette, size: 32),
      title: Text(
        palette.name,
        style: theme.textTheme.bodyLarge?.copyWith(
          color:
              selected ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      trailing: _PaletteTonalSwatches(palette: palette),
      onTap: enabled ? onTap : null,
    );
  }
}

class _PaletteSplitCircle extends StatelessWidget {
  const _PaletteSplitCircle({
    super.key,
    required this.palette,
    required this.size,
  });

  final ColorPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = NexorCustomColors.light(palette);
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: CustomPaint(
          painter: _SplitCirclePainter(
            topLeft: scheme.primary,
            bottomRight: scheme.primaryContainer,
          ),
        ),
      ),
    );
  }
}

class _PaletteTonalSwatches extends StatelessWidget {
  const _PaletteTonalSwatches({required this.palette});

  final ColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final scheme = NexorCustomColors.light(palette);
    final colors = <Color>[
      scheme.primary,
      scheme.primaryContainer,
      scheme.secondaryContainer,
      scheme.tertiaryContainer,
      scheme.surfaceContainerHighest,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < colors.length; index++)
          Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : NexorSpacing.xxs),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: colors[index],
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outlineVariant, width: 0.5),
              ),
            ),
          ),
      ],
    );
  }
}

final class _SplitCirclePainter extends CustomPainter {
  const _SplitCirclePainter({
    required this.topLeft,
    required this.bottomRight,
  });

  final Color topLeft;
  final Color bottomRight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawRect(rect, Paint()..color = bottomRight);
    final upperLeft = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(upperLeft, Paint()..color = topLeft);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplitCirclePainter oldDelegate) {
    return oldDelegate.topLeft != topLeft ||
        oldDelegate.bottomRight != bottomRight;
  }
}

class _SaveErrorBanner extends StatelessWidget {
  const _SaveErrorBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
            const SizedBox(width: NexorSpacing.md),
            Expanded(
              child: Text(
                "Couldn't save settings. Your last change was reverted.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatCharacterLimit(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

class _TranslatorLimitDialog extends StatefulWidget {
  const _TranslatorLimitDialog({required this.initialValue});

  final int initialValue;

  @override
  State<_TranslatorLimitDialog> createState() => _TranslatorLimitDialogState();
}

class _TranslatorLimitDialogState extends State<_TranslatorLimitDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(int.parse(_controller.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Translation input limit'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Maximum characters sent in one translation request.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: NexorSpacing.md),
            TextFormField(
              key: SettingsPage.translatorLimitFieldKey,
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                labelText: 'Characters',
                helperText: 'Between '
                    '${AppSettings.minTranslatorInputLimit} and '
                    '${AppSettings.maxTranslatorInputLimit}.',
              ),
              validator: (value) {
                final parsed = int.tryParse((value ?? '').trim());
                if (parsed == null ||
                    parsed < AppSettings.minTranslatorInputLimit ||
                    parsed > AppSettings.maxTranslatorInputLimit) {
                  return 'Enter a number between '
                      '${AppSettings.minTranslatorInputLimit} and '
                      '${AppSettings.maxTranslatorInputLimit}.';
                }
                return null;
              },
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: SettingsPage.translatorLimitCancelKey,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: SettingsPage.translatorLimitSaveKey,
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

String _describeLoadError(SettingsException? error) {
  return switch (error) {
    InvalidSettingsException() =>
      'The saved settings appear to be damaged. Retry, or reset them to '
          'defaults to continue with fresh settings.',
    UnsupportedSettingsSchemaException() =>
      'The saved settings were created by a newer version of NEXOR. Retry '
          'after updating the app, or reset to defaults (this replaces the '
          'newer settings).',
    SettingsOperationException() =>
      'Settings could not be loaded from local storage. Please try again.',
    null => 'Settings could not be loaded.',
  };
}
