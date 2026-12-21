import 'package:flutter_test/flutter_test.dart';
import 'package:virtumi_home/shared/data/supabase/mappers/config_mappers.dart';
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
      expect(config.vendorId, 65521);
      expect(config.productId, 32768);
      expect(config.discriminator, 3840);
    });

    test('reads the current firmware Matter and Thread payload', () {
      final config = mapMatterConfigFromUdp({
        'device_online': 1,
        'device_mac': '74:4d:bd:60:0c:1e',
        'matter_commissioned': 1,
        'matter_setup_passcode': 77815790,
        'matter_pairing_active': 0,
        'matter_Vendor_ID': 65521,
        'matter_Product_ID': 32768,
        'matter_Discriminator': 3840,
        'matter_Commissioning_Flow': 'Standard',
        'matter_Rendezvous_Information': 'BLE,OnNetwork',
        'matter_QR_Code': 'MT:Y.K90GSY00EX516IO10',
        'thread_network_connected': 1,
        'thread_network_name': 'MyHome2005516341',
        'thread_pan_id': 49389,
        'thread_extended_address': '744dbdfffe600c1e',
        'thread_role': 'router',
        'thread_eui64': '744dbdfffe600c1e',
        'thread_ml_eid': 'fdca:5d59:6dd7:0:13e0:1259:ea9c:94a3',
        'thread_ext_pan_id': 'ca5d596dd77c4666',
        'thread_channel': 25,
        'thread_comm_ready': 1,
        'thread_comm_port': 49200,
        'thread_peers': ['peer-a', 'peer-b'],
      });

      expect(config.deviceOnline, isTrue);
      expect(config.deviceMac, '74:4d:bd:60:0c:1e');
      expect(config.paired, isTrue);
      expect(config.pairingActive, isFalse);
      expect(config.setupCode, '77815790');
      expect(config.qrPayload, 'MT:Y.K90GSY00EX516IO10');
      expect(config.vendorId, 65521);
      expect(config.productId, 32768);
      expect(config.discriminator, 3840);
      expect(config.commissioningFlow, 'Standard');
      expect(config.rendezvousInfo, 'BLE,OnNetwork');
      expect(config.threadNetworkConnected, isTrue);
      expect(config.threadEnabled, isTrue);
      expect(config.threadNetworkName, 'MyHome2005516341');
      expect(config.threadPanId, 49389);
      expect(config.threadExtendedAddress, '744dbdfffe600c1e');
      expect(config.threadRole, 'router');
      expect(config.threadEui64, '744dbdfffe600c1e');
      expect(config.threadMlEid, 'fdca:5d59:6dd7:0:13e0:1259:ea9c:94a3');
      expect(config.threadExtPanId, 'ca5d596dd77c4666');
      expect(config.threadChannel, 25);
      expect(config.threadCommReady, isTrue);
      expect(config.threadCommPort, 49200);
      expect(config.threadPeers, ['peer-a', 'peer-b']);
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

  group('mapMatterConfig', () {
    test('reads cloud matter_settings including Thread columns', () {
      final config = mapMatterConfig({
        'is_commissioned': true,
        'setup_passcode': '77815790',
        'pairing_active': 0,
        'vendor_id': 65521,
        'product_id': 32768,
        'discriminator': 3840,
        'commissioning_flow': 'Standard',
        'rendezvous_info': 'BLE,OnNetwork',
        'qr_code': 'MT:Y.K90GSY00EX516IO10',
        'device_online': 1,
        'device_mac': '74:4d:bd:60:0c:1e',
        'thread_network_connected': 1,
        'thread_network_name': 'MyHome2005516341',
        'thread_pan_id': 49389,
        'thread_extended_address': '744dbdfffe600c1e',
        'thread_role': 'router',
        'thread_eui64': '744dbdfffe600c1e',
        'thread_ml_eid': 'fdca:5d59:6dd7:0:13e0:1259:ea9c:94a3',
        'thread_ext_pan_id': 'ca5d596dd77c4666',
        'thread_channel': 25,
        'thread_comm_ready': 1,
        'thread_comm_port': 49200,
        'thread_peers': <dynamic>[],
      });

      expect(config.paired, isTrue);
      expect(config.enabled, isTrue);
      expect(config.pairingActive, isFalse);
      expect(config.setupCode, '77815790');
      expect(config.qrPayload, 'MT:Y.K90GSY00EX516IO10');
      expect(config.deviceOnline, isTrue);
      expect(config.deviceMac, '74:4d:bd:60:0c:1e');
      expect(config.vendorId, 65521);
      expect(config.commissioningFlow, 'Standard');
      expect(config.rendezvousInfo, 'BLE,OnNetwork');
      expect(config.threadNetworkConnected, isTrue);
      expect(config.threadNetworkName, 'MyHome2005516341');
      expect(config.threadPanId, 49389);
      expect(config.threadChannel, 25);
      expect(config.threadCommPort, 49200);
      expect(config.threadPeers, isEmpty);
    });

    test('keeps empty Thread fields when the cloud row has no values', () {
      final config = mapMatterConfig({
        'is_commissioned': true,
        'setup_passcode': '28558376',
        'pairing_active': 0,
        'vendor_id': 65521,
        'product_id': 32768,
        'discriminator': 3840,
        'commissioning_flow': 'Standard',
        'rendezvous_info': 'BLE,OnNetwork',
        'qr_code': 'MT:Y.K90GSY00IXUA4ZM00',
        'device_online': 0,
        'device_mac': null,
        'thread_network_connected': 0,
        'thread_network_name': null,
        'thread_pan_id': null,
        'thread_extended_address': null,
        'thread_role': null,
        'thread_eui64': null,
        'thread_ml_eid': null,
        'thread_ext_pan_id': null,
        'thread_channel': null,
        'thread_comm_ready': 0,
        'thread_comm_port': null,
        'thread_peers': <dynamic>[],
      });

      expect(config.deviceOnline, isFalse);
      expect(config.deviceMac, '');
      expect(config.threadNetworkConnected, isFalse);
      expect(config.threadNetworkName, '');
      expect(config.threadPanId, isNull);
      expect(config.threadChannel, isNull);
      expect(config.threadCommPort, isNull);
      expect(config.threadPeers, isEmpty);
    });
  });
}
