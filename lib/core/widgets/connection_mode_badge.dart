import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../shared/providers/connection_mode_provider.dart';
import '../theme/theme.dart';
import 'connection_mode_picker.dart';
import 'neumorphic_icon_button.dart';

/// Single source of truth for how the connection mode is presented.
class ConnectionModeStyle {
  const ConnectionModeStyle._({
    required this.icon,
    required this.title,
    required this.description,
    required this.isDirect,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isDirect;

  static const cloud = ConnectionModeStyle._(
    icon: Symbols.cloud,
    title: 'Verbunden über Cloud',
    description:
        'Die App steuert deine Geräte über das Internet und die Virtumi Cloud.',
    isDirect: false,
  );

  static const local = ConnectionModeStyle._(
    icon: Symbols.wifi,
    title: 'Verbunden über lokales Netzwerk',
    description:
        'Die App steuert deine Geräte direkt im Heimnetzwerk, ohne Cloud.',
    isDirect: true,
  );

  static ConnectionModeStyle of({required bool direct}) =>
      direct ? local : cloud;

  Color color(BuildContext context) =>
      isDirect ? context.palette.accentGreen : context.colors.primary;
}

/// Small round chip showing whether the app talks to devices via the cloud
/// or the local network. Identical on every screen; tapping opens details.
class ConnectionModeBadge extends ConsumerWidget {
  const ConnectionModeBadge({super.key});

  /// Same size as the notification bell on Home.
  static const double size = 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ConnectionModeStyle.of(
      direct: ref.watch(isDirectConnectionProvider),
    );

    return NeumorphicIconButton(
      icon: style.icon,
      iconColor: style.color(context),
      size: size,
      tooltip: style.title,
      onPressed: () => _showDetails(context, ref, style),
    );
  }

  void _showDetails(
    BuildContext context,
    WidgetRef ref,
    ConnectionModeStyle style,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (sheetContext) => _ConnectionModeSheet(
        style: style,
        onChange: () {
          Navigator.of(sheetContext).pop();
          if (context.mounted) pickAndSaveConnectionMode(context, ref);
        },
      ),
    );
  }
}

class _ConnectionModeSheet extends StatelessWidget {
  const _ConnectionModeSheet({required this.style, required this.onChange});

  final ConnectionModeStyle style;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final color = style.color(context);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(AppSpacing.gutter),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppRadius.cardLgAll,
          boxShadow: context.palette.raised,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.gutter),
                decoration: BoxDecoration(
                  color: context.colors.outlineVariant,
                  borderRadius: AppRadius.full,
                ),
              ),
            ),
            Row(
              children: [
                NeumorphicIconButton(
                  icon: style.icon,
                  iconColor: color,
                  filled: true,
                  onPressed: null,
                ),
                const SizedBox(width: AppSpacing.gutter),
                Expanded(
                  child: Text(style.title, style: context.text.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gutter),
            Text(
              style.description,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onChange,
                icon: const Icon(Symbols.swap_horiz, size: 20),
                label: const Text('Modus ändern'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
