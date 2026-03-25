import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @monitorTitle.
  ///
  /// In en, this message translates to:
  /// **'Monitor'**
  String get monitorTitle;

  /// No description provided for @dataMaster.
  ///
  /// In en, this message translates to:
  /// **'DATA MASTER'**
  String get dataMaster;

  /// No description provided for @totalUser.
  ///
  /// In en, this message translates to:
  /// **'Total Users'**
  String get totalUser;

  /// No description provided for @totalUnit.
  ///
  /// In en, this message translates to:
  /// **'Total Units'**
  String get totalUnit;

  /// No description provided for @attendanceHealth.
  ///
  /// In en, this message translates to:
  /// **'ATTENDANCE HEALTH'**
  String get attendanceHealth;

  /// No description provided for @late.
  ///
  /// In en, this message translates to:
  /// **'Late Check-ins'**
  String get late;

  /// No description provided for @noShow.
  ///
  /// In en, this message translates to:
  /// **'No Show'**
  String get noShow;

  /// No description provided for @attendanceTrend.
  ///
  /// In en, this message translates to:
  /// **'ATTENDANCE TREND'**
  String get attendanceTrend;

  /// No description provided for @noTrendData.
  ///
  /// In en, this message translates to:
  /// **'No trend data available'**
  String get noTrendData;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @quickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick Access'**
  String get quickAccess;

  /// No description provided for @myAttendance.
  ///
  /// In en, this message translates to:
  /// **'My Attendance'**
  String get myAttendance;

  /// No description provided for @membersData.
  ///
  /// In en, this message translates to:
  /// **'Members Data'**
  String get membersData;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @tokens.
  ///
  /// In en, this message translates to:
  /// **'Tokens'**
  String get tokens;

  /// No description provided for @divisions.
  ///
  /// In en, this message translates to:
  /// **'Divisions'**
  String get divisions;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @activities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get activities;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent Activity'**
  String get recentActivity;

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'No recent activity'**
  String get noActivity;

  /// No description provided for @divisionAdded.
  ///
  /// In en, this message translates to:
  /// **'Division added successfully'**
  String get divisionAdded;

  /// No description provided for @failedToAddDivision.
  ///
  /// In en, this message translates to:
  /// **'Failed to add division'**
  String get failedToAddDivision;

  /// No description provided for @divisionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Division updated successfully'**
  String get divisionUpdated;

  /// No description provided for @failedToUpdateDivision.
  ///
  /// In en, this message translates to:
  /// **'Failed to update division'**
  String get failedToUpdateDivision;

  /// No description provided for @deleteConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {name}?'**
  String deleteConfirmation(String name);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @failedToDeleteDivision.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete division'**
  String get failedToDeleteDivision;

  /// No description provided for @editDivision.
  ///
  /// In en, this message translates to:
  /// **'Edit Division'**
  String get editDivision;

  /// No description provided for @newDivision.
  ///
  /// In en, this message translates to:
  /// **'New Division'**
  String get newDivision;

  /// No description provided for @divisionNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter division name'**
  String get divisionNameHint;

  /// No description provided for @manageDivisions.
  ///
  /// In en, this message translates to:
  /// **'Manage Divisions'**
  String get manageDivisions;

  /// No description provided for @addDivision.
  ///
  /// In en, this message translates to:
  /// **'Add Division'**
  String get addDivision;

  /// No description provided for @noDivisions.
  ///
  /// In en, this message translates to:
  /// **'No divisions found'**
  String get noDivisions;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @memberList.
  ///
  /// In en, this message translates to:
  /// **'Member List'**
  String get memberList;

  /// No description provided for @headOfDivision.
  ///
  /// In en, this message translates to:
  /// **'Head of Division'**
  String get headOfDivision;

  /// No description provided for @headOfTeam.
  ///
  /// In en, this message translates to:
  /// **'Head of Team'**
  String get headOfTeam;

  /// No description provided for @headOfSubTeam.
  ///
  /// In en, this message translates to:
  /// **'Head of Sub Team'**
  String get headOfSubTeam;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @noMembers.
  ///
  /// In en, this message translates to:
  /// **'No members found'**
  String get noMembers;

  /// No description provided for @organizationStructure.
  ///
  /// In en, this message translates to:
  /// **'Organization Structure'**
  String get organizationStructure;

  /// No description provided for @manageTeams.
  ///
  /// In en, this message translates to:
  /// **'Manage Teams & Sub-Teams'**
  String get manageTeams;

  /// No description provided for @inviteMembers.
  ///
  /// In en, this message translates to:
  /// **'Invite Members'**
  String get inviteMembers;

  /// No description provided for @createRegistrationToken.
  ///
  /// In en, this message translates to:
  /// **'Create registration token'**
  String get createRegistrationToken;

  /// No description provided for @tokenHistory.
  ///
  /// In en, this message translates to:
  /// **'Token History'**
  String get tokenHistory;

  /// No description provided for @viewTokenHistory.
  ///
  /// In en, this message translates to:
  /// **'View created tokens'**
  String get viewTokenHistory;

  /// No description provided for @manageActivities.
  ///
  /// In en, this message translates to:
  /// **'Manage Activities'**
  String get manageActivities;

  /// No description provided for @attendanceAndQr.
  ///
  /// In en, this message translates to:
  /// **'Attendance & QR Code'**
  String get attendanceAndQr;

  /// No description provided for @leaveApproval.
  ///
  /// In en, this message translates to:
  /// **'Leave Approval'**
  String get leaveApproval;

  /// No description provided for @leaveAndSick.
  ///
  /// In en, this message translates to:
  /// **'Leave & Sick'**
  String get leaveAndSick;

  /// No description provided for @scanQrForAttendance.
  ///
  /// In en, this message translates to:
  /// **'Scan QR for attendance'**
  String get scanQrForAttendance;

  /// No description provided for @downloadProfileAndFilter.
  ///
  /// In en, this message translates to:
  /// **'Download profile & filter unit staff'**
  String get downloadProfileAndFilter;

  /// No description provided for @noActivitiesCreated.
  ///
  /// In en, this message translates to:
  /// **'No activities created yet.'**
  String get noActivitiesCreated;

  /// No description provided for @memberDataReport.
  ///
  /// In en, this message translates to:
  /// **'Member Data Report'**
  String get memberDataReport;

  /// No description provided for @downloadExcel.
  ///
  /// In en, this message translates to:
  /// **'Download Excel'**
  String get downloadExcel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'CLOSE'**
  String get close;

  /// No description provided for @attendanceSuccess.
  ///
  /// In en, this message translates to:
  /// **'Attendance Successful!'**
  String get attendanceSuccess;

  /// No description provided for @noActiveActivities.
  ///
  /// In en, this message translates to:
  /// **'No active activities.'**
  String get noActiveActivities;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Data synchronization failed.'**
  String get syncFailed;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'copied!'**
  String get copied;

  /// No description provided for @unitMembers.
  ///
  /// In en, this message translates to:
  /// **'Unit Members'**
  String get unitMembers;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No history yet.'**
  String get noHistory;

  /// No description provided for @management.
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get management;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
