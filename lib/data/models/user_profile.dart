// lib/data/models/user_profile.dart
import 'package:hive/hive.dart';
part 'user_profile.g.dart';

@HiveType(typeId: 0)
class UserProfile extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String avatarPath;

  UserProfile({
    required this.id,
    required this.name,
    required this.avatarPath,
  });
}
