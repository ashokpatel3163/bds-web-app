import 'package:flutter/material.dart';

import '../../auth/user_credentials_repository.dart';

class CreateAdminPage extends StatefulWidget {
  const CreateAdminPage({super.key});

  @override
  State<CreateAdminPage> createState() => _CreateAdminPageState();
}

class _CreateAdminPageState extends State<CreateAdminPage> {
  final _repo = UserCredentialsRepository();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  var _busy = false;
  String? _message;
  bool _isError = false;
  List<AdminRecord> _admins = [];
  bool _adminsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAdmins();
  }

  Future<void> _loadAdmins() async {
    final list = await _repo.getAdmins();
    if (mounted) setState(() {
      _admins = list;
      _adminsLoaded = true;
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _createAdmin() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _message = 'Please enter both email and password.';
        _isError = true;
      });
      return;
    }
    if (!email.contains('@')) {
      setState(() {
        _message = 'Please enter a valid email address.';
        _isError = true;
      });
      return;
    }
    if (password.length < 6) {
      setState(() {
        _message = 'Password must be at least 6 characters.';
        _isError = true;
      });
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });

    final ok = await _repo.createAdmin(email: email, password: password);

    setState(() => _busy = false);
    if (ok) {
      _emailCtrl.clear();
      _passwordCtrl.clear();
      await _loadAdmins();
      setState(() {
        _message = 'Admin account created successfully.';
        _isError = false;
      });
    } else {
      setState(() {
        _message = 'An admin with this email already exists.';
        _isError = true;
      });
    }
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
                          'Create Admin',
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
                    'Create and manage administrator accounts for the school management system.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 0,
                      color: Colors.grey.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Create New Admin Account',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _emailCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Email Address',
                                hintText: 'admin@bds.com',
                                prefixIcon: Icon(Icons.email_outlined),
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                                hintText: '••••••••',
                                prefixIcon: Icon(Icons.lock_outlined),
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              obscureText: true,
                            ),
                            const SizedBox(height: 20),
                            if (_message != null)
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _isError
                                      ? Colors.red.shade50
                                      : Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _isError
                                        ? Colors.red.shade200
                                        : Colors.green.shade200,
                                  ),
                                ),
                                child: Text(
                                  _message!,
                                  style: TextStyle(
                                    color: _isError
                                        ? Colors.red.shade800
                                        : Colors.green.shade800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            if (_message != null) const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: FilledButton(
                                onPressed: _busy ? null : _createAdmin,
                                style: FilledButton.styleFrom(
                                  backgroundColor: cs.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: _busy
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Create Admin Account',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        )),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Registered Admin Accounts',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: cs.primary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${_admins.length} admin(s)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: _admins.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No admin accounts found.',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _admins.length,
                                    itemBuilder: (context, i) {
                                      final admin = _admins[i];
                                      return Card(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        child: ListTile(
                                          leading: const CircleAvatar(
                                            child: Icon(Icons.person,
                                                size: 18),
                                          ),
                                          title: Text(admin.email,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700)),
                                          subtitle: const Text('Role: Admin',
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey)),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons
                                                    .lock_reset_outlined,
                                                    size: 18),
                                                tooltip: 'Reset Password',
                                                onPressed: () =>
                                                    _resetPassword(admin),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons
                                                    .delete_outline,
                                                    size: 18,
                                                    color: Colors.red),
                                                tooltip: 'Delete Admin',
                                                onPressed: () =>
                                                    _deleteAdmin(admin.email),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resetPassword(dynamic admin) async {
    final newPassword = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          title: const Text('Reset Password'),
          content: TextField(
            controller: ctrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'New Password',
              hintText: '••••••••',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
    if (newPassword == null || newPassword.isEmpty) return;
    if (newPassword.length < 6) {
      setState(() {
        _message = 'Password must be at least 6 characters.';
        _isError = true;
      });
      return;
    }
    final ok = await _repo.resetAdminPassword(
      email: admin.email,
      newPassword: newPassword,
    );
    await _loadAdmins();
    setState(() {
      _message = ok
          ? 'Password reset successfully for ${admin.email}.'
          : 'Failed to reset password.';
      _isError = !ok;
    });
  }

  Future<void> _deleteAdmin(String email) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Admin?'),
        content: Text('Remove admin account "$email"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
          ),
        ],
      ),
    );
    if (ok == true) {
      final success = await _repo.deleteAdmin(email);
      await _loadAdmins();
      setState(() {
        _message = success
            ? 'Admin account deleted successfully.'
            : 'Failed to delete admin account.';
        _isError = !success;
      });
    }
  }
}
