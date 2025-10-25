// bluetooth_manager.dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hive/hive.dart';
import '../../main.dart';
import '../../ui/screens/chat/chat_screen.dart'; // for navigatorKey

final Uuid linkUpServiceUuid =
Uuid.parse('12345678-1234-5678-1234-56789abcdef0');
final Uuid handshakeCharacteristicUuid =
Uuid.parse('abcdef12-3456-7890-abcd-ef1234567890');

class HandshakenDevice {
  final DiscoveredDevice device;
  final String? profileName;

  HandshakenDevice({required this.device, this.profileName});

  Map<String, dynamic> toMap() {
    return {
      'id': device.id,
      'name': device.name,
      'profileName': profileName,
    };
  }

  static HandshakenDevice fromMap(Map m) {
    final d = DiscoveredDevice(
      id: m['id'] ?? '',
      name: m['name'] ?? '',
      serviceData: const {},
      manufacturerData: Uint8List(0),
      rssi: 0,
      serviceUuids: const [],
    );
    return HandshakenDevice(device: d, profileName: m['profileName']);
  }
}

class BluetoothManager extends ChangeNotifier {
  final FlutterReactiveBle _ble = FlutterReactiveBle();
  final FlutterBlePeripheral _peripheral = FlutterBlePeripheral();

  final List<DiscoveredDevice> _nearbyDevices = [];
  List<DiscoveredDevice> get nearbyDevices => List.unmodifiable(_nearbyDevices);

  final List<HandshakenDevice> _handshakenDevices = [];
  List<HandshakenDevice> get handshakenDevices =>
      List.unmodifiable(_handshakenDevices);

  StreamSubscription<DiscoveredDevice>? _scanSub;
  StreamSubscription<ConnectionStateUpdate>? _connectionSub;
  bool _isScanning = false;
  bool get isScanning => _isScanning;
  bool _isAdvertising = false;
  bool get isAdvertising => _isAdvertising;

  late Box _messagesBox;
  late Box _devicesBox;

  // ---------------- Hive Init ----------------
  Future<void> initHive() async {
    _messagesBox = Hive.box('messages');
    _devicesBox = Hive.box('handshaken_devices');

    for (final key in _devicesBox.keys) {
      final val = _devicesBox.get(key);
      if (val is Map) {
        try {
          final hd = HandshakenDevice.fromMap(Map<String, dynamic>.from(val));
          if (!_handshakenDevices
              .any((d) => d.device.id == hd.device.id)) {
            _handshakenDevices.add(hd);
          }
        } catch (_) {}
      }
    }
    notifyListeners();
  }

