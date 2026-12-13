import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/connection_mode_provider.dart';
import '../../shared/providers/data_providers.dart';
import '../../shared/providers/repository_providers.dart';
import 'option_picker.dart';

/// Lets the user choose Cloud or Lokales Netzwerk and saves the choice
/// right away. Shared by the Home connection chip and the settings page.
Future<void> pickAndSaveConnectionMode(
  BuildContext context,
  WidgetRef ref,
) async {
  final settings = await ref.read(appSettingsProvider.future);
  if (settings == null || !context.mounted) return;

  const modes = ['cloud', 'direct'];
  final picked = await showOptionPicker<String>(
    context: context,
    title: 'Verbindungsart',
    options: modes,
    labelOf: (mode) => mode == 'cloud' ? 'Cloud' : 'Lokales Netzwerk',
    selected: settings.connectionMode,
  );
  if (picked == null || picked == settings.connectionMode) return;

  // Keeps this choice while the app stays in the foreground on the same network.
  ref.read(manualConnectionHoldProvider.notifier).hold();
  await ref
      .read(appSettingsRepositoryProvider)
      .saveSettings(settings.copyWith(connectionMode: picked));
  ref.invalidate(appSettingsProvider);
  ref.invalidate(connectionAppSettingsProvider);
}
