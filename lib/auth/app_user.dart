class AppUser {
  const AppUser({
    required this.email,
    this.role = 'admin',
    this.editEnabled = true,
    this.deleteEnabled = true,
    this.showCollectedFees = true,
    this.showDueAmount = true,
  });

  final String email;
  final String role;
  final bool editEnabled;
  final bool deleteEnabled;
  final bool showCollectedFees;
  final bool showDueAmount;

  bool get isSuperAdmin => role == 'superadmin';

  AppUser copyWith({
    String? email,
    String? role,
    bool? editEnabled,
    bool? deleteEnabled,
    bool? showCollectedFees,
    bool? showDueAmount,
  }) {
    return AppUser(
      email: email ?? this.email,
      role: role ?? this.role,
      editEnabled: editEnabled ?? this.editEnabled,
      deleteEnabled: deleteEnabled ?? this.deleteEnabled,
      showCollectedFees: showCollectedFees ?? this.showCollectedFees,
      showDueAmount: showDueAmount ?? this.showDueAmount,
    );
  }
}
