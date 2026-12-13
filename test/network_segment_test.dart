import 'package:flutter_test/flutter_test.dart';
import 'package:virtumi_home/core/services/network_segment.dart';

void main() {
  test('same /24 is local', () {
    expect(
      resolveAutoConnectionMode(
        localIp: '192.168.1.20',
        subnetMask: '255.255.255.0',
        deviceIps: const ['192.168.1.50'],
      ),
      'direct',
    );
  });

  test('different third octet on /24 is cloud', () {
    expect(
      resolveAutoConnectionMode(
        localIp: '192.168.1.20',
        subnetMask: '255.255.255.0',
        deviceIps: const ['192.168.2.20'],
      ),
      'cloud',
    );
  });

  test('/16 treats both third octets as the same segment', () {
    expect(
      resolveAutoConnectionMode(
        localIp: '192.168.1.20',
        subnetMask: '255.255.0.0',
        deviceIps: const ['192.168.2.20'],
      ),
      'direct',
    );
  });

  test('missing mask falls back to /24', () {
    expect(
      resolveAutoConnectionMode(
        localIp: '10.0.0.8',
        subnetMask: null,
        deviceIps: const ['10.0.0.9', '10.0.1.9'],
      ),
      'direct',
    );
    expect(
      resolveAutoConnectionMode(
        localIp: '10.0.0.8',
        subnetMask: '',
        deviceIps: const ['10.0.1.9'],
      ),
      'cloud',
    );
  });

  test('no wifi address or no device address stays on cloud', () {
    expect(
      resolveAutoConnectionMode(
        localIp: null,
        subnetMask: '255.255.255.0',
        deviceIps: const ['192.168.1.10'],
      ),
      'cloud',
    );
    expect(
      resolveAutoConnectionMode(
        localIp: '192.168.1.10',
        subnetMask: '255.255.255.0',
        deviceIps: const [],
      ),
      'cloud',
    );
    expect(
      resolveAutoConnectionMode(
        localIp: 'fe80::1',
        subnetMask: '255.255.255.0',
        deviceIps: const ['192.168.1.10'],
      ),
      'cloud',
    );
  });

  test('one matching device among others is enough', () {
    expect(
      resolveAutoConnectionMode(
        localIp: '192.168.178.12',
        subnetMask: '255.255.255.0',
        deviceIps: const ['10.0.0.4', '', '192.168.178.40'],
      ),
      'direct',
    );
  });
}
