import 'dart:convert';

import 'app_user.dart';
import 'password_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages Super Admin and Admin user credentials and permissions.
/// Super Admin can create, view, and delete Admin accounts, and control
/// Edit/Delete permissions for each admin.
/// Admins and their permissions are persisted in shared_preferences so they
/// survive across repository instances and app restarts.
class UserCredentialsRepository {
  UserCredentialsRepository();

  static const String _superAdminEmail = 'superadmin@bds.com';
  static const String _superAdminPasswordHash =
      '0eeaa9fdda267f5bf6f0b4fe2fabb4133c1b8689d02832052fb90d129ea3093f'; // SuperAdmin123

  static const String _adminEmail = 'admin@bds.com';
  static const String _adminPasswordHash =
      '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9'; // admin123

  static const String _kAdminsKey = 'bds_admins';

  Future<SharedPreferences> _getPrefs() => SharedPreferences.getInstance();

  Future<Map<String, dynamic>> _loadAdminsRaw() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_kAdminsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAdminsRaw(Map<String, dynamic> admins) async {
    final prefs = await _getPrefs();
    await prefs.setString(_kAdminsKey, jsonEncode(admins));
  }

  Future<void> _ensureDefaults() async {
    final admins = await _loadAdminsRaw();
    bool changed = false;
    if (!admins.containsKey(_superAdminEmail)) {
      admins[_superAdminEmail] = {
        'email': _superAdminEmail,
        'passwordHash': _superAdminPasswordHash,
        'role': 'superadmin',
        'loginAccess': true,
        'staffModuleAccess': true,
        'addClassAccess': true,
        'newAdmissionAccess': true,
        'teacherEditProfile': true,
        'studentEditProfile': true,
        'transportDeactivateMode': true,
        'editEnabled': true,
        'deleteEnabled': true,
        'showCollectedFees': true,
        'showDueAmount': true,
      };
      changed = true;
    }
    if (!admins.containsKey(_adminEmail)) {
      admins[_adminEmail] = {
        'email': _adminEmail,
        'passwordHash': _adminPasswordHash,
        'role': 'admin',
        'loginAccess': true,
        'staffModuleAccess': true,
        'addClassAccess': true,
        'newAdmissionAccess': true,
        'teacherEditProfile': true,
        'studentEditProfile': true,
        'transportDeactivateMode': true,
        'editEnabled': true,
        'deleteEnabled': true,
        'showCollectedFees': true,
        'showDueAmount': true,
      };
      changed = true;
    }
    if (changed) await _saveAdminsRaw(admins);
  }

