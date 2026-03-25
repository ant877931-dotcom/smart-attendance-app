class UserProfile {
  final String id;
  final String fullName;
  final String role;
  final String? groupId;
  final String? teamId;
  final String? subTeamId;

  UserProfile({
    required this.id,
    required this.fullName,
    required this.role,
    this.groupId,
    this.teamId,
    this.subTeamId,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      role: map['role'] as String,
      groupId: map['group_id'] as String?,
      teamId: map['team_id'] as String?,
      subTeamId: map['sub_team_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'role': role,
      'group_id': groupId,
      'team_id': teamId,
      'sub_team_id': subTeamId,
    };
  }
}
