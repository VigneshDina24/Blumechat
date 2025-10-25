// lib/data/repositories/message_repository.dart
import 'package:uuid/uuid.dart';
import '../models/message_model.dart';
import '../local/local_storage.dart';

class MessageRepository {
  var uuid = Uuid();

  // Send a message
  void sendMessage(String senderId, String receiverId, String content) {
    var message = ChatMessage(
      id: uuid.v4(),
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      timestamp: DateTime.now(),
      isRelayed: false,
    );

    // Save persistently
    LocalStorage.saveMessage(message);

    // Optional: Call BLE send here
  }

  // Receive a message (from BLE / relay)
  void receiveMessage(String senderId, String receiverId, String content,
      {bool isRelayed = true}) {
    var message = ChatMessage(
      id: uuid.v4(),
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      timestamp: DateTime.now(),
      isRelayed: isRelayed,
    );

    // Save persistently
    LocalStorage.saveMessage(message);
  }

  // Get conversation for UI
  List<ChatMessage> getConversation(String deviceA, String deviceB) {
    return LocalStorage.getConversation(deviceA, deviceB);
  }
}