  Future<AppUser?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    final computed = sha256Hex(password);

    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return null;
    final storedHash = record['passwordHash'] as String?;
    if (storedHash == null) return null;
    if (computed.toLowerCase() != storedHash.toLowerCase()) return null;
    final role = record['role'] as String? ?? 'admin';
    final loginAccess = record['loginAccess'] as bool? ?? true;
    final staffModuleAccess = record['staffModuleAccess'] as bool? ?? true;
    final addClassAccess = record['addClassAccess'] as bool? ?? true;
    final newAdmissionAccess = record['newAdmissionAccess'] as bool? ?? true;
    final teacherEditProfile = record['teacherEditProfile'] as bool? ?? true;
    final studentEditProfile = record['studentEditProfile'] as bool? ?? true;
    final transportDeactivateMode =
        record['transportDeactivateMode'] as bool? ?? true;
    if (!loginAccess && role != 'superadmin') return null;
    final editEnabled = record['editEnabled'] as bool? ?? true;
    final deleteEnabled = record['deleteEnabled'] as bool? ?? true;
    final showCollectedFees = record['showCollectedFees'] as bool? ?? true;
    final showDueAmount = record['showDueAmount'] as bool? ?? true;
    return AppUser(
      email: emailLower,
      role: role,
      loginAccess: loginAccess,
      staffModuleAccess: staffModuleAccess,
      addClassAccess: addClassAccess,
      newAdmissionAccess: newAdmissionAccess,
      teacherEditProfile: teacherEditProfile,
      studentEditProfile: studentEditProfile,
      transportDeactivateMode: transportDeactivateMode,
      editEnabled: editEnabled,
      deleteEnabled: deleteEnabled,
      showCollectedFees: showCollectedFees,
      showDueAmount: showDueAmount,
    );
  }

  List<AdminRecord> getAdminsSync() {
    return [];
  }

  Future<List<AdminRecord>> getAdmins() async {
    await _ensureDefaults();
    final admins = await _loadAdminsRaw();
    return admins.entries
        .where((e) => (e.value['role'] as String?) == 'admin')
        .map(
          (e) => AdminRecord(
            email: e.key,
            passwordHash: e.value['passwordHash'] as String? ?? '',
            role: e.value['role'] as String? ?? 'admin',
            fullName: e.value['fullName'] as String? ?? '',
            loginAccess: e.value['loginAccess'] as bool? ?? true,
            staffModuleAccess: e.value['staffModuleAccess'] as bool? ?? true,
            addClassAccess: e.value['addClassAccess'] as bool? ?? true,
            newAdmissionAccess: e.value['newAdmissionAccess'] as bool? ?? true,
            teacherEditProfile: e.value['teacherEditProfile'] as bool? ?? true,
            studentEditProfile: e.value['studentEditProfile'] as bool? ?? true,
            transportDeactivateMode:
                e.value['transportDeactivateMode'] as bool? ?? true,
            editEnabled: e.value['editEnabled'] as bool? ?? true,
            deleteEnabled: e.value['deleteEnabled'] as bool? ?? true,
            showCollectedFees: e.value['showCollectedFees'] as bool? ?? true,
            showDueAmount: e.value['showDueAmount'] as bool? ?? true,
          ),
        )
        .toList()
      ..sort((a, b) => a.email.compareTo(b.email));
  }

  Future<bool> createAdmin({
    required String email,
    required String password,
    String fullName = '',
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    final admins = await _loadAdminsRaw();
    if (admins.containsKey(emailLower)) return false;
    admins[emailLower] = {
      'email': emailLower,
      'passwordHash': sha256Hex(password),
      'role': 'admin',
      'fullName': fullName,
      'loginAccess': true,
      'staffModuleAccess': true,
      'addClassAccess': true,
      'newAdmissionAccess': true,
      'teacherEditProfile': true,
      'studentEditProfile': true,
      'transportDeactivateMode': true,
      'editEnabled': true,
      'deleteEnabled': true,
      'showCollectedFees': true,
      'showDueAmount': true,
    };
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> deleteAdmin(String email) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    if (emailLower == _adminEmail) return false;
    final admins = await _loadAdminsRaw();
    if (!admins.containsKey(emailLower)) return false;
    admins.remove(emailLower);
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> resetAdminPassword({
    required String email,
    required String newPassword,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['passwordHash'] = sha256Hex(newPassword);
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminPermissions({
    required String email,
    required bool editEnabled,
    required bool deleteEnabled,
    required bool showCollectedFees,
    required bool showDueAmount,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    record['editEnabled'] = editEnabled;
    record['deleteEnabled'] = deleteEnabled;
    record['showCollectedFees'] = showCollectedFees;
    record['showDueAmount'] = showDueAmount;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminLoginAccess({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['loginAccess'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminStaffModuleAccess({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['staffModuleAccess'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminAddClassAccess({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['addClassAccess'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminNewAdmissionAccess({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['newAdmissionAccess'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminTeacherEditProfile({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['teacherEditProfile'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminStudentEditProfile({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['studentEditProfile'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  Future<bool> setAdminTransportDeactivateMode({
    required String email,
    required bool access,
  }) async {
    await _ensureDefaults();
    final emailLower = email.trim().toLowerCase();
    if (emailLower == _superAdminEmail) return false;
    final admins = await _loadAdminsRaw();
    final record = admins[emailLower];
    if (record == null) return false;
    if ((record['role'] as String?) != 'admin') return false;
    record['transportDeactivateMode'] = access;
    await _saveAdminsRaw(admins);
    return true;
  }

  bool isSuperAdmin(String email) {
    return email.trim().toLowerCase() == _superAdminEmail;
  }
}

class AdminRecord {
  AdminRecord({
    required this.email,
    required this.passwordHash,
    required this.role,
    this.fullName = '',
    this.loginAccess = true,
    this.staffModuleAccess = true,
    this.addClassAccess = true,
    this.newAdmissionAccess = true,
    this.teacherEditProfile = true,
    this.studentEditProfile = true,
    this.transportDeactivateMode = true,
    this.editEnabled = true,
    this.deleteEnabled = true,
    this.showCollectedFees = true,
    this.showDueAmount = true,
  });

  String email;
  String passwordHash;
  String role;
  String fullName;
  bool loginAccess;
  bool staffModuleAccess;
  bool addClassAccess;
  bool newAdmissionAccess;
  bool teacherEditProfile;
  bool studentEditProfile;
  bool transportDeactivateMode;
  bool editEnabled;
  bool deleteEnabled;
  bool showCollectedFees;
  bool showDueAmount;
}
