import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../common/pdf_fonts.dart';
import '../../common/pdf_logo.dart';

import '../../bus/bus_fleet_repository.dart';
import '../common/roster_toolbar_helpers.dart'
    show rosterSearchButton, rosterSearchField, rosterToolbarHeightFor;
import '../common/school_roster_listing.dart';
import '../students/widgets/filter_dropdown.dart';

class BusManagementPage extends StatefulWidget {
  const BusManagementPage({
    super.key,
    this.canWrite = true,
    this.canDelete = true,
  });

  final bool canWrite;
  final bool canDelete;

  @override
  State<BusManagementPage> createState() => _BusManagementPageState();
}

class _BusManagementPageState extends State<BusManagementPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String? _selectedBusId;

  @override
  void initState() {
    super.initState();
    BusFleetRepository.instance.seed();
    BusFleetRepository.instance.addListener(_onRepo);
    _tabs = TabController(length: 5, vsync: this);
  }

  void _onRepo() => setState(() {});

  @override
  void dispose() {
    BusFleetRepository.instance.removeListener(_onRepo);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = BusFleetRepository.instance;
    if (_selectedBusId != null) {
      final bus = repo.busById(_selectedBusId!);
      if (bus != null) {
        return _BusDetailView(
          bus: bus,
          onBack: () => setState(() => _selectedBusId = null),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.white,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: const Color(0xFF1F3864),
            unselectedLabelColor: Colors.grey.shade600,
            indicatorColor: const Color(0xFF1F3864),
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'Dashboard'),
              Tab(icon: Icon(Icons.directions_bus), text: 'Bus List'),
              Tab(icon: Icon(Icons.person), text: 'Driver Assignment'),
              Tab(icon: Icon(Icons.local_gas_station), text: 'Fuel Management'),
              Tab(icon: Icon(Icons.build), text: 'Maintenance'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _DashboardTab(repo: repo),
              _BusListTab(
                repo: repo,
                onView: (id) => setState(() => _selectedBusId = id),
                canWrite: widget.canWrite,
                canDelete: widget.canDelete,
              ),
              _DriverAssignmentTab(repo: repo),
              _FuelTab(
                repo: repo,
                canWrite: widget.canWrite,
                canDelete: widget.canDelete,
              ),
              _MaintenanceTab(
                repo: repo,
                canWrite: widget.canWrite,
                canDelete: widget.canDelete,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DASHBOARD TAB
// ============================================================
class _DashboardTab extends StatelessWidget {
  const _DashboardTab({required this.repo});
  final BusFleetRepository repo;
  static final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    final active = repo.buses.where((b) => b.status == 'Active').length;
    final inactive = repo.buses.where((b) => b.status == 'Inactive').length;
    final maintenance = repo.buses
        .where((b) => b.status == 'Maintenance')
        .length;
    final onRoute = repo.assignments.where((a) => a.active).length;
    final totalFuel = repo.fuelEntries.fold<double>(0, (s, f) => s + f.total);
    final totalDist = repo.buses.fold<double>(
      0,
      (s, b) => s + b.currentOdometer,
    );
    final totalDrivers = repo.drivers.length;
    final avgMileage = repo.buses.isNotEmpty
        ? repo.averageMileage(repo.buses.first.id)
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _statCard(
                'Total Buses',
                '${repo.buses.length}',
                Icons.directions_bus,
                Colors.blue,
              ),
              _statCard(
                'Active Buses',
                '$active',
                Icons.check_circle,
                Colors.green,
              ),
              _statCard(
                'Inactive Buses',
                '$inactive',
                Icons.cancel,
                Colors.red,
              ),
              _statCard('On Route', '$onRoute', Icons.route, Colors.indigo),
              _statCard(
                'Total Drivers',
                '$totalDrivers',
                Icons.person,
                Colors.purple,
              ),
              _statCard(
                'Fuel Expenses',
                _money.format(totalFuel),
                Icons.local_gas_station,
                Colors.orange,
              ),
              _statCard(
                'Distance Travelled',
                '${totalDist.toStringAsFixed(0)} km',
                Icons.speed,
                Colors.teal,
              ),
              _statCard(
                'Avg Mileage',
                avgMileage == null
                    ? 'N/A'
                    : '${avgMileage.toStringAsFixed(2)} km/L',
                Icons.trending_up,
                Colors.teal,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionCard(context, 'Bus Status Overview', [
            _row('Active', '$active', Colors.green),
            _row('Inactive', '$inactive', Colors.red),
            _row('Maintenance', '$maintenance', Colors.orange),
            _row('On Route', '$onRoute', Colors.indigo),
          ]),
          const SizedBox(height: 16),
          _sectionCard(context, 'Fuel Summary', [
            _row(
              'Total Fuel',
              '${repo.fuelEntries.fold<double>(0, (s, f) => s + f.quantity).toStringAsFixed(1)} L',
              Colors.blue,
            ),
            _row('Total Cost', _money.format(totalFuel), Colors.green),
            _row(
              'Avg Rate/L',
              _money.format(
                totalFuel > 0 ? totalFuel / repo.fuelEntries.length : 0,
              ),
              Colors.indigo,
            ),
            _row('Entries', '${repo.fuelEntries.length}', Colors.purple),
          ]),
          const SizedBox(height: 16),
          _sectionCard(context, 'Recent Fuel Entries', [
            ...repo.fuelEntries.reversed.take(5).map((e) {
              final bus = repo.busById(e.busId);
              return _row(
                '${_dateFmt.format(e.date ?? DateTime.now())}',
                '${bus?.number ?? e.busId} · ${e.quantity.toStringAsFixed(1)} L · ${_money.format(e.total)}',
                Colors.grey.shade700,
              );
            }).toList(),
            if (repo.fuelEntries.isEmpty)
              _row('—', 'No fuel entries yet', Colors.grey),
          ]),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return SizedBox(
      width: 170,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const Spacer(),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(BuildContext context, String title, List<Widget> rows) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static final _dateFmt = DateFormat('dd MMM yyyy');
}

// ============================================================
// BUS LIST TAB
// ============================================================
class _BusListTab extends StatefulWidget {
  const _BusListTab({
    required this.repo,
    required this.onView,
    this.canWrite = true,
    this.canDelete = true,
  });
  final BusFleetRepository repo;
  final ValueChanged<String> onView;
  final bool canWrite;
  final bool canDelete;

  @override
  State<_BusListTab> createState() => _BusListTabState();
}

class _BusListTabState extends State<_BusListTab> {
  final _searchCtrl = TextEditingController();
  String _appliedQuery = '';
  String _statusFilter = 'All statuses';
  String _driverFilter = 'All drivers';
  int _pageIndex = 0;
  int _pageSize = 10;

  List<BusRecord> _filterAndSort(List<BusRecord> all) {
    final q = _appliedQuery.toLowerCase();
    var list = all.where((b) {
      final byStatus = _statusFilter == 'All statuses'
          ? true
          : _statusFilter == 'Active'
          ? b.status == 'Active'
          : b.status == _statusFilter;
      final byDriver = _driverFilter == 'All drivers'
          ? true
          : widget.repo.driverNameForBus(b.id) == _driverFilter;
      final bySearch = q.isEmpty
          ? true
          : [
              b.number,
              b.name,
              b.registration,
              b.model,
              b.status,
            ].join(' ').toLowerCase().contains(q);
      return byStatus && byDriver && bySearch;
    }).toList();
    list.sort((a, b) => a.number.compareTo(b.number));
    return list;
  }

  Future<void> _addBus() async {
    final repo = widget.repo;
    final numCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final capCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    String type = 'School Bus';
    String fuel = 'Diesel';
    String status = 'Active';
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Bus'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numCtrl,
                  decoration: const InputDecoration(labelText: 'Bus Number *'),
                  onSubmitted: (_) {},
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Bus Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: regCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Registration Number',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Model'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: capCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Seating Capacity',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Bus Type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'School Bus',
                      child: Text('School Bus'),
                    ),
                    DropdownMenuItem(
                      value: 'Mini Bus',
                      child: Text('Mini Bus'),
                    ),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => type = v ?? 'School Bus',
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: fuel,
                  decoration: const InputDecoration(labelText: 'Fuel Type'),
                  items: const [
                    DropdownMenuItem(value: 'Diesel', child: Text('Diesel')),
                    DropdownMenuItem(value: 'Petrol', child: Text('Petrol')),
                    DropdownMenuItem(value: 'CNG', child: Text('CNG')),
                    DropdownMenuItem(
                      value: 'Electric',
                      child: Text('Electric'),
                    ),
                  ],
                  onChanged: (v) => fuel = v ?? 'Diesel',
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'Inactive',
                      child: Text('Inactive'),
                    ),
                    DropdownMenuItem(
                      value: 'Maintenance',
                      child: Text('Maintenance'),
                    ),
                  ],
                  onChanged: (v) => status = v ?? 'Active',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (numCtrl.text.trim().isEmpty) return;
              repo.addBus(
                BusRecord(
                  id: 'b${DateTime.now().millisecondsSinceEpoch}',
                  number: numCtrl.text.trim(),
                  name: nameCtrl.text.trim(),
                  model: modelCtrl.text.trim(),
                  capacity: int.tryParse(capCtrl.text.trim()) ?? 0,
                  fuelType: fuel,
                  registration: regCtrl.text.trim(),
                  status: status,
                ),
              );
              Navigator.pop(ctx, true);
            },
            child: const Text('Save Bus'),
          ),
        ],
      ),
    );
  }

  Future<void> _editBus(BuildContext context, BusRecord b) async {
    final numCtrl = TextEditingController(text: b.number);
    final nameCtrl = TextEditingController(text: b.name);
    final regCtrl = TextEditingController(text: b.registration);
    final modelCtrl = TextEditingController(text: b.model);
    final capCtrl = TextEditingController(text: b.capacity.toString());
    String type = 'School Bus';
    String fuel = b.fuelType;
    String status = b.status;
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Bus'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numCtrl,
                  decoration: const InputDecoration(labelText: 'Bus Number *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Bus Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: regCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Registration Number',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Model'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: capCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Seating Capacity',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Bus Type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'School Bus',
                      child: Text('School Bus'),
                    ),
                    DropdownMenuItem(
                      value: 'Mini Bus',
                      child: Text('Mini Bus'),
                    ),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => type = v ?? 'School Bus',
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: fuel,
                  decoration: const InputDecoration(labelText: 'Fuel Type'),
                  items: const [
                    DropdownMenuItem(value: 'Diesel', child: Text('Diesel')),
                    DropdownMenuItem(value: 'Petrol', child: Text('Petrol')),
                    DropdownMenuItem(value: 'CNG', child: Text('CNG')),
                    DropdownMenuItem(
                      value: 'Electric',
                      child: Text('Electric'),
                    ),
                  ],
                  onChanged: (v) => fuel = v ?? 'Diesel',
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'Inactive',
                      child: Text('Inactive'),
                    ),
                    DropdownMenuItem(
                      value: 'Maintenance',
                      child: Text('Maintenance'),
                    ),
                  ],
                  onChanged: (v) => status = v ?? 'Active',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (numCtrl.text.trim().isEmpty) return;
              widget.repo.editBus(
                b.id,
                BusRecord(
                  id: b.id,
                  number: numCtrl.text.trim(),
                  name: nameCtrl.text.trim(),
                  model: modelCtrl.text.trim(),
                  capacity: int.tryParse(capCtrl.text.trim()) ?? b.capacity,
                  fuelType: fuel,
                  registration: regCtrl.text.trim(),
                  status: status,
                  brand: b.brand,
                  manufacturingYear: b.manufacturingYear,
                  registrationDate: b.registrationDate,
                  insuranceExpiry: b.insuranceExpiry,
                  fitnessExpiry: b.fitnessExpiry,
                  permitExpiry: b.permitExpiry,
                  pollutionExpiry: b.pollutionExpiry,
                  currentOdometer: b.currentOdometer,
                  fuelTankCapacity: b.fuelTankCapacity,
                  purchasePrice: b.purchasePrice,
                  purchaseDate: b.purchaseDate,
                  photo: b.photo,
                  documents: b.documents,
                ),
              );
              Navigator.pop(ctx, true);
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, BusRecord b) {
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Bus'),
        content: Text(
          'Remove ${b.number} (${b.name})? This will also remove its assignments and records.',
        ),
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
    ).then((ok) async {
      if (ok != true || !context.mounted) return;
      widget.repo.deleteBus(b.id);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Bus removed.')));
    });
  }

  Color _statusColor(String s) => s == 'Active'
      ? Colors.green
      : (s == 'Inactive' ? Colors.red : Colors.orange);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = widget.repo;
    final filtered = _filterAndSort(repo.buses);
    final total = filtered.length;
    final totalPages = total == 0
        ? 1
        : ((total + _pageSize - 1) / _pageSize).ceil();
    final pageIdx = total == 0 ? 0 : _pageIndex.clamp(0, totalPages - 1);
    final start = pageIdx * _pageSize;
    final pageRows = filtered.skip(start).take(_pageSize).toList();

    final drivers = <String>[
      'All drivers',
      ...repo.drivers.map((d) => d.name).toSet().toList()..sort(),
    ];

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
                controller: _searchCtrl,
                hintText: 'Search bus number, name, registration…',
                onSubmitted: (_) => setState(() {
                  _appliedQuery = _searchCtrl.text.trim();
                  _pageIndex = 0;
                }),
              );
              final statusDd = SizedBox(
                width: narrow ? 140 : 142,
                child: FilterDropdown(
                  toolbarDense: true,
                  toolbarHeight: th,
                  label: 'Status',
                  value: _statusFilter,
                  options: const [
                    'All statuses',
                    'Active',
                    'Inactive',
                    'Maintenance',
                  ],
                  onChanged: (v) => setState(() {
                    _statusFilter = v;
                    _pageIndex = 0;
                  }),
                ),
              );
              final driverDd = SizedBox(
                width: narrow ? 150 : 150,
                child: FilterDropdown(
                  toolbarDense: true,
                  toolbarHeight: th,
                  label: 'Driver',
                  value: _driverFilter,
                  options: drivers,
                  onChanged: (v) => setState(() {
                    _driverFilter = v;
                    _pageIndex = 0;
                  }),
                ),
              );
              final searchBtn = rosterSearchButton(
                toolbarHeight: th,
                onPressed: () => setState(() {
                  _appliedQuery = _searchCtrl.text.trim();
                  _pageIndex = 0;
                }),
              );
              final addBtn = FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: narrow ? 12 : 16,
                    vertical: 12,
                  ),
                ),
                onPressed: widget.canWrite ? _addBus : null,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add Bus'),
              );

              if (narrow) {
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    statusDd,
                    driverDd,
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
                    driverDd,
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
                              _hCell('Sr. No.', flex: 1),
                              _hCell('Bus Number', flex: 2),
                              _hCell('Bus Name', flex: 2),
                              _hCell('Registration', flex: 2),
                              _hCell('Type', flex: 1),
                              _hCell('Capacity', flex: 1),
                              _hCell('Driver', flex: 2),
                              _hCell('Fuel', flex: 1),
                              _hCell('Status', flex: 1),
                              SizedBox(width: 132, child: _hText('Actions')),
                            ],
                          ),
                          Expanded(
                            child: pageRows.isEmpty
                                ? Center(
                                    child: Text(
                                      repo.buses.isEmpty
                                          ? 'No buses yet. Add one before assigning.'
                                          : 'No buses match your filters.',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(color: theme.hintColor),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: pageRows.length,
                                    separatorBuilder: (_, __) => Divider(
                                      height: 1,
                                      color: Colors.grey.shade200,
                                    ),
                                    itemBuilder: (context, i) {
                                      final b = pageRows[i];
                                      final driver = repo.driverNameForBus(
                                        b.id,
                                      );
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
                                              flex: 1,
                                              child: Text(
                                                '${start + i + 1}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                b.number,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                b.name.isEmpty ? '—' : b.name,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                b.registration.isEmpty
                                                    ? '—'
                                                    : b.registration,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 1,
                                              child: Text(
                                                b.fuelType.isEmpty
                                                    ? '—'
                                                    : b.fuelType,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 1,
                                              child: Text(
                                                '${b.capacity}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                driver.isEmpty
                                                    ? 'Unassigned'
                                                    : driver,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 1,
                                              child: Text(
                                                b.fuelType.isEmpty
                                                    ? '—'
                                                    : b.fuelType,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 1,
                                              child: Chip(
                                                label: Text(
                                                  b.status,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                backgroundColor: _statusColor(
                                                  b.status,
                                                ),
                                                side: BorderSide.none,
                                                padding: EdgeInsets.zero,
                                              ),
                                            ),
                                            SizedBox(
                                              width: 132,
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: FilledButton(
                                                      onPressed: () =>
                                                          widget.onView(b.id),
                                                      style: FilledButton.styleFrom(
                                                        backgroundColor:
                                                            const Color(
                                                              0xFF16A34A,
                                                            ),
                                                        foregroundColor:
                                                            Colors.white,
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 10,
                                                              vertical: 8,
                                                            ),
                                                        minimumSize: const Size(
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
                                                        'View',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  IconButton(
                                                    tooltip: 'Edit',
                                                    onPressed: widget.canWrite
                                                        ? () => _editBus(
                                                            context,
                                                            b,
                                                          )
                                                        : null,
                                                    icon: Icon(
                                                      Icons.edit_outlined,
                                                      color: const Color(
                                                        0xFF1F3864,
                                                      ),
                                                    ),
                                                  ),
                                                  IconButton(
                                                    tooltip: 'Delete',
                                                    onPressed: widget.canDelete
                                                        ? () => _confirmDelete(
                                                            context,
                                                            b,
                                                          )
                                                        : null,
                                                    icon: Icon(
                                                      Icons.delete_outline,
                                                      color:
                                                          Colors.red.shade400,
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
            itemLabel: 'buses',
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

// ============================================================
// DRIVER ASSIGNMENT TAB
// ============================================================
class _DriverAssignmentTab extends StatefulWidget {
  const _DriverAssignmentTab({required this.repo});
  final BusFleetRepository repo;
  @override
  State<_DriverAssignmentTab> createState() => _DriverAssignmentTabState();
}

class _DriverAssignmentTabState extends State<_DriverAssignmentTab> {
  final _routeCtrl = TextEditingController();
  String? _selectedBusId;
  String? _selectedDriverId;
  String _shift = 'Full Day';

  void _assign() {
    if (_selectedBusId == null || _selectedDriverId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select bus and driver.')));
      return;
    }
    widget.repo.addAssignment(
      BusAssignment(
        id: 'a${DateTime.now().millisecondsSinceEpoch}',
        busId: _selectedBusId!,
        primaryDriverId: _selectedDriverId!,
        route: _routeCtrl.text.trim(),
        startDate: DateTime.now(),
        active: true,
      ),
    );
    _routeCtrl.clear();
    setState(() {
      _selectedBusId = null;
      _selectedDriverId = null;
      _shift = 'Full Day';
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Driver assigned.')));
  }

  Color _statusColor(String s) => s == 'Active'
      ? Colors.green
      : (s == 'Inactive' ? Colors.red : Colors.orange);

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Driver Assignment',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedBusId,
                  decoration: const InputDecoration(labelText: 'Select Bus *'),
                  items: repo.buses
                      .map(
                        (b) => DropdownMenuItem(
                          value: b.id,
                          child: Text('${b.number} — ${b.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedBusId = v),
                  validator: (v) => v == null ? 'Select a bus' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedDriverId,
                  decoration: const InputDecoration(
                    labelText: 'Select Driver *',
                  ),
                  items: repo.drivers
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.id,
                          child: Text('${d.name} (${d.mobile})'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedDriverId = v),
                  validator: (v) => v == null ? 'Select a driver' : null,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  initialValue: _shift,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Shift'),
                  items: const [
                    DropdownMenuItem(value: 'Morning', child: Text('Morning')),
                    DropdownMenuItem(value: 'Evening', child: Text('Evening')),
                    DropdownMenuItem(
                      value: 'Full Day',
                      child: Text('Full Day'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _shift = v ?? 'Full Day'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: FilledButton(
                  onPressed: _assign,
                  child: const Text('Assign'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 300,
            child: TextField(
              controller: _routeCtrl,
              decoration: const InputDecoration(labelText: 'Route / Notes'),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Bus Number')),
                  DataColumn(label: Text('Bus Name')),
                  DataColumn(label: Text('Driver Name')),
                  DataColumn(label: Text('Mobile')),
                  DataColumn(label: Text('Route')),
                  DataColumn(label: Text('Shift')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Action')),
                ],
                rows: repo.assignments.where((a) => a.active).map((a) {
                  final bus = repo.busById(a.busId);
                  final drv = repo.driverById(a.primaryDriverId);
                  return DataRow(
                    cells: [
                      DataCell(Text(bus?.number ?? a.busId)),
                      DataCell(Text(bus?.name ?? '—')),
                      DataCell(Text(drv?.name ?? a.primaryDriverId)),
                      DataCell(Text(drv?.mobile ?? '—')),
                      DataCell(Text(a.route.isEmpty ? '—' : a.route)),
                      DataCell(Text('Full Day')),
                      DataCell(
                        Chip(
                          label: Text(
                            a.active ? 'Active' : 'Inactive',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          backgroundColor: _statusColor(
                            a.active ? 'Active' : 'Inactive',
                          ),
                          side: BorderSide.none,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: Colors.red,
                              ),
                              onPressed: () => repo.endAssignment(a.id),
                              tooltip: 'Remove Assignment',
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FUEL TAB
// ============================================================
class _FuelTab extends StatefulWidget {
  const _FuelTab({
    required this.repo,
    this.canWrite = true,
    this.canDelete = true,
  });
  final BusFleetRepository repo;
  final bool canWrite;
  final bool canDelete;
  @override
  State<_FuelTab> createState() => _FuelTabState();
}

class _FuelTabState extends State<_FuelTab> {
  final _qtyCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _odoCtrl = TextEditingController();
  final _stationCtrl = TextEditingController();
  final _busNumberCtrl = TextEditingController();
  final _driverCtrl = TextEditingController();
  final _fuelDateCtrl = TextEditingController();
  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  final _pdfMoney = NumberFormat.currency(
    locale: 'en_IN',
    symbol: 'Rs.',
    decimalDigits: 0,
  );
  final _dateFmt = DateFormat('dd MMM yyyy');
  String _busFilter = 'All';
  FuelEntry? _editing;
  String _paymentMode = 'Cash';
  String _fuelType = 'Diesel';
  String? _selectedBusNumber;
  VoidCallback? _repoListener;

  @override
  void initState() {
    super.initState();
    _repoListener = () => setState(() {});
    widget.repo.addListener(_repoListener!);
    _fuelDateCtrl.text = DateFormat('dd MMM yyyy').format(DateTime.now());
  }

  @override
  void dispose() {
    if (_repoListener != null) {
      widget.repo.removeListener(_repoListener!);
    }
    _qtyCtrl.dispose();
    _rateCtrl.dispose();
    _odoCtrl.dispose();
    _stationCtrl.dispose();
    _busNumberCtrl.dispose();
    _driverCtrl.dispose();
    _fuelDateCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (widget.repo.buses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No buses available. Add a bus first.')),
      );
      return;
    }
    final bus = widget.repo.buses.firstWhere(
      (b) => b.number == _selectedBusNumber,
      orElse: () => widget.repo.buses.first,
    );
    final driver = widget.repo.driverNameForBus(bus.id);
    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final rate = double.tryParse(_rateCtrl.text.trim()) ?? 0;
    final odo = double.tryParse(_odoCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid fuel quantity.')),
      );
      return;
    }
    if (rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid rate per litre.')),
      );
      return;
    }
    final entry = FuelEntry(
      id: _editing?.id ?? 'f${DateTime.now().millisecondsSinceEpoch}',
      busId: bus.id,
      driverName: driver,
      quantity: qty,
      rate: rate,
      odometer: odo,
      station: _stationCtrl.text.trim(),
      date: DateTime.tryParse(_fuelDateCtrl.text) ?? DateTime.now(),
      paymentMode: _paymentMode,
      tankType: _fuelType,
    );
    if (_editing == null)
      widget.repo.addFuel(entry);
    else
      widget.repo.editFuel(_editing!.id, entry);
    _reset();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _editing == null ? 'Fuel entry saved' : 'Fuel entry updated',
        ),
      ),
    );
  }

  void _reset() {
    _editing = null;
    _selectedBusNumber = null;
    _stationCtrl.clear();
    _qtyCtrl.clear();
    _rateCtrl.clear();
    _odoCtrl.clear();
    _paymentMode = 'Cash';
    _fuelType = 'Diesel';
  }

  void _edit(FuelEntry f) {
    _editing = f;
    final bus = widget.repo.busById(f.busId);
    _selectedBusNumber = bus?.number;
    _busNumberCtrl.text = bus?.number ?? '';
    _driverCtrl.text = widget.repo.driverNameForBus(bus?.id ?? '');
    _fuelDateCtrl.text = DateFormat(
      'dd MMM yyyy',
    ).format(f.date ?? DateTime.now());
    _stationCtrl.text = f.station;
    _qtyCtrl.text = f.quantity.toStringAsFixed(1);
    _rateCtrl.text = f.rate.toStringAsFixed(2);
    _odoCtrl.text = f.odometer.toStringAsFixed(0);
    _paymentMode = f.paymentMode;
    _fuelType = f.tankType.isNotEmpty ? f.tankType : 'Diesel';
  }

  void _delete(FuelEntry f) {
    widget.repo.deleteFuel(f.id);
  }

  List<FuelEntry> get _filtered {
    final list = widget.repo.fuelEntries;
    if (_busFilter == 'All')
      return List.of(list)..sort(
        (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)),
      );
    return list
        .where((e) => widget.repo.busById(e.busId)?.number == _busFilter)
        .toList()
      ..sort(
        (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)),
      );
  }

  double get _totalFuel => _filtered.fold<double>(0, (s, e) => s + e.quantity);
  double get _totalAmount => _filtered.fold<double>(0, (s, e) => s + e.total);
  double get _avgRate => _totalFuel > 0 ? _totalAmount / _totalFuel : 0;

  Map<String, dynamic> _busStats() {
    final byBus = <String, Map<String, dynamic>>{};
    for (final e in widget.repo.fuelEntries) {
      final bus = widget.repo.busById(e.busId);
      final name = bus?.number ?? e.busId;
      byBus.putIfAbsent(name, () => {'qty': 0.0, 'total': 0.0, 'count': 0});
      final s = byBus[name]!;
      s['qty'] = (s['qty'] as double) + e.quantity;
      s['total'] = (s['total'] as double) + e.total;
      s['count'] = (s['count'] as int) + 1;
    }
    final result = <String, dynamic>{};
    for (final entry in byBus.entries) {
      final s = entry.value;
      final mileage = widget.repo.averageMileage(
        widget.repo.buses
            .firstWhere(
              (b) => b.number == entry.key,
              orElse: () => widget.repo.buses.first,
            )
            .id,
      );
      result[entry.key] = {
        'qty': s['qty'] as double,
        'total': s['total'] as double,
        'count': s['count'] as int,
        'avgPerEntry': ((s['total'] as double) / (s['count'] as int)),
        'mileage': mileage,
      };
    }
    return result;
  }

  Future<void> _exportPdf() async {
    try {
      final doc = pw.Document(theme: await PdfFonts.theme());
      final logo = await PdfLogo.load();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context c) {
            final stats = _busStats();
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(children: [
                  pw.Image(logo, width: 50, height: 50, fit: pw.BoxFit.contain),
                  pw.SizedBox(width: 12),
                  pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text(
                      'BLOOMING DALES SR SEC SCHOOL RAMSEEN',
                      style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      'Fuel / Diesel Consumption Report',
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                    ),
                  ])),
                ]),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Generated: ${DateFormat('dd MMM yyyy hh:mm a').format(DateTime.now())}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromHex('#666666'),
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        'Total Entries: ${_filtered.length}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        'Total Fuel: ${_totalFuel.toStringAsFixed(1)} L',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        'Total Amount: ${_pdfMoney.format(_totalAmount)}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        'Avg Rate/L: ${_pdfMoney.format(_avgRate)}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Bus-wise Summary',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.TableHelper.fromTextArray(
                  headers: const [
                    'Bus',
                    'Entries',
                    'Fuel (L)',
                    'Amount (Rs.)',
                    'Avg/Entry (Rs.)',
                    'Avg Km/L',
                  ],
                  data: stats.entries.map((e) {
                    final s = e.value;
                    return [
                      e.key,
                      s['count'].toString(),
                      (s['qty'] as double).toStringAsFixed(1),
                      _pdfMoney.format(s['total'] as double),
                      _pdfMoney.format(s['avgPerEntry'] as double),
                      (s['mileage'] as double?)?.toStringAsFixed(1) ?? '-',
                    ];
                  }).toList(),
                  headerDecoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF000000),
                  ),
                  headerStyle: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellAlignment: pw.Alignment.centerRight,
                  border: pw.TableBorder.all(
                    color: PdfColor.fromHex('#CFCFCF'),
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Detailed Entries',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.TableHelper.fromTextArray(
                  headers: const [
                    'Date',
                    'Bus',
                    'Driver',
                    'Station',
                    'Qty (L)',
                    'Rate (Rs.)',
                    'Total (Rs.)',
                    'Odometer (km)',
                  ],
                  data: _filtered.map((e) {
                    final bus = widget.repo.busById(e.busId);
                    final d = e.date ?? DateTime.now();
                    return [
                      _dateFmt.format(d),
                      bus?.number ?? e.busId,
                      e.driverName,
                      e.station,
                      e.quantity.toStringAsFixed(1),
                      _pdfMoney.format(e.rate),
                      _pdfMoney.format(e.total),
                      e.odometer.toStringAsFixed(0),
                    ];
                  }).toList(),
                  headerDecoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF000000),
                  ),
                  headerStyle: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellAlignment: pw.Alignment.centerRight,
                  border: pw.TableBorder.all(
                    color: PdfColor.fromHex('#CFCFCF'),
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Grand Total Fuel: ${_totalFuel.toStringAsFixed(1)} L   |   Grand Total Amount: ${_pdfMoney.format(_totalAmount)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            );
          },
        ),
      );
      await Printing.layoutPdf(onLayout: (_) async => doc.save());
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
    }
  }

  Widget _stat(String title, String value, {Color? color}) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = _busStats();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Row(
            children: [
              Text(
                'Fuel Management',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              if (_editing != null) ...[
                OutlinedButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.clear),
                  label: const Text('Cancel Edit'),
                ),
                const SizedBox(width: 8),
              ],
              SizedBox(
                width: 140,
                child: DropdownButtonFormField<String>(
                  initialValue: _busFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Bus',
                    isDense: true,
                  ),
                  items:
                      [
                            'All',
                            ...widget.repo.buses.map((b) => b.number).toList(),
                          ]
                          .map(
                            (b) => DropdownMenuItem(value: b, child: Text(b)),
                          )
                          .toList(),
                  onChanged: (v) => setState(() => _busFilter = v ?? 'All'),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: widget.canWrite ? _save : null,
                icon: _editing == null
                    ? const Icon(Icons.add)
                    : const Icon(Icons.save),
                label: Text(
                  _editing == null ? 'Add Fuel Entry' : 'Update Entry',
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _exportPdf,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('PDF'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedBusNumber,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Select Bus',
                          ),
                          items: widget.repo.buses
                              .map(
                                (b) => DropdownMenuItem(
                                  value: b.number,
                                  child: Text(b.number),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            setState(() {
                              _selectedBusNumber = v;
                              _busNumberCtrl.text = v ?? '';
                              final bus = widget.repo.buses.firstWhere(
                                (b) => b.number == v,
                                orElse: () => widget.repo.buses.first,
                              );
                              _driverCtrl.text = widget.repo.driverNameForBus(
                                bus.id,
                              );
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _busNumberCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Bus Number (auto)',
                          ),
                          readOnly: true,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _driverCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Assigned Driver (auto)',
                          ),
                          readOnly: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _stationCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Fuel Station',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _fuelType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Fuel Type',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Diesel',
                              child: Text('Diesel'),
                            ),
                            DropdownMenuItem(
                              value: 'Petrol',
                              child: Text('Petrol'),
                            ),
                            DropdownMenuItem(value: 'CNG', child: Text('CNG')),
                          ],
                          onChanged: (v) =>
                              setState(() => _fuelType = v ?? 'Diesel'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                              initialDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setState(() {
                                _fuelDateCtrl.text = DateFormat(
                                  'dd MMM yyyy',
                                ).format(picked);
                              });
                            }
                          },
                          child: AbsorbPointer(
                            child: TextField(
                              controller: _fuelDateCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Fuel Date',
                                suffixIcon: Icon(Icons.calendar_today),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _qtyCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Quantity (L)',
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _rateCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Rate (₹)',
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _odoCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Odometer (km)',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _paymentMode,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Payment Mode',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Cash',
                              child: Text('Cash'),
                            ),
                            DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                            DropdownMenuItem(
                              value: 'Bank Transfer',
                              child: Text('Bank Transfer'),
                            ),
                            DropdownMenuItem(
                              value: 'Cheque',
                              child: Text('Cheque'),
                            ),
                          ],
                          onChanged: (v) => _paymentMode = v ?? 'Cash',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: TextEditingController(
                            text:
                                '₹${((double.tryParse(_qtyCtrl.text) ?? 0) * (double.tryParse(_rateCtrl.text) ?? 0)).toStringAsFixed(0)}',
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Total Amount (auto)',
                          ),
                          readOnly: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'Receipt No.',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total: ₹${((double.tryParse(_qtyCtrl.text) ?? 0) * (double.tryParse(_rateCtrl.text) ?? 0)).toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _stat('Total Entries', '${widget.repo.fuelEntries.length}'),
              _stat('Total Fuel', '${_totalFuel.toStringAsFixed(1)} L'),
              _stat(
                'Total Amount',
                _money.format(_totalAmount),
                color: const Color(0xFF1F3864),
              ),
              _stat('Avg Rate/L', _money.format(_avgRate)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Bus-wise Summary',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 8),
          if (stats.isEmpty)
            const Center(child: Text('No fuel data yet.'))
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Bus')),
                  DataColumn(label: Text('Entries')),
                  DataColumn(label: Text('Fuel (L)')),
                  DataColumn(label: Text('Amount (₹)')),
                  DataColumn(label: Text('Avg/Entry (₹)')),
                  DataColumn(label: Text('Avg Km/L')),
                ],
                rows: stats.entries.map((e) {
                  final s = e.value;
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          e.key,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text(s['count'].toString())),
                      DataCell(Text((s['qty'] as double).toStringAsFixed(1))),
                      DataCell(Text(_money.format(s['total'] as double))),
                      DataCell(Text(_money.format(s['avgPerEntry'] as double))),
                      DataCell(
                        Text(
                          (s['mileage'] as double?)?.toStringAsFixed(1) ?? '-',
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Fuel Entries ${_busFilter != 'All' ? '– $_busFilter' : ''}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 300,
            child: _filtered.isEmpty
                ? const Center(child: Text('No fuel entries found.'))
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Bus')),
                        DataColumn(label: Text('Driver')),
                        DataColumn(label: Text('Station')),
                        DataColumn(label: Text('Qty (L)')),
                        DataColumn(label: Text('Rate (₹)')),
                        DataColumn(label: Text('Total (₹)')),
                        DataColumn(label: Text('Odometer (km)')),
                        DataColumn(label: Text('Mode')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: _filtered.map((e) {
                        final bus = widget.repo.busById(e.busId);
                        return DataRow(
                          cells: [
                            DataCell(
                              Text(_dateFmt.format(e.date ?? DateTime.now())),
                            ),
                            DataCell(Text(bus?.number ?? e.busId)),
                            DataCell(Text(e.driverName)),
                            DataCell(Text(e.station)),
                            DataCell(Text(e.quantity.toStringAsFixed(1))),
                            DataCell(Text(_money.format(e.rate))),
                            DataCell(Text(_money.format(e.total))),
                            DataCell(Text(e.odometer.toStringAsFixed(0))),
                            DataCell(Text(e.paymentMode)),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18),
                                    onPressed: widget.canWrite
                                        ? () => _edit(e)
                                        : null,
                                    tooltip: 'Edit',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    onPressed: widget.canDelete
                                        ? () => _delete(e)
                                        : null,
                                    tooltip: 'Delete',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MAINTENANCE TAB
// ============================================================
class _MaintenanceTab extends StatefulWidget {
  const _MaintenanceTab({
    required this.repo,
    this.canWrite = true,
    this.canDelete = true,
  });
  final BusFleetRepository repo;
  final bool canWrite;
  final bool canDelete;
  @override
  State<_MaintenanceTab> createState() => _MaintenanceTabState();
}

class _MaintenanceTabState extends State<_MaintenanceTab> {
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _odometerCtrl = TextEditingController();
  final _workshopCtrl = TextEditingController();
  String? _selectedBusId;
  String _type = 'Service';
  DateTime? _nextServiceDate;

  void _add() {
    if (_selectedBusId == null || _descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select bus and enter description.')),
      );
      return;
    }
    widget.repo.addMaintenance(
      MaintenanceRecord(
        id: 'm${DateTime.now().millisecondsSinceEpoch}',
        busId: _selectedBusId!,
        date: DateTime.now(),
        type: _type,
        description: _descCtrl.text.trim(),
        workshop: _workshopCtrl.text.trim(),
        amount: double.tryParse(_amountCtrl.text.trim()) ?? 0,
        odometer: double.tryParse(_odometerCtrl.text.trim()) ?? 0,
        nextServiceDate: _nextServiceDate,
      ),
    );
    _descCtrl.clear();
    _amountCtrl.clear();
    _odometerCtrl.clear();
    _workshopCtrl.clear();
    setState(() {
      _selectedBusId = null;
      _type = 'Service';
      _nextServiceDate = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Maintenance record added.')));
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Maintenance Records',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedBusId,
                  decoration: const InputDecoration(labelText: 'Select Bus *'),
                  items: repo.buses
                      .map(
                        (b) => DropdownMenuItem(
                          value: b.id,
                          child: Text('${b.number} — ${b.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedBusId = v),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'Service', child: Text('Service')),
                    DropdownMenuItem(value: 'Repair', child: Text('Repair')),
                    DropdownMenuItem(
                      value: 'Inspection',
                      child: Text('Inspection'),
                    ),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _type = v ?? 'Service'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _nextServiceDate = d);
                },
                icon: const Icon(Icons.calendar_today),
                label: const Text('Next Service'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(labelText: 'Description *'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _workshopCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Workshop / Vendor',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _odometerCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Odometer (km)'),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FilledButton(
                  onPressed: widget.canWrite ? _add : null,
                  child: const Text('Add Record'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Bus')),
                  DataColumn(label: Text('Type')),
                  DataColumn(label: Text('Description')),
                  DataColumn(label: Text('Workshop')),
                  DataColumn(label: Text('Amount (₹)')),
                  DataColumn(label: Text('Odometer')),
                  DataColumn(label: Text('Next Service')),
                  DataColumn(label: Text('Action')),
                ],
                rows: repo.maintenanceRecords.reversed.map((m) {
                  final bus = repo.busById(m.busId);
                  return DataRow(
                    cells: [
                      DataCell(
                        Text('${m.date.day}/${m.date.month}/${m.date.year}'),
                      ),
                      DataCell(Text(bus?.number ?? m.busId)),
                      DataCell(Text(m.type)),
                      DataCell(Text(m.description)),
                      DataCell(Text(m.workshop.isEmpty ? '—' : m.workshop)),
                      DataCell(
                        Text(
                          NumberFormat.currency(
                            locale: 'en_IN',
                            symbol: '₹',
                            decimalDigits: 0,
                          ).format(m.amount),
                        ),
                      ),
                      DataCell(Text(m.odometer.toStringAsFixed(0))),
                      DataCell(
                        Text(
                          m.nextServiceDate != null
                              ? '${m.nextServiceDate!.day}/${m.nextServiceDate!.month}/${m.nextServiceDate!.year}'
                              : '—',
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                size: 18,
                                color: Colors.red,
                              ),
                              onPressed: widget.canDelete
                                  ? () => repo.deleteMaintenance(m.id)
                                  : null,
                              tooltip: 'Delete',
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BUS DETAIL VIEW
// ============================================================
class _BusDetailView extends StatelessWidget {
  const _BusDetailView({required this.bus, required this.onBack});
  final BusRecord bus;
  final VoidCallback onBack;
  static final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final _dateFmt = DateFormat('dd MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final repo = BusFleetRepository.instance;
    final driverName = repo.driverNameForBus(bus.id);
    final assignment = repo.assignmentForBus(bus.id);
    final fuel = repo.fuelForBus(bus.id);
    final totalFuel = repo.totalFuelExpense(bus.id);
    final totalQty = repo.totalFuelQty(bus.id);
    final mileage = repo.averageMileage(bus.id);
    final maint = repo.maintenanceForBus(bus.id);
    final maintTotal = repo.totalMaintenanceExpense(bus.id);
    final docs = repo.documentsForBus(bus.id);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back'),
              ),
              const SizedBox(width: 12),
              Text(
                'Bus Details — ${bus.number}',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section('Bus Overview', [
                    'Bus Number: ${bus.number}',
                    'Bus Name: ${bus.name}',
                    'Model: ${bus.model}',
                    'Brand: ${bus.brand.isEmpty ? '—' : bus.brand}',
                    'Seating Capacity: ${bus.capacity}',
                    'Fuel Type: ${bus.fuelType}',
                    'Registration: ${bus.registration.isEmpty ? '—' : bus.registration}',
                    'Chassis: ${bus.chassis.isEmpty ? '—' : bus.chassis}',
                    'Engine: ${bus.engine.isEmpty ? '—' : bus.engine}',
                    'Status: ${bus.status}',
                    'Current Odometer: ${bus.currentOdometer.toStringAsFixed(0)} km',
                    'Fuel Tank Capacity: ${bus.fuelTankCapacity.toStringAsFixed(0)} L',
                    'Purchase Price: ${_money.format(bus.purchasePrice)}',
                  ]),
                  const SizedBox(height: 12),
                  _section('Assigned Driver', [
                    'Current Driver: $driverName',
                    'Assignment Route: ${assignment?.route ?? '-'}',
                    'Shift: Full Day',
                    'Assignment Start: ${assignment != null && assignment.startDate != null ? _dateFmt.format(assignment.startDate!) : '-'}',
                  ]),
                  const SizedBox(height: 12),
                  _section('Fuel Summary', [
                    'Total Fuel Filled: ${totalQty.toStringAsFixed(1)} L',
                    'Total Fuel Expense: ${_money.format(totalFuel)}',
                    'Average Mileage: ${mileage == null ? 'Not Available' : '${mileage.toStringAsFixed(2)} km/L'}',
                    'Fuel Entries: ${fuel.length}',
                  ]),
                  const SizedBox(height: 12),
                  _section('Maintenance Summary', [
                    'Total Maintenance Records: ${maint.length}',
                    'Total Maintenance Expense: ${_money.format(maintTotal)}',
                    'Last Service: ${maint.isNotEmpty ? '${maint.first.date.day}/${maint.first.date.month}/${maint.first.date.year}' : '—'}',
                  ]),
                  const SizedBox(height: 12),
                  _section('Documents', [
                    ...docs.map(
                      (d) =>
                          '${d.name} (${d.expiryDate != null ? _dateFmt.format(d.expiryDate!) : 'No expiry'})',
                    ),
                    if (docs.isEmpty) 'No documents uploaded.',
                  ]),
                  const SizedBox(height: 12),
                  _section(
                    'Fuel History',
                    fuel.isEmpty
                        ? ['No fuel entries yet.']
                        : fuel
                              .take(10)
                              .map(
                                (f) =>
                                    '${_dateFmt.format(f.date ?? DateTime.now())} — ${f.quantity.toStringAsFixed(1)} L @ ${_money.format(f.rate)} = ${_money.format(f.total)}',
                              )
                              .toList(),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    'Maintenance History',
                    maint.isEmpty
                        ? ['No maintenance records yet.']
                        : maint
                              .map(
                                (m) =>
                                    '${_dateFmt.format(m.date)} — ${m.type}: ${m.description} (${_money.format(m.amount)})',
                              )
                              .toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<String> lines) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            ...lines.map(
              (l) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(l),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
