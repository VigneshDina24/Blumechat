// lib/data/local/local_storage.dart
import 'package:hive_flutter/hive_flutter.dart';
import '../models/message_model.dart';
import '../models/user_profile.dart';

class LocalStorage {
  // Initialize Hive
  static Future<void> init() async {
    await Hive.initFlutter();

    Hive.registerAdapter(UserProfileAdapter());
    Hive.registerAdapter(ChatMessageAdapter());

    await Hive.openBox<UserProfile>('profiles');
    await Hive.openBox<ChatMessage>('messages');
  }

  // ---------- Profiles ----------
  static void saveProfile(UserProfile profile) {
    var box = Hive.box<UserProfile>('profiles');
    box.put('myProfile', profile);
  }

  static UserProfile? getProfile() {
    var box = Hive.box<UserProfile>('profiles');
    return box.get('myProfile');
  }

  // ---------- Messages ----------
  static void saveMessage(ChatMessage message) {
    var box = Hive.box<ChatMessage>('messages');
    box.add(message);
  }

  static List<ChatMessage> getConversation(String deviceA, String deviceB) {
    var box = Hive.box<ChatMessage>('messages');
    return box.values
        .where((msg) =>
    (msg.senderId == deviceA && msg.receiverId == deviceB) ||
        (msg.senderId == deviceB && msg.receiverId == deviceA))
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }
}
