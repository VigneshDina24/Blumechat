import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../data/models/user_profile.dart';
import 'package:uuid/uuid.dart';

class ProfileProvider extends ChangeNotifier {
  UserProfile? _profile;
  UserProfile? get profile => _profile;

  final _uuid = const Uuid();
  static const _boxName = 'users';

  /// Load existing profile from Hive
  Future<void> loadProfile() async {
    final box = await Hive.openBox<UserProfile>(_boxName);
    if (box.isNotEmpty) {
      _profile = box.values.first;
      notifyListeners();
    }
  }

  /// Create and save a new profile
  Future<void> createProfile({required String name, required String avatarPath}) async {
    final box = await Hive.openBox<UserProfile>(_boxName);
    final newProfile = UserProfile(
      id: _uuid.v4(),
      name: name,
      avatarPath: avatarPath,
    );
    await box.clear(); // Keep only 1 profile
    await box.add(newProfile);
    _profile = newProfile;
    notifyListeners();
  }
}
