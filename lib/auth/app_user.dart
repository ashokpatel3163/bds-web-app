class AppUser {
  const AppUser({
    required this.email,
    this.role = 'admin',
    this.editEnabled = true,
    this.deleteEnabled = true,
  });

  final String email;
  final String role;
  final bool editEnabled;
  final bool deleteEnabled;

  bool get isSuperAdmin => role == 'superadmin';

  AppUser copyWith({
    String? email,
    String? role,
    bool? editEnabled,
    bool? deleteEnabled,
  }) {
    return AppUser(
      email: email ?? this.email,
      role: role ?? this.role,
      editEnabled: editEnabled ?? this.editEnabled,
      deleteEnabled: deleteEnabled ?? this.deleteEnabled,
    );
  }
}
