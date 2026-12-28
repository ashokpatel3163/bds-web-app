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
    if (mounted) setState(() {
      _admins = list;
      _loading = false;
    });
  }

  Future<void> _toggle(AdminRecord admin,
      {bool? edit, bool? delete, bool? showCollectedFees, bool? showDueAmount}) async {
    final ok = await _repo.setAdminPermissions(
      email: admin.email,
      editEnabled: edit ?? admin.editEnabled,
      deleteEnabled: delete ?? admin.deleteEnabled,
      showCollectedFees: showCollectedFees ?? admin.showCollectedFees,
      showDueAmount: showDueAmount ?? admin.showDueAmount,
    );
    if (ok) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              color: const Color(0xFF1F3864),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.admin_panel_settings_outlined,
                          color: Colors.white, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Permissions Management',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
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
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _admins.isEmpty
                      ? const Center(
                          child: Text('No admin accounts found.',
                              style: TextStyle(color: Colors.grey)),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(20),
                          child: ListView.builder(
                            itemCount: _admins.length,
                            itemBuilder: (context, i) {
                              final admin = _admins[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(admin.email,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15)),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          const Text('Edit Access',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w600)),
                                          const Spacer(),
                                          Switch(
                                            value: admin.editEnabled,
                                            onChanged: (v) => _toggle(
                                                admin, edit: v),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          const Text('Delete Access',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w600)),
                                          const Spacer(),
                                          Switch(
                                            value: admin.deleteEnabled,
                                            onChanged: (v) => _toggle(
                                                admin, delete: v),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          const Text('Show Collected Fees',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w600)),
                                          const Spacer(),
                                          Switch(
                                            value: admin.showCollectedFees,
                                            onChanged: (v) => _toggle(
                                                admin,
                                                showCollectedFees: v),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          const Text('Show Due Amount',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w600)),
                                          const Spacer(),
                                          Switch(
                                            value: admin.showDueAmount,
                                            onChanged: (v) => _toggle(
                                                admin, showDueAmount: v),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
