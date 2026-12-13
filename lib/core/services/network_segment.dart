/// Assumed LAN mask when the platform does not report one (/24).
const defaultLanMask = '255.255.255.0';

/// `direct` when [localIp] shares a subnet with any of [deviceIps], else `cloud`.
String resolveAutoConnectionMode({
  required String? localIp,
  required String? subnetMask,
  required Iterable<String> deviceIps,
}) {
  final local = parseIpv4(localIp);
  if (local == null) return 'cloud';

  final mask = _effectiveMask(subnetMask);
  for (final deviceIp in deviceIps) {
    final remote = parseIpv4(deviceIp);
    if (remote != null && (local & mask) == (remote & mask)) return 'direct';
  }
  return 'cloud';
}

/// Parses a dotted IPv4 address into a 32-bit value. Returns null otherwise.
int? parseIpv4(String? ip) {
  if (ip == null) return null;
  final parts = ip.trim().split('.');
  if (parts.length != 4) return null;
  var value = 0;
  for (final part in parts) {
    if (part.isEmpty || part.length > 3) return null;
    final octet = int.tryParse(part);
    if (octet == null || octet < 0 || octet > 255) return null;
    value = (value << 8) | octet;
  }
  return value;
}

int _effectiveMask(String? subnetMask) {
  final parsed = parseIpv4(subnetMask);
  if (parsed == null || parsed == 0) return parseIpv4(defaultLanMask)!;
  return parsed;
}
