class AppUser {
  const AppUser({
    required this.email,
    this.role = 'admin',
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

  final String email;
  final String role;
  final bool loginAccess;
  final bool staffModuleAccess;
  final bool addClassAccess;
  final bool newAdmissionAccess;
  final bool teacherEditProfile;
  final bool studentEditProfile;
  final bool transportDeactivateMode;
  final bool editEnabled;
  final bool deleteEnabled;
  final bool showCollectedFees;
  final bool showDueAmount;

  bool get isSuperAdmin => role == 'superadmin';

  bool canWrite(String module) {
    if (isSuperAdmin) return true;
    return editEnabled;
  }

  bool canDelete(String module) {
    if (isSuperAdmin) return true;
    return deleteEnabled;
  }

  AppUser copyWith({
    String? email,
    String? role,
    bool? loginAccess,
    bool? staffModuleAccess,
    bool? addClassAccess,
    bool? newAdmissionAccess,
    bool? teacherEditProfile,
    bool? studentEditProfile,
    bool? transportDeactivateMode,
    bool? editEnabled,
    bool? deleteEnabled,
    bool? showCollectedFees,
    bool? showDueAmount,
  }) {
    return AppUser(
      email: email ?? this.email,
      role: role ?? this.role,
      loginAccess: loginAccess ?? this.loginAccess,
      staffModuleAccess: staffModuleAccess ?? this.staffModuleAccess,
      addClassAccess: addClassAccess ?? this.addClassAccess,
      newAdmissionAccess: newAdmissionAccess ?? this.newAdmissionAccess,
      teacherEditProfile: teacherEditProfile ?? this.teacherEditProfile,
      studentEditProfile: studentEditProfile ?? this.studentEditProfile,
      transportDeactivateMode:
          transportDeactivateMode ?? this.transportDeactivateMode,
      editEnabled: editEnabled ?? this.editEnabled,
      deleteEnabled: deleteEnabled ?? this.deleteEnabled,
      showCollectedFees: showCollectedFees ?? this.showCollectedFees,
      showDueAmount: showDueAmount ?? this.showDueAmount,
    );
  }
}
