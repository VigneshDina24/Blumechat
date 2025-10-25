import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class DeviceTile extends StatelessWidget {
  final DiscoveredDevice device;
  final bool isConnected;
  final Future<void> Function(DiscoveredDevice)? onConnect;
  final Future<void> Function(DiscoveredDevice)? onDisconnect;
  final String? buttonText;
  final Color? buttonColor;

  const DeviceTile({
    super.key,
    required this.device,
    required this.isConnected,
    this.onConnect,
    this.onDisconnect,
    this.buttonText,
    this.buttonColor,
  });

  @override
  Widget build(BuildContext context) {
    final text = buttonText ?? (isConnected ? 'Connected' : 'Connect');
    final color = buttonColor ?? (isConnected ? Colors.green : Colors.blue);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const Icon(Icons.bluetooth, color: Colors.blueAccent),
        title: Text(device.name.isNotEmpty ? device.name : 'Unnamed Device'),
        subtitle: Text(device.id),
        trailing: isConnected
            ? ElevatedButton(
          onPressed: onDisconnect != null ? () => onDisconnect!(device) : null,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Disconnect'),
        )
            : ElevatedButton(
          onPressed: onConnect != null ? () => onConnect!(device) : null,
          style: ElevatedButton.styleFrom(backgroundColor: color),
          child: Text(text),
        ),
      ),
    );
  }
}
