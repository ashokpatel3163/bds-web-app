import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/app_user.dart';
import '../auth/login_page.dart';
import '../auth/user_credentials_repository.dart';
import '../screens/shell/dashboard_shell.dart';
import 'theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  static const _kSessionEmail = 'session_email';
  static const _kSessionRole = 'session_role';

  AppUser? _user;
  var _restoring = true;
  Timer? _sessionCheckTimer;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  @override
  void dispose() {
    _sessionCheckTimer?.cancel();
    super.dispose();
  }

  void _startSessionCheck() {
    _sessionCheckTimer?.cancel();
    _sessionCheckTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _verifySession(),
    );
  }

  Future<void> _verifySession() async {
    if (!mounted || _user == null) return;
    if (_user!.role == 'superadmin') return;
    final repo = UserCredentialsRepository();
    final admins = await repo.getAdmins();
    final record = admins.where((a) => a.email == _user!.email).firstOrNull;
    if (record == null || !record.loginAccess) {
      await _clearSession();
      if (!mounted) return;
      setState(() => _user = null);
      _sessionCheckTimer?.cancel();
    }
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_kSessionEmail);
    final role = prefs.getString(_kSessionRole) ?? 'admin';

    if (!mounted) return;

    if (email != null && email.isNotEmpty) {
      final repo = UserCredentialsRepository();
      final admins = await repo.getAdmins();
      final record = admins.where((a) => a.email == email).firstOrNull;
      final loginAccess = record?.loginAccess ?? true;
      if (!loginAccess && role != 'superadmin') {
        await _clearSession();
        setState(() => _restoring = false);
        return;
      }
      final staffModuleAccess = record?.staffModuleAccess ?? true;
      final addClassAccess = record?.addClassAccess ?? true;
      final newAdmissionAccess = record?.newAdmissionAccess ?? true;
      final teacherEditProfile = record?.teacherEditProfile ?? true;
      final studentEditProfile = record?.studentEditProfile ?? true;
      final transportDeactivateMode = record?.transportDeactivateMode ?? true;
      final editEnabled = record?.editEnabled ?? true;
      final deleteEnabled = record?.deleteEnabled ?? true;
      final showCollectedFees = record?.showCollectedFees ?? true;
      final showDueAmount = record?.showDueAmount ?? true;
      setState(() {
        _user = AppUser(
          email: email,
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
        _restoring = false;
      });
      _startSessionCheck();
      return;
    }

    setState(() => _restoring = false);
  }

  Future<void> _saveSession(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionEmail, user.email);
    await prefs.setString(_kSessionRole, user.role);
    await prefs.setBool('session_edit_enabled', user.editEnabled);
    await prefs.setBool('session_delete_enabled', user.deleteEnabled);
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionEmail);
  }

  @override
  Widget build(BuildContext context) {
    final home = _restoring
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : (_user == null
              ? LoginPage(
                  onSignedIn: (u) async {
                    await _saveSession(u);
                    if (!mounted) return;
                    setState(() => _user = u);
                    _startSessionCheck();
                  },
                )
              : DashboardShell(
                  user: _user!,
                  onLogout: () async {
                    _sessionCheckTimer?.cancel();
                    await _clearSession();
                    if (!mounted) return;
                    setState(() => _user = null);
                  },
                ));

    return MaterialApp(
      title: 'BDS School Management',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: home,
    );
  }
}