  // ---------------- Permissions ----------------
  Future<void> ensurePermissions() async {
    try {
      if (Platform.isAndroid) {
        await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetoothAdvertise,
          Permission.locationWhenInUse,
        ].request();
      } else if (Platform.isIOS) {
        await [
          Permission.bluetooth,
          Permission.locationWhenInUse,
        ].request();
      }
    } catch (e) {
      debugPrint('[BluetoothManager] permission error: $e');
      rethrow;
    }
  }

  // ---------------- Advertising ----------------
  Future<void> startAdvertising({String deviceName = 'LinkUpDevice'}) async {
    if (_isAdvertising) return;
    try {
      final advertiseData = AdvertiseData(
        includeDeviceName: true,
        localName: deviceName,
        serviceUuid: linkUpServiceUuid.toString(),
      );
      await _peripheral.start(advertiseData: advertiseData);
      _isAdvertising = true;
      notifyListeners();
      debugPrint('[BluetoothManager] Advertising started: $deviceName');
    } catch (e) {
      debugPrint('[BluetoothManager] Advertising failed: $e');
      rethrow;
    }
  }

  Future<void> stopAdvertising() async {
    if (!_isAdvertising) return;
    try {
      await _peripheral.stop();
      _isAdvertising = false;
      notifyListeners();
      debugPrint('[BluetoothManager] Advertising stopped.');
    } catch (e) {
      debugPrint('[BluetoothManager] Stop advertising error: $e');
    }
  }

  // ---------------- Scanning ----------------
  Future<void> startScan(
      {Duration duration = const Duration(seconds: 10)}) async {
    if (_isScanning) return;
    _nearbyDevices.clear();
    _isScanning = true;
    notifyListeners();
    debugPrint('[BluetoothManager] Starting scan...');

    try {
      _scanSub = _ble
          .scanForDevices(
        withServices: [linkUpServiceUuid],
        scanMode: ScanMode.lowLatency,
      )
          .listen((device) {
        if (!_nearbyDevices.any((d) => d.id == device.id)) {
          _nearbyDevices.add(device);
          notifyListeners();
          debugPrint(
              '[BluetoothManager] Found device: ${device.name} (${device.id})');
        }
      }, onError: (e) {
        debugPrint('[BluetoothManager] Scan error: $e');
      });

      await Future.delayed(duration);
      await stopScan();
    } catch (e) {
      debugPrint('[BluetoothManager] startScan error: $e');
      rethrow;
    }
  }

  Future<void> stopScan() async {
    if (!_isScanning) return;
    debugPrint('[BluetoothManager] Stopping scan...');
    await _scanSub?.cancel();
    _scanSub = null;
    _isScanning = false;
    notifyListeners();
  }

  // ---------------- Connect & Handshake ----------------
  Future<void> connectAndHandshake(DiscoveredDevice device,
      {String? myUserId}) async {
    debugPrint('[BluetoothManager] Connecting to ${device.id}');
    try {
      await ensurePermissions();

      final connection = _ble.connectToDevice(
        id: device.id,
        connectionTimeout: const Duration(seconds: 10),
      );

      await for (final update in connection) {
        debugPrint('[BluetoothManager] Connection update: $update');

        if (update.connectionState == DeviceConnectionState.connected) {
          debugPrint('[BluetoothManager] Connected to ${device.id}');

          if (!_handshakenDevices
              .any((d) => d.device.id == device.id)) {
            final newHd = HandshakenDevice(
              device: device,
              profileName: device.name.isNotEmpty ? device.name : null,
            );
            _handshakenDevices.add(newHd);
            await _devicesBox.put(device.id, newHd.toMap());
            notifyListeners();
          }

          // ✅ Navigate to chat after connection
          if (navigatorKey.currentState != null) {
            navigatorKey.currentState!.push(
              MaterialPageRoute(
                builder: (_) => ChatScreenWrapper(device: device),
              ),
            );
          }

          return;
        }
      }
    } catch (e) {
      debugPrint('[BluetoothManager] connectAndHandshake error: $e');
      rethrow;
    }
  }

  // ---------------- Disconnect ----------------
  Future<void> disconnectDevice(String deviceId) async {
    debugPrint('[BluetoothManager] Disconnecting $deviceId');
    try {
      // ✅ Correct modern method for disconnection
      await _connectionSub?.cancel();
      _connectionSub = null;
      debugPrint('[BluetoothManager] Device $deviceId disconnected.');
    } catch (e) {
      debugPrint('[BluetoothManager] BLE disconnect error: $e');
    }

    _handshakenDevices.removeWhere((d) => d.device.id == deviceId);
    await _devicesBox.delete(deviceId);
    notifyListeners();
  }

  // ---------------- Messages ----------------
  List<String> getMessagesForDevice(String deviceId) {
    final stored = _messagesBox.get(deviceId);
    if (stored is List) {
      return List<String>.from(stored.map((e) => e.toString()));
    }
    return [];
  }

  Future<void> addMessageForDevice(String deviceId, String message) async {
    final list = getMessagesForDevice(deviceId);
    list.add(message);
    await _messagesBox.put(deviceId, list);
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _connectionSub?.cancel();
    try {
      _peripheral.stop();
    } catch (_) {}
    super.dispose();
  }
}

/// Wrapper to avoid circular import
class ChatScreenWrapper extends StatelessWidget {
  final DiscoveredDevice device;
  const ChatScreenWrapper({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return ChatScreen(device: device);
  }
}
