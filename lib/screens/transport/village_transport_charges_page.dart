import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../common/school_roster_listing.dart' show SchoolPaginationBar;

/// Village-wise transport charges. Local state only.
class VillageTransportChargesPage extends StatefulWidget {
  const VillageTransportChargesPage({
    super.key,
    this.canWrite = true,
    this.canDelete = true,
    this.transportDeactivateMode = true,
  });

  final bool canWrite;
  final bool canDelete;
  final bool transportDeactivateMode;

  @override
  State<VillageTransportChargesPage> createState() =>
      _VillageTransportChargesPageState();
}

class _VillageTransportChargesPageState
    extends State<VillageTransportChargesPage> {
  final _villages = <Map<String, dynamic>>[
    {
      'name': 'Ramseen',
      'route': 'Route 1',
      'bus': 'BUS-01',
      'yearly': 12000.0,
      'status': 'Active',
      'pickup': 'Ramseen Stop',
      'drop': 'School Gate',
    },
    {
      'name': 'Model Town',
      'route': 'Route 2',
      'bus': 'BUS-02',
      'yearly': 15000.0,
      'status': 'Active',
      'pickup': 'Model Town Stop',
      'drop': 'School Gate',
    },
  ];

  final _searchController = TextEditingController();
  String _appliedQuery = '';
  String _statusFilter = 'All statuses';
  int _pageIndex = 0;
  int _pageSize = 10;

  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  List<Map<String, dynamic>> _filtered() {
    final q = _appliedQuery.toLowerCase();
    return _villages.where((v) {
        final byStatus = _statusFilter == 'All statuses'
            ? true
            : _statusFilter == 'Active'
            ? v['status'] == 'Active'
            : v['status'] != 'Active';
        final bySearch = q.isEmpty
            ? true
            : [
                v['name'],
                v['route'],
                v['bus'],
                v['pickup'],
                v['drop'],
              ].join(' ').toLowerCase().contains(q);
        return byStatus && bySearch;
      }).toList()
      ..sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
  }

  Future<void> _addOrEdit({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name'] ?? '');
    final routeCtrl = TextEditingController(text: existing?['route'] ?? '');
    final busCtrl = TextEditingController(text: existing?['bus'] ?? '');
    final yearlyCtrl = TextEditingController(
      text: existing?['yearly']?.toString() ?? '',
    );
    final pickupCtrl = TextEditingController(text: existing?['pickup'] ?? '');
    final dropCtrl = TextEditingController(text: existing?['drop'] ?? '');
    String status = existing?['status'] ?? 'Active';

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(
            existing == null ? 'Add Village Charge' : 'Edit Village Charge',
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Village Name *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: routeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Route Name *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: busCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Assigned Bus *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: yearlyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Yearly Charge (₹) *',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pickupCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Pickup Point',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dropCtrl,
                    decoration: const InputDecoration(labelText: 'Drop Point'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'Active', child: Text('Active')),
                      DropdownMenuItem(
                        value: 'Inactive',
                        child: Text('Inactive'),
                      ),
                    ],
                    onChanged: (v) => setSt(() => status = v ?? status),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    routeCtrl.text.trim().isEmpty ||
                    busCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Please fill all required fields'),
                    ),
                  );
                  return;
                }
                if (existing == null &&
                    _villages.any(
                      (v) =>
                          v['name'].toString().toLowerCase() ==
                          nameCtrl.text.trim().toLowerCase(),
                    )) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Village already exists')),
                  );
                  return;
                }
                Navigator.pop(ctx, {
                  'name': nameCtrl.text.trim(),
                  'route': routeCtrl.text.trim(),
                  'bus': busCtrl.text.trim(),
                  'yearly': double.tryParse(yearlyCtrl.text) ?? 0,
                  'pickup': pickupCtrl.text.trim(),
                  'drop': dropCtrl.text.trim(),
                  'status': status,
                });
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      if (existing == null) {
        _villages.add(result);
      } else {
        final idx = _villages.indexOf(existing);
        if (idx >= 0) _villages[idx] = {...existing, ...result};
      }
    });
  }

  void _toggleStatus(Map<String, dynamic> v) {
    setState(
      () => v['status'] = v['status'] == 'Active' ? 'Inactive' : 'Active',
    );
  }

  void _delete(Map<String, dynamic> v) {
    setState(() => _villages.remove(v));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = _filtered();
    final total = all.length;
    final totalPages = total == 0
        ? 1
        : ((total + _pageSize - 1) / _pageSize).ceil();
    final pageIdx = total == 0 ? 0 : _pageIndex.clamp(0, totalPages - 1);
    final start = pageIdx * _pageSize;
    final pageRows = all.skip(start).take(_pageSize).toList();

    final totalYearly = _villages.fold<double>(
      0,
      (s, v) => s + (v['yearly'] as double),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(theme),
          const SizedBox(height: 16),
          _statRow(theme, total, totalYearly),
          const SizedBox(height: 16),
          _toolbar(theme),
          const SizedBox(height: 16),
          Expanded(child: _table(theme, pageRows)),
          const SizedBox(height: 12),
          SchoolPaginationBar(
            totalItems: total,
            pageIndex: pageIdx,
            pageSize: _pageSize,
            itemLabel: 'villages',
            onPageChanged: (p) => setState(() => _pageIndex = p),
            onPageSizeChanged: (n) => setState(() {
              _pageSize = n;
              _pageIndex = 0;
            }),
          ),
        ],
      ),
    );
  }

  Widget _header(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0369A1).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.directions_bus,
              color: Color(0xFF0369A1),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Village Wise Transport Charges',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage village routes, assigned buses, pickup/drop points and yearly transport charges.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: widget.canWrite ? () => _addOrEdit() : null,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Village Charge'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0369A1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(ThemeData theme, int total, double totalYearly) {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Total Villages',
            '$total',
            Icons.location_city,
            const Color(0xFF0369A1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Active Routes',
            '${_villages.where((v) => v['status'] == 'Active').length}',
            Icons.route,
            const Color(0xFF15803D),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Yearly Charges',
            _money.format(totalYearly),
            Icons.payments,
            const Color(0xFFD97706),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Students Without Transport',
            '15',
            Icons.person_off,
            Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accent, size: 16),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(ThemeData theme) {
    final narrow = MediaQuery.of(context).size.width < 760;
    final statusDd = SizedBox(
      width: narrow ? 148 : 152,
      child: DropdownButtonFormField<String>(
        initialValue: _statusFilter,
        decoration: const InputDecoration(labelText: 'Status', isDense: true),
        items: const [
          DropdownMenuItem(value: 'All statuses', child: Text('All statuses')),
          DropdownMenuItem(value: 'Active', child: Text('Active')),
          DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
        ],
        onChanged: (v) => setState(() {
          _statusFilter = v!;
          _pageIndex = 0;
        }),
      ),
    );
    final searchField = TextField(
      controller: _searchController,
      decoration: InputDecoration(
        labelText: 'Search village, route, bus, pickup, drop…',
        isDense: true,
        prefixIcon: const Icon(Icons.search, size: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF0369A1)),
        ),
      ),
      onSubmitted: (_) => setState(() {
        _appliedQuery = _searchController.text.trim();
        _pageIndex = 0;
      }),
    );
    final searchBtn = FilledButton.icon(
      onPressed: () => setState(() {
        _appliedQuery = _searchController.text.trim();
        _pageIndex = 0;
      }),
      icon: const Icon(Icons.search, size: 18),
      label: const Text('Search'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF0369A1),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );

    if (narrow) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          statusDd,
          SizedBox(width: 260, child: searchField),
          searchBtn,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        statusDd,
        const SizedBox(width: 10),
        Expanded(flex: 2, child: searchField),
        const SizedBox(width: 10),
        searchBtn,
      ],
    );
  }

  Widget _table(ThemeData theme, List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.directions_bus_outlined,
                  size: 40,
                  color: Colors.grey,
                ),
                SizedBox(height: 10),
                Text(
                  'No villages found.',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                Text(
                  'Add a village transport charge to get started.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                _hCell('Village', flex: 3),
                _hCell('Route', flex: 2),
                _hCell('Bus', flex: 2),
                _hCell('Yearly Charge', flex: 2),
                _hCell('Pickup', flex: 2),
                _hCell('Drop', flex: 2),
                _hCell('Status', flex: 2),
                SizedBox(width: 110, child: _hText('Action')),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: Colors.grey.shade100),
              itemBuilder: (context, i) {
                final v = rows[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              v['route'],
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          v['route'],
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          v['bus'],
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          _money.format(v['yearly']),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          v['pickup'],
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          v['drop'],
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          v['status'] == 'Active' ? 'Active' : 'Inactive',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: v['status'] == 'Active'
                                ? const Color(0xFF15803D)
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: widget.canWrite
                                    ? () => _addOrEdit(existing: v)
                                    : null,
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text(
                                  'Edit',
                                  style: TextStyle(fontSize: 11),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  side: BorderSide(color: Colors.grey.shade300),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Delete',
                              onPressed: widget.canDelete
                                  ? () => _delete(v)
                                  : null,
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.shade400,
                                size: 18,
                              ),
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: v['status'] == 'Active'
                                  ? 'Deactivate'
                                  : 'Activate',
                              onPressed:
                                  widget.transportDeactivateMode &&
                                      widget.canWrite
                                  ? () => _toggleStatus(v)
                                  : null,
                              icon: Icon(
                                v['status'] == 'Active'
                                    ? Icons.block_outlined
                                    : Icons.check_circle_outline,
                                color: v['status'] == 'Active'
                                    ? Colors.red.shade400
                                    : const Color(0xFF15803D),
                                size: 18,
                              ),
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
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
    );
  }

  static Widget _hCell(String t, {required int flex}) {
    return Expanded(flex: flex, child: _hText(t));
  }

  static Widget _hText(String t) {
    return Text(
      t.toUpperCase(),
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
        color: Colors.grey.shade700,
      ),
    );
  }
}

/// Shared helper to look up village charge (used by admission form).
class VillageTransportData {
  static final List<Map<String, dynamic>> villages = [
    {
      'name': 'Ramseen',
      'route': 'Route 1',
      'bus': 'BUS-01',
      'yearly': 12000.0,
      'pickup': 'Ramseen Stop',
      'drop': 'School Gate',
    },
    {
      'name': 'Model Town',
      'route': 'Route 2',
      'bus': 'BUS-02',
      'yearly': 15000.0,
      'pickup': 'Model Town Stop',
      'drop': 'School Gate',
    },
  ];
}
