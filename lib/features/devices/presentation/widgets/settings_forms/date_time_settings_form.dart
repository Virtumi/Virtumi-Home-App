import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/widgets.dart';
import '../../../../../shared/models/models.dart';
import '../device_settings_header.dart';
import '../manual_date_time_card.dart';

class DateTimeSettingsForm extends StatelessWidget {
  const DateTimeSettingsForm({
    super.key,
    required this.config,
    required this.enabled,
    required this.onChanged,
    required this.onPickTimezone,
    this.footer,
    this.deviceId,
  });

  final DateTimeConfig config;
  final bool enabled;
  final ValueChanged<DateTimeConfig> onChanged;
  final VoidCallback onPickTimezone;
  final Widget? footer;

  /// Set on the device settings page. The setup wizard leaves this empty.
  final String? deviceId;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (deviceId != null)
          DeviceSettingsHeader(
            deviceId: deviceId!,
            title: 'Datum & Uhrzeit',
            icon: Symbols.schedule,
            accent: AppColors.accentIndigo,
          )
        else
          const SectionHeaderCard(
            title: 'Datum & Uhrzeit',
            subtitle: 'Zeitzone & Synchronisierung',
            icon: Symbols.schedule,
            accent: AppColors.accentIndigo,
            filled: true,
          ),
        const AppSectionLabel('Aktuelle Gerätezeit'),
        GroupedListCard(
          children: [
            SettingsRow(
              icon: Symbols.calendar_month,
              title: 'Datum',
              iconColor: p.accentIndigo,
              trailing: Text(
                _formatDeviceDate(config.deviceDate),
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
            SettingsRow(
              icon: Symbols.schedule,
              title: 'Uhrzeit',
              iconColor: p.accentIndigo,
              trailing: Text(
                _formatDeviceTime(config.deviceTime),
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const AppSectionLabel('Synchronisierung'),
        GroupedListCard(
          children: [
            SettingsRow.toggle(
              icon: Symbols.sync,
              title: 'Automatisch',
              iconColor: p.accentGreen,
              value: config.automatic,
              onChanged: enabled
                  ? (v) => onChanged(config.copyWith(automatic: v))
                  : (_) {},
            ),
            SettingsRow.navigation(
              icon: Symbols.public,
              title: 'Zeitzone',
              iconColor: p.accentBlue,
              value: config.timezone,
              onTap: enabled ? onPickTimezone : null,
            ),
            SettingsRow.navigation(
              icon: Symbols.dns,
              title: 'NTP-Server',
              iconColor: p.accentTeal,
              value: config.ntpServer,
            ),
            SettingsRow.navigation(
              icon: Symbols.dns,
              title: 'Sekundärer NTP Server',
              iconColor: p.accentCyan,
              value: config.secondaryNtpServer,
            ),
          ],
        ),
        if (!config.automatic) ...[
          const AppSectionLabel('Manuelle Einstellung'),
          ManualDateTimeCard(
            config: config,
            enabled: enabled,
            onChanged: onChanged,
          ),
        ],
        if (footer != null) footer!,
      ],
    );
  }
}

String _formatDeviceDate(String raw) {
  final value = raw.length >= 10 ? raw.substring(0, 10) : raw;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return raw.isEmpty ? '—' : raw;
  return '${match.group(3)}.${match.group(2)}.${match.group(1)}';
}

String _formatDeviceTime(String raw) {
  if (raw.isEmpty) return '—';
  final match = RegExp(r'^(\d{2}:\d{2}:\d{2})').firstMatch(raw);
  return match?.group(1) ?? raw;
}
