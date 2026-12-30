import 'package:flutter/material.dart';

import '../../auth/user_credentials_repository.dart';

class PermissionsManagementPage extends StatefulWidget {
  const PermissionsManagementPage({super.key});

  @override
  State<PermissionsManagementPage> createState() =>
      _PermissionsManagementPageState();
}

class _PermissionsManagementPageState extends State<PermissionsManagementPage> {
  final _repo = UserCredentialsRepository();
  List<AdminRecord> _admins = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.getAdmins();
    if (mounted)
      setState(() {
        _admins = list;
        _loading = false;
      });
  }

  Future<void> _toggle(
    AdminRecord admin, {
    bool? edit,
    bool? delete,
    bool? showCollectedFees,
    bool? showDueAmount,
    bool? loginAccess,
    bool? staffModuleAccess,
    bool? addClassAccess,
    bool? newAdmissionAccess,
    bool? teacherEditProfile,
    bool? studentEditProfile,
    bool? transportDeactivateMode,
  }) async {
    final ok = await _repo.setAdminPermissions(
      email: admin.email,
      editEnabled: edit ?? admin.editEnabled,
      deleteEnabled: delete ?? admin.deleteEnabled,
      showCollectedFees: showCollectedFees ?? admin.showCollectedFees,
      showDueAmount: showDueAmount ?? admin.showDueAmount,
    );
    if (loginAccess != null) {
      await _repo.setAdminLoginAccess(email: admin.email, access: loginAccess);
    }
    if (staffModuleAccess != null) {
      await _repo.setAdminStaffModuleAccess(
        email: admin.email,
        access: staffModuleAccess,
      );
    }
    if (addClassAccess != null) {
      await _repo.setAdminAddClassAccess(
        email: admin.email,
        access: addClassAccess,
      );
    }
    if (newAdmissionAccess != null) {
      await _repo.setAdminNewAdmissionAccess(
        email: admin.email,
        access: newAdmissionAccess,
      );
    }
    if (teacherEditProfile != null) {
      await _repo.setAdminTeacherEditProfile(
        email: admin.email,
        access: teacherEditProfile,
      );
    }
    if (studentEditProfile != null) {
      await _repo.setAdminStudentEditProfile(
        email: admin.email,
        access: studentEditProfile,
      );
    }
    if (transportDeactivateMode != null) {
      await _repo.setAdminTransportDeactivateMode(
        email: admin.email,
        access: transportDeactivateMode,
      );
    }
    if (ok) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header (white theme)
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF1F3864,
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings_outlined,
                            color: Color(0xFF1F3864),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Permissions Management',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: const Color(0xFF0F172A),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Control Edit, Delete, and Dashboard fee-visibility permissions for Admin accounts.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_loading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_admins.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'No admin accounts found.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_admins.length, (i) {
                          final admin = _admins[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        admin.email,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (admin.fullName.isNotEmpty)
                                        Text(
                                          admin.fullName,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      const Text(
                                        'Login Access',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.loginAccess,
                                        onChanged: (v) =>
                                            _toggle(admin, loginAccess: v),
                                        activeColor: Colors.green.shade600,
                                        activeTrackColor: Colors.green.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Faculty & Staff Access',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.staffModuleAccess,
                                        onChanged: (v) => _toggle(
                                          admin,
                                          staffModuleAccess: v,
                                        ),
                                        activeColor: Colors.blue.shade600,
                                        activeTrackColor: Colors.blue.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Add Class Access',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.addClassAccess,
                                        onChanged: (v) =>
                                            _toggle(admin, addClassAccess: v),
                                        activeColor: Colors.teal.shade600,
                                        activeTrackColor: Colors.teal.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'New Admission Access',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.newAdmissionAccess,
                                        onChanged: (v) => _toggle(
                                          admin,
                                          newAdmissionAccess: v,
                                        ),
                                        activeColor: Colors.indigo.shade600,
                                        activeTrackColor:
                                            Colors.indigo.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Teacher Edit Profile',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.teacherEditProfile,
                                        onChanged: (v) => _toggle(
                                          admin,
                                          teacherEditProfile: v,
                                        ),
                                        activeColor: Colors.purple.shade600,
                                        activeTrackColor:
                                            Colors.purple.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Student Edit Profile',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.studentEditProfile,
                                        onChanged: (v) => _toggle(
                                          admin,
                                          studentEditProfile: v,
                                        ),
                                        activeColor: Colors.pink.shade600,
                                        activeTrackColor: Colors.pink.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Transport Deactivate Mode',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.transportDeactivateMode,
                                        onChanged: (v) => _toggle(
                                          admin,
                                          transportDeactivateMode: v,
                                        ),
                                        activeColor: Colors.orange.shade600,
                                        activeTrackColor:
                                            Colors.orange.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Edit Access',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.editEnabled,
                                        onChanged: (v) =>
                                            _toggle(admin, edit: v),
                                        activeColor: Colors.green.shade600,
                                        activeTrackColor: Colors.green.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Delete Access',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.deleteEnabled,
                                        onChanged: (v) =>
                                            _toggle(admin, delete: v),
                                        activeColor: Colors.red.shade600,
                                        activeTrackColor: Colors.red.shade50,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Show Collected Fees',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.showCollectedFees,
                                        onChanged: (v) => _toggle(
                                          admin,
                                          showCollectedFees: v,
                                        ),
                                        activeColor: Colors.green.shade600,
                                        activeTrackColor: Colors.green.shade100,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text(
                                        'Show Due Amount',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: admin.showDueAmount,
                                        onChanged: (v) =>
                                            _toggle(admin, showDueAmount: v),
                                        activeColor: Colors.orange.shade600,
                                        activeTrackColor: Colors.orange.shade50,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
