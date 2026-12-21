import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/data_providers.dart';
import 'widgets/device_settings_header.dart';

/// Read-only Matter / Thread information ("Matter-Informationen").
class MatterInfoPage extends ConsumerWidget {
  const MatterInfoPage({super.key, required this.deviceId});

  final String deviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configAsync = ref.watch(matterConfigProvider(deviceId));

    return AppScaffold(
      header: AppHeader(
        onRefresh: () => ref.invalidate(matterConfigProvider(deviceId)),
      ),
      body: AsyncValueView<MatterConfig>(
        value: configAsync,
        onRetry: () => ref.invalidate(matterConfigProvider(deviceId)),
        data: (config) {
          final p = context.palette;
          return AppScrollView(
            children: [
              DeviceSettingsHeader(
                deviceId: deviceId,
                title: 'Matter-Informationen',
                imageAsset: AppConstants.matterLogoAsset,
                accent: AppColors.accentCyan,
              ),
              _MatterStatusOverview(config: config),
              const AppSectionLabel('Status'),
              GroupedListCard(
                children: [
                  _MatterInfoRow(
                    icon: Symbols.wifi,
                    iconColor: p.accentGreen,
                    title: 'Gerät online',
                    value: config.deviceOnline ? 'Online' : 'Offline',
                    valueColor: config.deviceOnline
                        ? p.statusOnline
                        : context.colors.outline,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.link,
                    iconColor: p.accentCyan,
                    title: 'Matter gekoppelt',
                    value: _yesNo(config.paired),
                    valueColor: config.paired ? p.statusOnline : null,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.bolt,
                    iconColor: p.accentAmber,
                    title: 'Kopplungsmodus',
                    value: config.pairingActive ? 'Aktiv' : 'Inaktiv',
                    valueColor: config.pairingActive ? p.accentAmber : null,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.hub,
                    iconColor: p.accentTeal,
                    title: 'Thread verbunden',
                    value: _yesNo(config.threadNetworkConnected),
                    valueColor: config.threadNetworkConnected
                        ? p.statusOnline
                        : null,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.sync,
                    iconColor: p.accentIndigo,
                    title: 'Thread-Commissioning bereit',
                    value: _yesNo(config.threadCommReady),
                    valueColor: config.threadCommReady ? p.statusOnline : null,
                  ),
                ],
              ),
              const AppSectionLabel('Gerät'),
              GroupedListCard(
                children: [
                  _MatterInfoRow(
                    icon: Symbols.cable,
                    iconColor: p.accentOrange,
                    title: 'Device MAC-Adresse',
                    value: _orDash(config.deviceMac),
                    copyValue: config.deviceMac,
                  ),
                ],
              ),
              const AppSectionLabel('Matter'),
              GroupedListCard(
                children: [
                  _MatterPasscodeRow(code: config.setupCode),
                  _MatterInfoRow(
                    icon: Symbols.qr_code_2,
                    iconColor: p.accentCyan,
                    title: 'QR-Code',
                    value: _orDash(config.qrPayload),
                    copyValue: config.qrPayload,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.factory,
                    iconColor: p.accentPurple,
                    title: 'Vendor-ID',
                    value: _idValue(config.vendorId),
                    copyValue: config.vendorId == 0 ? '' : '${config.vendorId}',
                  ),
                  _MatterInfoRow(
                    icon: Symbols.inventory_2,
                    iconColor: p.accentIndigo,
                    title: 'Product-ID',
                    value: _idValue(config.productId),
                    copyValue: config.productId == 0
                        ? ''
                        : '${config.productId}',
                  ),
                  _MatterInfoRow(
                    icon: Symbols.tag,
                    iconColor: p.accentBlue,
                    title: 'Discriminator',
                    value: _idValue(config.discriminator),
                    copyValue: config.discriminator == 0
                        ? ''
                        : '${config.discriminator}',
                  ),
                  _MatterInfoRow(
                    icon: Symbols.account_tree,
                    iconColor: p.accentSky,
                    title: 'Commissioning Flow',
                    value: _orDash(config.commissioningFlow),
                  ),
                  _MatterInfoRow(
                    icon: Symbols.bluetooth,
                    iconColor: p.accentBlue,
                    title: 'Rendezvous',
                    value: _orDash(config.rendezvousInfo),
                  ),
                ],
              ),
              const AppSectionLabel('Thread-Netzwerk'),
              GroupedListCard(
                children: [
                  _MatterInfoRow(
                    icon: Symbols.lan,
                    iconColor: p.accentTeal,
                    title: 'Name',
                    value: _orDash(config.threadNetworkName),
                    copyValue: config.threadNetworkName,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.router,
                    iconColor: p.accentGreen,
                    title: 'Rolle',
                    value: _roleLabel(config.threadRole),
                  ),
                  _MatterInfoRow(
                    icon: Symbols.cell_tower,
                    iconColor: p.accentOrange,
                    title: 'Kanal',
                    value: _optionalInt(config.threadChannel),
                  ),
                  _MatterInfoRow(
                    icon: Symbols.tag,
                    iconColor: p.accentAmber,
                    title: 'PAN-ID',
                    value: _optionalInt(config.threadPanId),
                    copyValue: config.threadPanId?.toString() ?? '',
                  ),
                  _MatterInfoRow(
                    icon: Symbols.fingerprint,
                    iconColor: p.accentPurple,
                    title: 'Extended PAN-ID',
                    value: _orDash(config.threadExtPanId),
                    copyValue: config.threadExtPanId,
                  ),
                ],
              ),
              const AppSectionLabel('Thread-Adressen'),
              GroupedListCard(
                children: [
                  _MatterInfoRow(
                    icon: Symbols.pin,
                    iconColor: p.accentSky,
                    title: 'Extended Address',
                    value: _orDash(config.threadExtendedAddress),
                    copyValue: config.threadExtendedAddress,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.memory,
                    iconColor: p.accentIndigo,
                    title: 'EUI-64',
                    value: _orDash(config.threadEui64),
                    copyValue: config.threadEui64,
                  ),
                  _MatterInfoRow(
                    icon: Symbols.language,
                    iconColor: p.accentCyan,
                    title: 'ML-EID',
                    value: _orDash(config.threadMlEid),
                    copyValue: config.threadMlEid,
                  ),
                ],
              ),
              const AppSectionLabel('Thread-Kommunikation'),
              GroupedListCard(
                children: [
                  _MatterInfoRow(
                    icon: Symbols.settings_ethernet,
                    iconColor: p.accentBlue,
                    title: 'Port',
                    value: _optionalInt(config.threadCommPort),
                    copyValue: config.threadCommPort?.toString() ?? '',
                  ),
                  _MatterInfoRow(
                    icon: Symbols.group,
                    iconColor: p.accentTeal,
                    title: 'Peers',
                    value: config.threadPeers.isEmpty
                        ? 'Keine Peers'
                        : config.threadPeers.join('\n'),
                    copyValue: config.threadPeers.join(', '),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MatterStatusOverview extends StatelessWidget {
  const _MatterStatusOverview({required this.config});

  final MatterConfig config;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: _StatusChip(
              icon: Symbols.wifi,
              label: config.deviceOnline ? 'Online' : 'Offline',
              color: config.deviceOnline
                  ? p.statusOnline
                  : context.colors.outline,
            ),
          ),
          Expanded(
            child: _StatusChip(
              icon: Symbols.link,
              label: config.paired ? 'Gekoppelt' : 'Offen',
              color: config.paired ? p.accentCyan : context.colors.outline,
            ),
          ),
          Expanded(
            child: _StatusChip(
              icon: Symbols.hub,
              label: config.threadNetworkConnected ? 'Thread' : 'Kein Thread',
              color: config.threadNetworkConnected
                  ? p.accentTeal
                  : context.colors.outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IconBox(
          icon: icon,
          color: color,
          size: AppSizes.iconBoxMd,
          filled: true,
          glow: true,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MatterInfoRow extends StatelessWidget {
  const _MatterInfoRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    this.copyValue,
    this.valueColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String? copyValue;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final canCopy = (copyValue ?? '').trim().isNotEmpty;
    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon: icon, color: iconColor),
          const SizedBox(width: AppSpacing.gutter),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.text.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: context.text.bodyMedium?.copyWith(
                    color: valueColor ?? context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (canCopy)
            Icon(
              Symbols.content_copy,
              size: 18,
              color: context.colors.onSurfaceVariant,
            ),
        ],
      ),
    );

    if (!canCopy) return content;

    return PressScale(
      onTap: () => _copyValue(context, copyValue!.trim(), title),
      semanticLabel: '$title kopieren',
      child: content,
    );
  }
}

class _MatterPasscodeRow extends StatefulWidget {
  const _MatterPasscodeRow({required this.code});

  final String code;

  @override
  State<_MatterPasscodeRow> createState() => _MatterPasscodeRowState();
}

class _MatterPasscodeRowState extends State<_MatterPasscodeRow> {
  var _obscured = true;

  @override
  Widget build(BuildContext context) {
    final hasCode = widget.code.trim().isNotEmpty;
    final display = !hasCode
        ? '—'
        : _obscured
        ? '•' * widget.code.length
        : widget.code;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon: Symbols.password, color: context.palette.accentAmber),
          const SizedBox(width: AppSpacing.gutter),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Setup-Passcode',
                  style: context.text.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  display,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                    letterSpacing: _obscured && hasCode ? 2 : 0.4,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: hasCode
                ? () => setState(() => _obscured = !_obscured)
                : null,
            icon: Icon(
              _obscured ? Symbols.visibility_off : Symbols.visibility,
              color: context.colors.onSurfaceVariant,
            ),
            tooltip: _obscured ? 'Passcode anzeigen' : 'Passcode verbergen',
          ),
          IconButton(
            onPressed: hasCode && !_obscured
                ? () => _copyValue(context, widget.code, 'Setup-Passcode')
                : null,
            icon: Icon(
              Symbols.content_copy,
              color: context.colors.onSurfaceVariant,
            ),
            tooltip: 'Passcode kopieren',
          ),
        ],
      ),
    );
  }
}

String _yesNo(bool value) => value ? 'Ja' : 'Nein';

String _orDash(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? '—' : trimmed;
}

String _idValue(int value) => value == 0 ? '—' : '$value';

String _optionalInt(int? value) => value == null ? '—' : '$value';

String _roleLabel(String role) {
  final trimmed = role.trim();
  if (trimmed.isEmpty) return '—';
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}

Future<void> _copyValue(
  BuildContext context,
  String value,
  String label,
) async {
  await Clipboard.setData(ClipboardData(text: value));
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('$label kopiert')));
}
