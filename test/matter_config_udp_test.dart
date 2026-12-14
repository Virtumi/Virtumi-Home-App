import 'package:flutter_test/flutter_test.dart';
import 'package:virtumi_home/shared/data/udp/udp_mappers.dart';

void main() {
  group('mapMatterConfigFromUdp', () {
    test('reads firmware numbers for a commissioned device', () {
      final config = mapMatterConfigFromUdp({
        'user_mail': 'user@example.com',
        'is_commissioned': 1,
        'setup_passcode': 20202021,
        'pairing_active': 0,
        'vendor_id': 65521,
        'product_id': 32768,
        'discriminator': 3840,
        'commissioning_flow': '0',
        'rendezvous_info': '2',
        'qr_code': 'MT:YNJV7N2B700KA0648G00',
      });

      expect(config.paired, isTrue);
      expect(config.enabled, isTrue);
      expect(config.setupCode, '20202021');
      expect(config.qrPayload, 'MT:YNJV7N2B700KA0648G00');
      expect(config.hasPairingData, isTrue);
    });

    test('reads an uncommissioned device without pairing data', () {
      final config = mapMatterConfigFromUdp({
        'user_mail': 'user@example.com',
        'is_commissioned': 0,
        'pairing_active': 0,
        'vendor_id': 0,
        'product_id': 0,
        'discriminator': 0,
        'commissioning_flow': '',
        'rendezvous_info': '',
        'qr_code': '',
      });

      expect(config.paired, isFalse);
      expect(config.enabled, isFalse);
      expect(config.setupCode, '');
      expect(config.qrPayload, '');
      expect(config.hasPairingData, isFalse);
    });

    test('accepts bool flags and text digits', () {
      final config = mapMatterConfigFromUdp({
        'is_commissioned': false,
        'pairing_active': '1',
        'setup_passcode': '34970112332',
        'qr_code': 'MT:ABC',
      });

      expect(config.paired, isFalse);
      expect(config.enabled, isTrue);
      expect(config.setupCode, '34970112332');
      expect(config.qrPayload, 'MT:ABC');
    });
  });
}
