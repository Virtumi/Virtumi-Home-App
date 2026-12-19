import 'package:flutter/widgets.dart';

/// Date & time configuration for a device.
@immutable
class DateTimeConfig {
  const DateTimeConfig({
    this.automatic = true,
    this.timezone = 'Berlin, Deutschland',
    this.timezoneTz = 'CET-1CEST,M3.5.0,M10.5.0/3',
    this.ntpServer = 'pool.ntp.org',
    this.secondaryNtpServer = 'time.google.com',
    this.use24HourFormat = true,
    this.dateFormat = 'DD.MM.YYYY',
    this.manualDate = '',
    this.manualTime = '',
    this.deviceDate = '',
    this.deviceTime = '',
  });

  final bool automatic;

  /// Human-readable timezone/location label ("Stadt, Land").
  final String timezone;

  /// POSIX TZ string of the selected location.
  final String timezoneTz;
  final String ntpServer;
  final String secondaryNtpServer;
  final bool use24HourFormat;
  final String dateFormat;

  /// Manually set date ("dd.MM.yyyy") and time ("HH:mm:ss"), used when
  /// [automatic] is disabled.
  final String manualDate;
  final String manualTime;

  /// Current device clock from the last read. Display only; saving settings
  /// does not write these back as a new setpoint.
  /// [deviceDate] is `YYYY-MM-DD`, [deviceTime] is `HH:MM:SS`.
  final String deviceDate;
  final String deviceTime;

  DateTimeConfig copyWith({
    bool? automatic,
    String? timezone,
    String? timezoneTz,
    String? ntpServer,
    String? secondaryNtpServer,
    bool? use24HourFormat,
    String? dateFormat,
    String? manualDate,
    String? manualTime,
    String? deviceDate,
    String? deviceTime,
  }) {
    return DateTimeConfig(
      automatic: automatic ?? this.automatic,
      timezone: timezone ?? this.timezone,
      timezoneTz: timezoneTz ?? this.timezoneTz,
      ntpServer: ntpServer ?? this.ntpServer,
      secondaryNtpServer: secondaryNtpServer ?? this.secondaryNtpServer,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      dateFormat: dateFormat ?? this.dateFormat,
      manualDate: manualDate ?? this.manualDate,
      manualTime: manualTime ?? this.manualTime,
      deviceDate: deviceDate ?? this.deviceDate,
      deviceTime: deviceTime ?? this.deviceTime,
    );
  }
}

/// Matter / Thread smart-home protocol configuration.
@immutable
class MatterConfig {
  const MatterConfig({
    this.enabled = false,
    this.paired = false,
    this.pairingActive = false,
    this.setupCode = '',
    this.qrPayload = '',
    this.fabricCount = 0,
    this.threadEnabled = false,
    this.deviceOnline = false,
    this.espnowMac = '',
    this.vendorId = 0,
    this.productId = 0,
    this.discriminator = 0,
    this.commissioningFlow = '',
    this.rendezvousInfo = '',
    this.threadNetworkConnected = false,
    this.threadNetworkName = '',
    this.threadPanId,
    this.threadExtendedAddress = '',
    this.threadRole = '',
    this.threadEui64 = '',
    this.threadMlEid = '',
    this.threadExtPanId = '',
    this.threadChannel,
    this.threadCommReady = false,
    this.threadCommPort,
    this.threadPeers = const [],
  });

  final bool enabled;
  final bool paired;
  final bool pairingActive;
  final String setupCode;

  /// Raw Matter onboarding payload encoded in the pairing QR code.
  final String qrPayload;
  final int fabricCount;
  final bool threadEnabled;

  final bool deviceOnline;
  final String espnowMac;
  final int vendorId;
  final int productId;
  final int discriminator;
  final String commissioningFlow;
  final String rendezvousInfo;

  final bool threadNetworkConnected;
  final String threadNetworkName;
  final int? threadPanId;
  final String threadExtendedAddress;
  final String threadRole;
  final String threadEui64;
  final String threadMlEid;
  final String threadExtPanId;
  final int? threadChannel;
  final bool threadCommReady;
  final int? threadCommPort;
  final List<String> threadPeers;

