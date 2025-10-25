import 'package:flutter/material.dart';
import '../../data/models/message_model.dart';
import '../../data/repositories/message_repository.dart';

class ChatProvider extends ChangeNotifier {
  final MessageRepository repository;

  ChatProvider({required this.repository});

  List<ChatMessage> _allMessages = [];

  List<ChatMessage> get messages => _allMessages;

  void sendMessage(ChatMessage message) {
    repository.sendMessage(
      message.senderId,
      message.receiverId,
      message.content,
    );
    _allMessages.add(message);
    notifyListeners();
  }

  void receiveMessage(ChatMessage message) {
    repository.receiveMessage(
      message.senderId,
      message.receiverId,
      message.content,
      isRelayed: message.isRelayed,
    );
    _allMessages.add(message);
    notifyListeners();
  }

  List<ChatMessage> getConversation(String deviceId) {
    return _allMessages
        .where((msg) =>
    msg.senderId == deviceId || msg.receiverId == deviceId)
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }
}
