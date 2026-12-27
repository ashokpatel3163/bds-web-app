import 'package:flutter/material.dart';

class DriverManagementPage extends StatefulWidget {
  const DriverManagementPage({super.key});

  @override
  State<DriverManagementPage> createState() => _DriverManagementPageState();
}

class _DriverManagementPageState extends State<DriverManagementPage> {
  final _drivers = <Map<String, dynamic>>[
    {'name': 'Ramesh Kumar', 'mobile': '9876543210', 'license': 'DL-012345', 'expiry': '2027-05-10', 'status': 'Active', 'assignedBus': 'BUS-01'},
    {'name': 'Suresh Singh', 'mobile': '9876543211', 'license': 'DL-067890', 'expiry': '2026-12-15', 'status': 'Active', 'assignedBus': 'BUS-02'},
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Driver Management', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              FilledButton.icon(onPressed: () => _add(context), icon: const Icon(Icons.person_add), label: const Text('Add Driver')),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Driver Name')),
                  DataColumn(label: Text('Mobile')),
                  DataColumn(label: Text('License')),
                  DataColumn(label: Text('License Expiry')),
                  DataColumn(label: Text('Assigned Bus')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Action')),
                ],
                rows: _drivers.map((d) {
                  return DataRow(cells: [
                    DataCell(Text(d['name'])),
                    DataCell(Text(d['mobile'])),
                    DataCell(Text(d['license'])),
                    DataCell(Text(d['expiry'])),
                    DataCell(Text(d['assignedBus'])),
                    DataCell(Text(d['status'])),
                    DataCell(Row(
                      children: [
                        IconButton(icon: const Icon(Icons.edit), onPressed: () => _add(context, existing: d)),
                        IconButton(icon: const Icon(Icons.delete), onPressed: () => setState(() => _drivers.remove(d))),
                      ],
                    )),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context, {Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name'] ?? '');
    final mobileCtrl = TextEditingController(text: existing?['mobile'] ?? '');
    final licCtrl = TextEditingController(text: existing?['license'] ?? '');
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Driver' : 'Edit Driver'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Driver Name')),
              const SizedBox(height: 8),
              TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile Number')),
              const SizedBox(height: 8),
              TextField(controller: licCtrl, decoration: const InputDecoration(labelText: 'License Number')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (res != true) return;
    setState(() {
      if (existing == null) {
        _drivers.add({'name': nameCtrl.text, 'mobile': mobileCtrl.text, 'license': licCtrl.text, 'expiry': '2027-01-01', 'status': 'Active', 'assignedBus': 'Unassigned'});
      } else {
        existing['name'] = nameCtrl.text;
        existing['mobile'] = mobileCtrl.text;
        existing['license'] = licCtrl.text;
      }
    });
  }
}
