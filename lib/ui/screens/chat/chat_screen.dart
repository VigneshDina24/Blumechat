import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import '../../../bluetooth/manager/bluetooth_manager.dart';

class ChatScreen extends StatefulWidget {
  final DiscoveredDevice device;
  const ChatScreen({super.key, required this.device});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  late Box _messagesBox;
  List<String> _messages = [];

  @override
  void initState() {
    super.initState();
    _messagesBox = Hive.box('messages');
    final stored = _messagesBox.get(widget.device.id);
    if (stored is List) {
      _messages = List<String>.from(stored.map((e) => e.toString()));
    } else {
      _messages = [];
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _messages.add(text);
    await _messagesBox.put(widget.device.id, _messages);
    // also notify manager if you want to send over BLE characteristic
    final bt = context.read<BluetoothManager>();
    await bt.addMessageForDevice(widget.device.id, text);
    setState(() {});
    _controller.clear();
  }

  Future<void> _disconnect() async {
    final bt = context.read<BluetoothManager>();
    await bt.disconnectDevice(widget.device.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.device.name.isNotEmpty ? widget.device.name : widget.device.id;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Disconnect',
            icon: const Icon(Icons.link_off),
            onPressed: _disconnect,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(child: Text('No messages yet'))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              itemCount: _messages.length,
              itemBuilder: (context, i) => ListTile(
                title: Text(_messages[i]),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(hintText: 'Enter message'),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.green),
                  onPressed: _sendMessage,
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}
