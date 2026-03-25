/// Attendance Model - Represents attendance records with user hierarchy data
class AttendanceModel {
  // ============================================
  // Identity
  // ============================================
  final String id;
  final String userId;
  final DateTime checkInTime;
  final String status;

  // ============================================
  // Location Data
  // ============================================
  final double? locationLat;
  final double? locationLong;

  // ============================================
  // User Hierarchy Names (from joins)
  // ============================================
  final String? fullName;
  final String? groupName;
  final String? teamName;
  final String? subTeamName;

  /// Constructor
  AttendanceModel({
    required this.id,
    required this.userId,
    required this.checkInTime,
    required this.status,
    this.locationLat,
    this.locationLong,
    this.fullName,
    this.groupName,
    this.teamName,
    this.subTeamName,
  });

  /// Check if attendance is on time
  bool get isOnTime => status.toLowerCase() == 'present';

  /// Check if attendance is late
  bool get isLate => status.toLowerCase() == 'late';

  /// Create AttendanceModel from JSON (database response)
  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    final userProfile = json['user_profiles'];

    return AttendanceModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      checkInTime: json['check_in_time'] != null
          ? DateTime.parse(json['check_in_time'].toString()).toLocal()
          : DateTime.now(),
      status: json['status']?.toString() ?? 'present',
      locationLat: (json['location_lat'] as num?)?.toDouble(),
      locationLong: (json['location_long'] as num?)?.toDouble(),
      fullName: userProfile?['full_name']?.toString() ?? 'Karyawan',
      groupName: userProfile?['groups']?['group_name']?.toString() ?? '-',
      teamName: userProfile?['teams']?['team_name']?.toString() ?? '-',
      subTeamName:
          userProfile?['sub_teams']?['sub_team_name']?.toString() ?? '-',
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'check_in_time': checkInTime.toIso8601String(),
      'status': status,
      'location_lat': locationLat,
      'location_long': locationLong,
    };
  }
}

/// Attendance Summary - Statistics model
class AttendanceSummary {
  final String status;
  final int count;

  AttendanceSummary({required this.status, required this.count});

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      status: json['status']?.toString() ?? 'unknown',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Activity Model - Represents an activity/event
class ActivityModel {
  // ============================================
  // Identity
  // ============================================
  final String id;
  final String title;
  final String description;

  // ============================================
  // Hierarchy IDs
  // ============================================
  final String? groupId;
  final String? teamId;
  final String? subTeamId;

  // ============================================
  // Location Data
  // ============================================
  final double latitude;
  final double longitude;
  final double radius;

  // ============================================
  // Additional Data
  // ============================================
  final String? qrImageUrl;
  final DateTime createdAt;

  /// Constructor
  ActivityModel({
    required this.id,
    required this.title,
    required this.description,
    this.groupId,
    this.teamId,
    this.subTeamId,
    required this.latitude,
    required this.longitude,
    required this.radius,
    this.qrImageUrl,
    required this.createdAt,
  });

  /// Create ActivityModel from JSON
  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    return ActivityModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Tanpa Judul',
      description: json['description']?.toString() ?? '-',
      groupId: json['group_id']?.toString(),
      teamId: json['team_id']?.toString(),
      subTeamId: json['sub_team_id']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      radius: (json['radius_meters'] as num?)?.toDouble() ?? 100.0,
      qrImageUrl: json['qr_image_url']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString()).toLocal()
          : DateTime.now(),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'group_id': groupId,
      'team_id': teamId,
      'sub_team_id': subTeamId,
      'latitude': latitude,
      'longitude': longitude,
      'radius_meters': radius,
      'qr_image_url': qrImageUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Leave Request Model
class LeaveRequestModel {
  final String id;
  final String userId;
  final int activityId;
  final String type;
  final String reason;
  final String? attachmentUrl;
  final String status;
  final DateTime createdAt;

  LeaveRequestModel({
    required this.id,
    required this.userId,
    required this.activityId,
    required this.type,
    required this.reason,
    this.attachmentUrl,
    required this.status,
    required this.createdAt,
  });

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      activityId: json['activity_id'] as int? ?? 0,
      type: json['type']?.toString() ?? 'sakit',
      reason: json['reason']?.toString() ?? '',
      attachmentUrl: json['attachment_url']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString()).toLocal()
          : DateTime.now(),
    );
  }

  /// Check if leave is approved
  bool get isApproved => status.toLowerCase() == 'approved';

  /// Check if leave is pending
  bool get isPending => status.toLowerCase() == 'pending';

  /// Check if leave is rejected
  bool get isRejected => status.toLowerCase() == 'rejected';
}
