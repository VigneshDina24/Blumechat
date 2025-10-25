import 'package:flutter/material.dart';
import '../../../bluetooth/manager/bluetooth_manager.dart';

class HandshakenDeviceTile extends StatelessWidget {
  final HandshakenDevice device;
  final VoidCallback onOpenChat;
  final VoidCallback onDisconnect;
  final String? lastMessage;

  const HandshakenDeviceTile({
    super.key,
    required this.device,
    required this.onOpenChat,
    required this.onDisconnect,
    this.lastMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.green.shade50,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: ListTile(
        leading: const Icon(Icons.bluetooth_connected, color: Colors.green),
        title: Text(device.profileName ?? device.device.name),
        subtitle: Text(lastMessage != null && lastMessage!.isNotEmpty ? lastMessage! : 'No messages yet'),
        trailing: IconButton(
          icon: const Icon(Icons.link_off, color: Colors.red),
          onPressed: onDisconnect,
        ),
        onTap: onOpenChat,
      ),
    );
  }
}
