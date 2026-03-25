// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get monitorTitle => 'Monitor';

  @override
  String get dataMaster => 'DATA MASTER';

  @override
  String get totalUser => 'Total Users';

  @override
  String get totalUnit => 'Total Units';

  @override
  String get attendanceHealth => 'ATTENDANCE HEALTH';

  @override
  String get late => 'Late Check-ins';

  @override
  String get noShow => 'No Show';

  @override
  String get attendanceTrend => 'ATTENDANCE TREND';

  @override
  String get noTrendData => 'No trend data available';

  @override
  String get welcome => 'Welcome';

  @override
  String get quickAccess => 'Quick Access';

  @override
  String get myAttendance => 'My Attendance';

  @override
  String get membersData => 'Members Data';

  @override
  String get users => 'Users';

  @override
  String get tokens => 'Tokens';

  @override
  String get divisions => 'Divisions';

  @override
  String get reports => 'Reports';

  @override
  String get activities => 'Activities';

  @override
  String get permissions => 'Permissions';

  @override
  String get recentActivity => 'Recent Activity';

  @override
  String get noActivity => 'No recent activity';

  @override
  String get divisionAdded => 'Division added successfully';

  @override
  String get failedToAddDivision => 'Failed to add division';

  @override
  String get divisionUpdated => 'Division updated successfully';

  @override
  String get failedToUpdateDivision => 'Failed to update division';

  @override
  String deleteConfirmation(String name) {
    return 'Are you sure you want to delete $name?';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get failedToDeleteDivision => 'Failed to delete division';

  @override
  String get editDivision => 'Edit Division';

  @override
  String get newDivision => 'New Division';

  @override
  String get divisionNameHint => 'Enter division name';

  @override
  String get manageDivisions => 'Manage Divisions';

  @override
  String get addDivision => 'Add Division';

  @override
  String get noDivisions => 'No divisions found';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get memberList => 'Member List';

  @override
  String get headOfDivision => 'Head of Division';

  @override
  String get headOfTeam => 'Head of Team';

  @override
  String get headOfSubTeam => 'Head of Sub Team';

  @override
  String get staff => 'Staff';

  @override
  String get noMembers => 'No members found';

  @override
  String get organizationStructure => 'Organization Structure';

  @override
  String get manageTeams => 'Manage Teams & Sub-Teams';

  @override
  String get inviteMembers => 'Invite Members';

  @override
  String get createRegistrationToken => 'Create registration token';

  @override
  String get tokenHistory => 'Token History';

  @override
  String get viewTokenHistory => 'View created tokens';

  @override
  String get manageActivities => 'Manage Activities';

  @override
  String get attendanceAndQr => 'Attendance & QR Code';

  @override
  String get leaveApproval => 'Leave Approval';

  @override
  String get leaveAndSick => 'Leave & Sick';

  @override
  String get scanQrForAttendance => 'Scan QR for attendance';

  @override
  String get downloadProfileAndFilter => 'Download profile & filter unit staff';

  @override
  String get noActivitiesCreated => 'No activities created yet.';

  @override
  String get memberDataReport => 'Member Data Report';

  @override
  String get downloadExcel => 'Download Excel';

  @override
  String get close => 'CLOSE';

  @override
  String get attendanceSuccess => 'Attendance Successful!';

  @override
  String get noActiveActivities => 'No active activities.';

  @override
  String get syncFailed => 'Data synchronization failed.';

  @override
  String get copied => 'copied!';

  @override
  String get unitMembers => 'Unit Members';

  @override
  String get noHistory => 'No history yet.';

  @override
  String get management => 'Management';

  @override
  String get members => 'Members';
}
