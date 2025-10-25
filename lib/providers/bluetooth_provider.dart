import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class BluetoothProvider extends ChangeNotifier {
  final flutterReactiveBle = FlutterReactiveBle();

  List<DiscoveredDevice> nearbyDevices = [];
  DiscoveredDevice? selectedDevice;

  StreamSubscription<DiscoveredDevice>? _scanSubscription;

  // Start scanning for nearby devices
  void startScan({Duration timeout = const Duration(seconds: 5)}) {
    nearbyDevices.clear();
    notifyListeners();

    _scanSubscription = flutterReactiveBle
        .scanForDevices(withServices: [], scanMode: ScanMode.lowLatency)
        .listen((device) {
      if (!nearbyDevices.any((d) => d.id == device.id)) {
        nearbyDevices.add(device);
        notifyListeners();
        debugPrint("Found device: ${device.name} (${device.id})");
      }
    }, onError: (err) {
      debugPrint("Scan error: $err");
    });

    // Stop scanning after timeout
    Future.delayed(timeout, () => stopScan());
  }

  // Stop scanning
  void stopScan() {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    notifyListeners();
  }

  // Select device
  void selectDevice(DiscoveredDevice device) {
    selectedDevice = device;
    notifyListeners();
  }
}
