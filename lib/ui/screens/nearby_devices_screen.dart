import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../bluetooth/manager/bluetooth_manager.dart';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../widgets/device_tile.dart';
import 'chat/chat_screen.dart';

class NearbyDevicesScreen extends StatefulWidget {
  const NearbyDevicesScreen({super.key});

  @override
  State<NearbyDevicesScreen> createState() => _NearbyDevicesScreenState();
}

class _NearbyDevicesScreenState extends State<NearbyDevicesScreen> {
  bool _isScanning = false;
  bool _isAdvertising = false;
  final Map<String, String> _deviceStatus = {}; // 'idle' | 'connecting' | 'connected' | 'failed'

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  Future<void> _startScan() async {
    final manager = context.read<BluetoothManager>();
    setState(() {
      _isScanning = true;
      _deviceStatus.clear();
    });

    try {
      await manager.ensurePermissions();
      await manager.startAdvertising(deviceName: "LinkUp_${DateTime.now().millisecondsSinceEpoch}");
      setState(() => _isAdvertising = true);

      await manager.startScan();
    } catch (e, st) {
      debugPrint('[NearbyDevicesScreen] scan/advertise error: $e\n$st');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Scan failed: $e")));
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _connectAndNavigate(DiscoveredDevice device) async {
    final manager = context.read<BluetoothManager>();
    final id = device.id;

    final cur = _deviceStatus[id];
    if (cur == 'connecting' || cur == 'connected') return;

    setState(() => _deviceStatus[id] = 'connecting');

    try {
      await manager.connectAndHandshake(device);
      if (!mounted) return;
      setState(() => _deviceStatus[id] = 'connected');

      // navigation — manager already pushes ChatScreen via navigatorKey, but we also ensure navigation when local context present:
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(device: device)),
        );
      }
    } catch (e, st) {
      debugPrint('[NearbyDevicesScreen] connect failed: $e\n$st');
      if (!mounted) return;
      setState(() => _deviceStatus[id] = 'failed');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Handshake failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BluetoothManager>();
    final devices = manager.nearbyDevices;
    final handshakenIds = manager.handshakenDevices.map((e) => e.device.id).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Devices'),
        actions: [
          IconButton(
            tooltip: _isScanning ? 'Stop Scan' : 'Start Scan',
            icon: Icon(_isScanning ? Icons.stop : Icons.refresh),
            onPressed: _isScanning ? null : _startScan,
          ),
        ],
      ),
      body: devices.isEmpty
          ? Center(child: _isScanning ? const CircularProgressIndicator() : const Text('No devices found'))
          : ListView.builder(
        itemCount: devices.length,
        itemBuilder: (context, i) {
          final device = devices[i];
          final local = _deviceStatus[device.id] ?? 'idle';
          final isConnected = local == 'connected' || handshakenIds.contains(device.id);

          String buttonText;
          Color buttonColor;
          bool enabled;

          if (local == 'connecting') {
            buttonText = 'Connecting...';
            buttonColor = Colors.orange;
            enabled = false;
          } else if (isConnected) {
            buttonText = 'Connected';
            buttonColor = Colors.green;
            enabled = false;
          } else if (local == 'failed') {
            buttonText = 'Failed';
            buttonColor = Colors.red;
            enabled = true;
          } else {
            buttonText = 'Connect';
            buttonColor = Colors.blue;
            enabled = true;
          }

          return DeviceTile(
            device: device,
            isConnected: isConnected,
            buttonText: buttonText,
            buttonColor: buttonColor,
            onConnect: enabled ? (d) async => await _connectAndNavigate(d) : null,
            onDisconnect: null, // disconnect only in Chat/Home
          );
        },
      ),
      floatingActionButton: _isAdvertising
          ? FloatingActionButton(
        tooltip: 'Advertising',
        backgroundColor: Colors.green,
        onPressed: () {},
        child: const Icon(Icons.wifi_tethering),
      )
          : null,
    );
  }
}