  /// True when the device provided a QR payload or a manual setup code.
  bool get hasPairingData =>
      qrPayload.trim().isNotEmpty || setupCode.trim().isNotEmpty;

  MatterConfig copyWith({
    bool? enabled,
    bool? paired,
    bool? pairingActive,
    String? setupCode,
    String? qrPayload,
    int? fabricCount,
    bool? threadEnabled,
    bool? deviceOnline,
    String? espnowMac,
    int? vendorId,
    int? productId,
    int? discriminator,
    String? commissioningFlow,
    String? rendezvousInfo,
    bool? threadNetworkConnected,
    String? threadNetworkName,
    int? threadPanId,
    String? threadExtendedAddress,
    String? threadRole,
    String? threadEui64,
    String? threadMlEid,
    String? threadExtPanId,
    int? threadChannel,
    bool? threadCommReady,
    int? threadCommPort,
    List<String>? threadPeers,
  }) {
    return MatterConfig(
      enabled: enabled ?? this.enabled,
      paired: paired ?? this.paired,
      pairingActive: pairingActive ?? this.pairingActive,
      setupCode: setupCode ?? this.setupCode,
      qrPayload: qrPayload ?? this.qrPayload,
      fabricCount: fabricCount ?? this.fabricCount,
      threadEnabled: threadEnabled ?? this.threadEnabled,
      deviceOnline: deviceOnline ?? this.deviceOnline,
      espnowMac: espnowMac ?? this.espnowMac,
      vendorId: vendorId ?? this.vendorId,
      productId: productId ?? this.productId,
      discriminator: discriminator ?? this.discriminator,
      commissioningFlow: commissioningFlow ?? this.commissioningFlow,
      rendezvousInfo: rendezvousInfo ?? this.rendezvousInfo,
      threadNetworkConnected:
          threadNetworkConnected ?? this.threadNetworkConnected,
      threadNetworkName: threadNetworkName ?? this.threadNetworkName,
      threadPanId: threadPanId ?? this.threadPanId,
      threadExtendedAddress:
          threadExtendedAddress ?? this.threadExtendedAddress,
      threadRole: threadRole ?? this.threadRole,
      threadEui64: threadEui64 ?? this.threadEui64,
      threadMlEid: threadMlEid ?? this.threadMlEid,
      threadExtPanId: threadExtPanId ?? this.threadExtPanId,
      threadChannel: threadChannel ?? this.threadChannel,
      threadCommReady: threadCommReady ?? this.threadCommReady,
      threadCommPort: threadCommPort ?? this.threadCommPort,
      threadPeers: threadPeers ?? this.threadPeers,
    );
  }
}

/// Physical location assignment of a device.
@immutable
class DeviceLocation {
  const DeviceLocation({
    this.deviceName = '',
    this.houseName = '',
    this.houseIconKey = 'haus',
    this.floorName = '',
    this.floorIconKey = 'obergeschoss',
    this.roomName = '',
    this.roomIconKey = 'buero',
    this.note = '',
  });

  final String deviceName;
  final String houseName;
  final String houseIconKey;
  final String floorName;
  final String floorIconKey;
  final String roomName;
  final String roomIconKey;
  final String note;

  DeviceLocation copyWith({
    String? deviceName,
    String? houseName,
    String? houseIconKey,
    String? floorName,
    String? floorIconKey,
    String? roomName,
    String? roomIconKey,
    String? note,
  }) {
    return DeviceLocation(
      deviceName: deviceName ?? this.deviceName,
      houseName: houseName ?? this.houseName,
      houseIconKey: houseIconKey ?? this.houseIconKey,
      floorName: floorName ?? this.floorName,
      floorIconKey: floorIconKey ?? this.floorIconKey,
      roomName: roomName ?? this.roomName,
      roomIconKey: roomIconKey ?? this.roomIconKey,
      note: note ?? this.note,
    );
  }
}
