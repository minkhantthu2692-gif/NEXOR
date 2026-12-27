import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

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
  static const Key hapticsSwitchKey = Key('settings-haptics-switch');
  static const Key animationsSwitchKey = Key('settings-animations-switch');
  static const Key retryButtonKey = Key('settings-retry-button');
  static const Key resetButtonKey = Key('settings-reset-button');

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
