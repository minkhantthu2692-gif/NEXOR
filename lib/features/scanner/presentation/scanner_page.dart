import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/scanner_controller.dart';
import '../domain/scanner_contracts.dart';

/// Material 3 Scanner page rendered on the Scanner destination.
///
/// Offers Document scan and QR code scan entries and reports the honest camera
/// access state from [ScannerController]. It does not capture images, request
/// a permission that no gateway supports, or read QR codes.
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key, required this.controller});

  final ScannerController controller;

  static const Key documentEntryKey = Key('scanner-document-entry');
  static const Key qrEntryKey = Key('scanner-qr-entry');
  static const Key statusCardKey = Key('scanner-status-card');
  static const Key checkingKey = Key('scanner-checking');
  static const Key unavailableKey = Key('scanner-unavailable');
  static const Key deniedKey = Key('scanner-denied');
  static const Key permanentlyDeniedKey = Key('scanner-permanently-denied');
  static const Key grantedKey = Key('scanner-granted');
  static const Key errorKey = Key('scanner-access-error');
  static const Key errorTextKey = Key('scanner-error-text');
  static const Key requestAccessButtonKey = Key('scanner-request-access');
  static const Key checkAgainButtonKey = Key('scanner-check-again');

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant ScannerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          NexorSpacing.lg,
          NexorSpacing.lg,
          NexorSpacing.lg,
          NexorSpacing.xxxl,
        ),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: colorScheme.primary),
                  const SizedBox(width: NexorSpacing.md),
                  Expanded(
                    child: Text(
                      'Scan documents and QR codes with the camera. Scans stay '
                      'on this device and are never uploaded.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: NexorSpacing.lg),
          _buildModeEntry(
            context,
            key: ScannerPage.documentEntryKey,
            icon: Icons.document_scanner_outlined,
            title: 'Document scan',
            description:
                'Capture pages with the camera and keep them as a local '
                'document.',
            mode: ScanMode.document,
          ),
          const SizedBox(height: NexorSpacing.sm),
          _buildModeEntry(
            context,
            key: ScannerPage.qrEntryKey,
            icon: Icons.qr_code_scanner,
            title: 'QR code scan',
            description:
                'Read a QR code with the camera and show its content locally.',
            mode: ScanMode.qr,
          ),
          const SizedBox(height: NexorSpacing.lg),
          _buildStatusSection(context),
        ],
      ),
    );
  }

  Widget _buildModeEntry(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String title,
    required String description,
    required ScanMode mode,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selected = widget.controller.selectedMode == mode;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: key,
        selected: selected,
        selectedColor: colorScheme.onSecondaryContainer,
        selectedTileColor: colorScheme.secondaryContainer,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(description),
        trailing: Icon(selected ? Icons.check_circle : Icons.chevron_right),
        onTap: () => widget.controller.selectMode(mode),
      ),
    );
  }

  Widget _buildStatusSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = widget.controller;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatusCard(context),
        if (controller.status == ScannerStatus.ready &&
            controller.errorMessage != null) ...[
          const SizedBox(height: NexorSpacing.sm),
          Text(
            controller.errorMessage!,
            key: ScannerPage.errorTextKey,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusCard(BuildContext context) {
    final controller = widget.controller;

    if (controller.status == ScannerStatus.checking) {
      return _statusCard(
        context,
        key: ScannerPage.checkingKey,
        child: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: NexorSpacing.md),
            Expanded(
              child: Text(
                'Checking camera access…',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    if (controller.status == ScannerStatus.error) {
      return _statusCard(
        context,
        key: ScannerPage.errorKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusHeader(
              context,
              icon: Icons.error_outline,
              title: 'Camera access could not be checked',
            ),
            if (controller.errorMessage != null) ...[
              const SizedBox(height: NexorSpacing.sm),
              Text(
                controller.errorMessage!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
            const SizedBox(height: NexorSpacing.md),
            _checkAgainButton(context),
          ],
        ),
      );
    }

    final access = controller.access;
    if (access == null) {
      return _statusCard(
        context,
        key: ScannerPage.errorKey,
        child: _statusHeader(
          context,
          icon: Icons.error_outline,
          title: 'Camera access is unknown',
        ),
      );
    }

    return switch (access.status) {
      ScannerAccessStatus.unavailable => _statusCard(
          context,
          key: ScannerPage.unavailableKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusHeader(
                context,
                icon: Icons.no_photography_outlined,
                title: 'Camera capture is not available',
              ),
              const SizedBox(height: NexorSpacing.sm),
              Text(
                access.message ??
                    'Camera capture is not available in this build.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: NexorSpacing.md),
              _checkAgainButton(context),
            ],
          ),
        ),
      ScannerAccessStatus.denied => _statusCard(
          context,
          key: ScannerPage.deniedKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusHeader(
                context,
                icon: Icons.videocam_off_outlined,
                title: 'Camera permission is needed',
              ),
              const SizedBox(height: NexorSpacing.sm),
              Text(
                access.message ??
                    'Allow camera access to scan documents and QR codes.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: NexorSpacing.md),
              FilledButton.tonalIcon(
                key: ScannerPage.requestAccessButtonKey,
                onPressed: controller.isRequestingAccess
                    ? null
                    : () => unawaited(controller.requestAccess()),
                icon: controller.isRequestingAccess
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(
                  controller.isRequestingAccess
                      ? 'Requesting…'
                      : 'Allow camera access',
                ),
              ),
            ],
          ),
        ),
      ScannerAccessStatus.permanentlyDenied => _statusCard(
          context,
          key: ScannerPage.permanentlyDeniedKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusHeader(
                context,
                icon: Icons.videocam_off_outlined,
                title: 'Camera access is turned off',
              ),
              const SizedBox(height: NexorSpacing.sm),
              Text(
                access.message ??
                    'Turn on camera permission for NEXOR in Android '
                        'Settings, then check again.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: NexorSpacing.md),
              _checkAgainButton(context),
            ],
          ),
        ),
      ScannerAccessStatus.granted => _statusCard(
          context,
          key: ScannerPage.grantedKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusHeader(
                context,
                icon: Icons.check_circle_outline,
                title: 'Camera permission granted',
              ),
              const SizedBox(height: NexorSpacing.sm),
              Text(
                access.message ??
                    'NEXOR has no camera capture implementation in this '
                        'build yet.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: NexorSpacing.md),
              _checkAgainButton(context),
            ],
          ),
        ),
    };
  }

  Widget _statusCard(
    BuildContext context, {
    required Key key,
    required Widget child,
  }) {
    return Card(
      key: key,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.md),
        child: child,
      ),
    );
  }

  Widget _statusHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: NexorSpacing.sm),
        Expanded(
          child: Text(title, style: theme.textTheme.titleMedium),
        ),
      ],
    );
  }

  Widget _checkAgainButton(BuildContext context) {
    return OutlinedButton.icon(
      key: ScannerPage.checkAgainButtonKey,
      onPressed: () => unawaited(widget.controller.checkAccess()),
      icon: const Icon(Icons.refresh),
      label: const Text('Check again'),
    );
  }
}
