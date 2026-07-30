import 'user.dart';

class GroupMember {
  final String userId;
  final AppUser user;

  GroupMember({required this.userId, required this.user});

  factory GroupMember.fromJson(Map<String, dynamic> json) => GroupMember(
        userId: json['userId'] as String,
        user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
      );
}

class Group {
  final String id;
  final String name;
  final String createdBy;
  final List<GroupMember> members;

  Group({required this.id, required this.name, required this.createdBy, required this.members});

  factory Group.fromJson(Map<String, dynamic> json) => Group(
        id: json['id'] as String,
        name: json['name'] as String,
        createdBy: json['createdBy'] as String,
        members: (json['members'] as List<dynamic>? ?? [])
            .map((m) => GroupMember.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}
