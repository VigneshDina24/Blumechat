import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive/hive.dart';

import '../../../bluetooth/manager/bluetooth_manager.dart';
import '../../widgets/handshaken_device_tile.dart';
import '../chat/chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BluetoothManager>();
    final handshaken = manager.handshakenDevices;
    final messagesBox = Hive.box('messages');

    return Scaffold(
      appBar: AppBar(title: const Text('LinkUp Home')),
      body: handshaken.isEmpty
          ? const Center(
        child: Text(
          'No connected profiles yet.\nScan nearby devices to connect.',
          textAlign: TextAlign.center,
        ),
      )
          : ListView.builder(
        itemCount: handshaken.length,
        itemBuilder: (context, i) {
          final hd = handshaken[i];
          final stored = messagesBox.get(hd.device.id);
          final last = (stored is List && stored.isNotEmpty)
              ? stored.last.toString()
              : '';
          return HandshakenDeviceTile(
            device: hd,
            lastMessage: last,
            onOpenChat: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(device: hd.device),
                ),
              );
            },
            onDisconnect: () async {
              final messenger = ScaffoldMessenger.of(context); // capture before async
              final deviceName = hd.device.name;

              await manager.disconnectDevice(hd.device.id);

              messenger.showSnackBar(
                SnackBar(content: Text('Disconnected from $deviceName')),
              );
            },

          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Scan Nearby Devices',
        onPressed: () => Navigator.pushNamed(context, '/bluetooth'),
        backgroundColor: Colors.green,
        child: const Icon(Icons.search),
      ),
    );
  }
}
