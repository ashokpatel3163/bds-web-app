import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../staff/staff_repository.dart';
import '../common/roster_toolbar_helpers.dart'
    show rosterSearchButton, rosterSearchField, rosterToolbarHeightFor;
import '../common/school_roster_listing.dart';
import '../students/widgets/filter_dropdown.dart';

/// Transport directory with the same UI as Classes & Setup.
class TransportDirectoryPage extends StatefulWidget {
  const TransportDirectoryPage({
    super.key,
    required this.repo,
    required this.onViewTransport,
  });

  final StaffRepository repo;
  final ValueChanged<StaffMember> onViewTransport;

  @override
  State<TransportDirectoryPage> createState() => _TransportDirectoryPageState();
}

class _TransportDirectoryPageState extends State<TransportDirectoryPage> {
  final _searchController = TextEditingController();
  String _appliedQuery = '';
  String _statusFilter = 'All statuses';
  String _roleFilter = 'All roles';
  int _pageIndex = 0;
  int _pageSize = 10;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StaffMember> _filterAndSort(List<StaffMember> all) {
    final q = _appliedQuery.toLowerCase();
    var list = all.where((t) {
      final byStatus = _statusFilter == 'All statuses'
          ? true
          : _statusFilter == 'Active'
          ? t.isActive
          : !t.isActive;
      final byRole = _roleFilter == 'All roles' || t.role.label == _roleFilter;
      final bySearch = q.isEmpty
          ? true
          : [
              t.id,
              t.employeeId,
              t.fullName,
              t.email,
              t.phone,
              t.department,
              t.designation,
              t.role.label,
              t.address,
            ].join(' ').toLowerCase().contains(q);
      return byStatus && byRole && bySearch;
    }).toList();

    list.sort((a, b) {
      final ta = a.joinedOn ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.joinedOn ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return list;
  }

  Future<void> _confirmDelete(BuildContext context, StaffMember t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete transport record?'),
        content: Text('Remove ${t.fullName} (${t.employeeId})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await widget.repo.setStaffActive(t.id, false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transport record removed.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _openEditor({
    required BuildContext context,
    required StaffRepository repo,
    StaffMember? existing,
  }) async {
    await showDialog<bool>(
      context: context,
      builder: (ctx) => _TransportEditorDialog(repo: repo, existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<List<StaffMember>>(
      stream: widget.repo.watchStaff(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final all = snap.data!;
        final filtered = _filterAndSort(all);
        final total = filtered.length;
        final totalPages = total == 0
            ? 1
            : ((total + _pageSize - 1) / _pageSize).ceil();
        final pageIdx = total == 0 ? 0 : _pageIndex.clamp(0, totalPages - 1);
        final start = pageIdx * _pageSize;
        final pageRows = filtered.skip(start).take(_pageSize).toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  final narrow = c.maxWidth < 760;
                  final th = rosterToolbarHeightFor(context);
                  final searchField = rosterSearchField(
                    toolbarHeight: th,
                    controller: _searchController,
                    hintText: 'Search transport name, ID, phone…',
                    onSubmitted: (_) => setState(() {
                      _appliedQuery = _searchController.text.trim();
                      _pageIndex = 0;
                    }),
                  );
                  final searchBtn = rosterSearchButton(
                    toolbarHeight: th,
                    onPressed: () => setState(() {
                      _appliedQuery = _searchController.text.trim();
                      _pageIndex = 0;
                    }),
                  );
                  final statusDd = SizedBox(
                    width: narrow ? 148 : 152,
                    child: FilterDropdown(
                      toolbarDense: true,
                      toolbarHeight: th,
                      label: 'Status',
                      value: _statusFilter,
                      options: const ['All statuses', 'Active', 'Inactive'],
                      onChanged: (v) => setState(() {
                        _statusFilter = v;
                        _pageIndex = 0;
                      }),
                    ),
                  );
                  final roleDd = SizedBox(
                    width: narrow ? 152 : 156,
                    child: FilterDropdown(
                      toolbarDense: true,
                      toolbarHeight: th,
                      label: 'Role',
                      value: _roleFilter,
                      options: const [
                        'All roles',
                        'Driver',
                        'Support',
                        'Admin',
                      ],
                      onChanged: (v) => setState(() {
                        _roleFilter = v;
                        _pageIndex = 0;
                      }),
                    ),
                  );
                  final addBtn = FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: narrow ? 12 : 16,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => _openEditor(
                      context: context,
                      repo: widget.repo,
                      existing: null,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add transport'),
                  );

                  if (narrow) {
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        statusDd,
                        roleDd,
                        SizedBox(width: 260, child: searchField),
                        searchBtn,
                        addBtn,
                      ],
                    );
                  }

                  return SizedBox(
                    height: th,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        statusDd,
                        const SizedBox(width: 10),
                        roleDd,
                        const Spacer(),
                        Expanded(flex: 2, child: searchField),
                        const SizedBox(width: 10),
                        searchBtn,
                        const SizedBox(width: 10),
                        addBtn,
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final tableW = math.max(c.maxWidth, 1100.0);
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: tableW,
                        height: c.maxHeight,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              SchoolTableHeaderRow(
                                cells: [
                                  _hCell('Transport', flex: 3),
                                  _hCell('ID', flex: 2),
                                  _hCell('Contact', flex: 3),
                                  _hCell('Department', flex: 2),
                                  _hCell('Role', flex: 2),
                                  _hCell('Status', flex: 2),
                                  SizedBox(
                                    width: 132,
                                    child: _hText('Actions'),
                                  ),
                                ],
                              ),
                              Expanded(
                                child: pageRows.isEmpty
                                    ? Center(
                                        child: Text(
                                          all.isEmpty
                                              ? 'No transport records yet. Add one before assigning.'
                                              : 'No transport records match your filters.',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: theme.hintColor,
                                              ),
                                        ),
                                      )
                                    : ListView.separated(
                                        itemCount: pageRows.length,
                                        separatorBuilder: (_, __) => Divider(
                                          height: 1,
                                          color: Colors.grey.shade200,
                                        ),
                                        itemBuilder: (context, i) {
                                          final t = pageRows[i];
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  flex: 3,
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        t.fullName.isEmpty
                                                            ? 'Unknown'
                                                            : t.fullName,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      if (t
                                                          .designation
                                                          .isNotEmpty)
                                                        Text(
                                                          t.designation,
                                                          style: TextStyle(
                                                            color: Colors
                                                                .grey
                                                                .shade600,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                    t.employeeId.isEmpty
                                                        ? '—'
                                                        : t.employeeId,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 3,
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      if (t.phone.isNotEmpty)
                                                        Text(
                                                          t.phone,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 13,
                                                              ),
                                                        ),
                                                      if (t.email.isNotEmpty)
                                                        Text(
                                                          t.email,
                                                          style: TextStyle(
                                                            color: Colors
                                                                .grey
                                                                .shade600,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      if (t.phone.isEmpty &&
                                                          t.email.isEmpty)
                                                        const Text('—'),
                                                    ],
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                    t.department.isEmpty
                                                        ? '—'
                                                        : t.department,
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(t.role.label),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                    t.isActive
                                                        ? 'Active'
                                                        : 'Inactive',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: t.isActive
                                                          ? const Color(
                                                              0xFF15803D,
                                                            )
                                                          : Colors
                                                                .grey
                                                                .shade600,
                                                    ),
                                                  ),
                                                ),
                                                SizedBox(
                                                  width: 132,
                                                  child: Row(
                                                    children: [
                                                      Expanded(
                                                        child: FilledButton(
                                                          onPressed: () =>
                                                              _openEditor(
                                                                context:
                                                                    context,
                                                                repo:
                                                                    widget.repo,
                                                                existing: t,
                                                              ),
                                                          style: FilledButton.styleFrom(
                                                            backgroundColor:
                                                                const Color(
                                                                  0xFF16A34A,
                                                                ),
                                                            foregroundColor:
                                                                Colors.white,
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      10,
                                                                  vertical: 8,
                                                                ),
                                                            minimumSize:
                                                                const Size(
                                                                  0,
                                                                  32,
                                                                ),
                                                            shape: RoundedRectangleBorder(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    8,
                                                                  ),
                                                            ),
                                                            elevation: 0,
                                                          ),
                                                          child: const Text(
                                                            'Edit',
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      IconButton(
                                                        tooltip: 'Delete',
                                                        onPressed: () =>
                                                            _confirmDelete(
                                                              context,
                                                              t,
                                                            ),
                                                        icon: Icon(
                                                          Icons.delete_outline,
                                                          color: Colors
                                                              .red
                                                              .shade400,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SchoolPaginationBar(
                totalItems: total,
                pageIndex: pageIdx,
                pageSize: _pageSize,
                itemLabel: 'transport records',
                onPageChanged: (p) => setState(() => _pageIndex = p),
                onPageSizeChanged: (n) => setState(() {
                  _pageSize = n;
                  _pageIndex = 0;
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _hCell(String t, {required int flex}) {
    return Expanded(flex: flex, child: _hText(t));
  }

  static Widget _hText(String t) {
    return Text(
      t.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
        color: Colors.grey.shade700,
      ),
    );
  }
}

class _TransportEditorDialog extends StatefulWidget {
  const _TransportEditorDialog({required this.repo, this.existing});

  final StaffRepository repo;
  final StaffMember? existing;

  @override
  State<_TransportEditorDialog> createState() => _TransportEditorDialogState();
}

class _TransportEditorDialogState extends State<_TransportEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _department;
  late final TextEditingController _designation;
  String _role = 'Driver';
  bool _active = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.fullName ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _department = TextEditingController(text: e?.department ?? '');
    _designation = TextEditingController(text: e?.designation ?? '');
    _role = e?.role.label ?? 'Driver';
    _active = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _department.dispose();
    _designation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = widget.repo;
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty || phone.isEmpty) return;
    final e = widget.existing;
    try {
      if (e == null) {
        final draft = StaffDraft(
          fullName: name,
          email: _email.text.trim(),
          phone: phone,
          department: _department.text.trim(),
          designation: _designation.text.trim(),
          role: StaffRole.driver,
          isActive: _active,
          joinedOn: DateTime.now(),
          address: '',
          guardianName: '',
          guardianPhone: '',
          emergencyContactName: '',
          emergencyContactPhone: '',
          qualification: '',
          notes: '',
        );
        await repo.addStaff(draft);
      } else {
        final draft = StaffDraft(
          fullName: name,
          email: _email.text.trim(),
          phone: phone,
          department: _department.text.trim(),
          designation: _designation.text.trim(),
          role: _role == 'Driver' ? StaffRole.driver : StaffRole.support,
          isActive: _active,
          joinedOn: e.joinedOn,
          address: e.address,
          guardianName: e.guardianName,
          guardianPhone: e.guardianPhone,
          emergencyContactName: e.emergencyContactName,
          emergencyContactPhone: e.emergencyContactPhone,
          qualification: e.qualification,
          notes: e.notes,
        );
        await repo.updateStaff(vendorCode: e.id, draft: draft, current: e);
      }
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Saved.')));
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.existing;
    return AlertDialog(
      title: Text(e == null ? 'Add transport' : 'Edit transport'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (e != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'ID: ${e.id}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ),
              ),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Full name *',
                hintText: 'e.g. Ramesh Kumar',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile *',
                hintText: '10-digit number',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (optional)',
                hintText: 'Leave blank if none',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _department,
              decoration: const InputDecoration(
                labelText: 'Department',
                hintText: 'e.g. Transport',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _designation,
              decoration: const InputDecoration(
                labelText: 'Designation',
                hintText: 'e.g. Driver',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'Driver', child: Text('Driver')),
                DropdownMenuItem(value: 'Support', child: Text('Support')),
                DropdownMenuItem(value: 'Admin', child: Text('Admin')),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'Driver'),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _active,
              onChanged: (v) => setState(() => _active = v ?? true),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
