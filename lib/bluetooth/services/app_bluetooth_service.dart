import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class AppBluetoothService extends ChangeNotifier {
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
      // Avoid duplicates
      if (!nearbyDevices.any((d) => d.id == device.id)) {
        nearbyDevices.add(device);
        notifyListeners();
        debugPrint("Found device: ${device.name} (${device.id})");
      }
    }, onError: (err) {
      debugPrint("Scan error: $err");
    });

    // Stop scan automatically after timeout
    Future.delayed(timeout, () => stopScan());
  }

  // Stop scanning
  void stopScan() {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    notifyListeners();
  }

  // Select a device
  void selectDevice(DiscoveredDevice device) {
    selectedDevice = device;
    notifyListeners();
  }
}
