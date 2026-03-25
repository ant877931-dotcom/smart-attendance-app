import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/models/attendance_model.dart';

void main() {
  group('AttendanceModel Tests', () {
    test('creates AttendanceModel from JSON correctly', () {
      final json = {
        'id': '123',
        'user_id': 'user123',
        'check_in_time': '2024-01-15T08:00:00Z',
        'status': 'present',
        'location_lat': -6.2,
        'location_long': 106.8,
      };

      final model = AttendanceModel.fromJson(json);

      expect(model.id, '123');
      expect(model.userId, 'user123');
      expect(model.status, 'present');
      expect(model.locationLat, -6.2);
      expect(model.locationLong, 106.8);
    });

    test('isOnTime returns true for present status', () {
      final model = AttendanceModel(
        id: '1',
        userId: 'user1',
        checkInTime: DateTime.now(),
        status: 'present',
      );

      expect(model.isOnTime, true);
      expect(model.isLate, false);
    });

    test('isLate returns true for late status', () {
      final model = AttendanceModel(
        id: '1',
        userId: 'user1',
        checkInTime: DateTime.now(),
        status: 'late',
      );

      expect(model.isOnTime, false);
      expect(model.isLate, true);
    });

    test('toJson converts model correctly', () {
      final model = AttendanceModel(
        id: '123',
        userId: 'user123',
        checkInTime: DateTime.parse('2024-01-15T08:00:00Z'),
        status: 'present',
      );

      final json = model.toJson();

      expect(json['id'], '123');
      expect(json['user_id'], 'user123');
      expect(json['status'], 'present');
    });
  });

  group('AttendanceSummary Tests', () {
    test('creates AttendanceSummary from JSON correctly', () {
      final json = {'status': 'present', 'count': 50};

      final summary = AttendanceSummary.fromJson(json);

      expect(summary.status, 'present');
      expect(summary.count, 50);
    });
  });

  group('ActivityModel Tests', () {
    test('creates ActivityModel from JSON correctly', () {
      final json = {
        'id': '1',
        'title': 'Meeting',
        'description': 'Team meeting',
        'group_id': 'group1',
        'team_id': 'team1',
        'sub_team_id': 'subteam1',
        'latitude': -6.2,
        'longitude': 106.8,
        'radius_meters': 100.0,
        'qr_image_url': 'qr123',
        'created_at': '2024-01-15T08:00:00Z',
      };

      final model = ActivityModel.fromJson(json);

      expect(model.id, '1');
      expect(model.title, 'Meeting');
      expect(model.description, 'Team meeting');
      expect(model.latitude, -6.2);
      expect(model.longitude, 106.8);
      expect(model.radius, 100.0);
    });

    test('toJson converts model correctly', () {
      final model = ActivityModel(
        id: '1',
        title: 'Meeting',
        description: 'Team meeting',
        latitude: -6.2,
        longitude: 106.8,
        radius: 100.0,
        createdAt: DateTime.now(),
      );

      final json = model.toJson();

      expect(json['id'], '1');
      expect(json['title'], 'Meeting');
      expect(json['latitude'], -6.2);
    });
  });

  group('LeaveRequestModel Tests', () {
    test('creates LeaveRequestModel from JSON correctly', () {
      final json = {
        'id': '1',
        'user_id': 'user1',
        'activity_id': 5,
        'type': 'sakit',
        'reason': 'Sakit flu',
        'attachment_url': 'https://example.com/file.jpg',
        'status': 'approved',
        'created_at': '2024-01-15T08:00:00Z',
      };

      final model = LeaveRequestModel.fromJson(json);

      expect(model.id, '1');
      expect(model.type, 'sakit');
      expect(model.status, 'approved');
      expect(model.isApproved, true);
      expect(model.isPending, false);
      expect(model.isRejected, false);
    });

    test('isPending returns true for pending status', () {
      final model = LeaveRequestModel(
        id: '1',
        userId: 'user1',
        activityId: 5,
        type: 'izin',
        reason: 'Izin',
        status: 'pending',
        createdAt: DateTime.now(),
      );

      expect(model.isPending, true);
      expect(model.isApproved, false);
      expect(model.isRejected, false);
    });

    test('isRejected returns true for rejected status', () {
      final model = LeaveRequestModel(
        id: '1',
        userId: 'user1',
        activityId: 5,
        type: 'izin',
        reason: 'Izin',
        status: 'rejected',
        createdAt: DateTime.now(),
      );

      expect(model.isRejected, true);
      expect(model.isPending, false);
      expect(model.isApproved, false);
    });
  });
}
