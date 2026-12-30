import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../common/pdf_fonts.dart';
import '../../common/pdf_logo.dart';

class FuelEntryPage extends StatefulWidget {
  const FuelEntryPage({super.key});

  @override
  State<FuelEntryPage> createState() => _FuelEntryPageState();
}

class _FuelEntryPageState extends State<FuelEntryPage> {
  final _entries = <Map<String, dynamic>>[];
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

  Future<void> _add({Map<String, dynamic>? edit}) async {
    final e = edit;
    final busCtrl = TextEditingController(text: e?['bus'] ?? '');
    final driverCtrl = TextEditingController(text: e?['driver'] ?? '');
    final stationCtrl = TextEditingController(text: e?['station'] ?? '');
    final qtyCtrl = TextEditingController(
      text: e?['qty'] != null ? (e!['qty'] as double).toStringAsFixed(1) : '',
    );
    final rateCtrl = TextEditingController(
      text: e?['rate'] != null ? (e!['rate'] as double).toStringAsFixed(2) : '',
    );
    final odometerCtrl = TextEditingController(
      text: e?['odometer'] != null
          ? (e!['odometer'] as double).toStringAsFixed(0)
          : '',
    );
    double total =
        (double.tryParse(qtyCtrl.text) ?? 0) *
        (double.tryParse(rateCtrl.text) ?? 0);
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(edit == null ? 'Add Fuel Entry' : 'Edit Fuel Entry'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: busCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Bus Number *',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: driverCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Driver Name *',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: stationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Fuel Station',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: qtyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Quantity (L) *',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setSt(
                      () => total =
                          (double.tryParse(qtyCtrl.text) ?? 0) *
                          (double.tryParse(rateCtrl.text) ?? 0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: rateCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Price Per Litre (₹) *',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setSt(
                      () => total =
                          (double.tryParse(qtyCtrl.text) ?? 0) *
                          (double.tryParse(rateCtrl.text) ?? 0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: odometerCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Odometer Reading (km)',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'Total Amount: ',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Text(
                          _money.format(total),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.blue.shade800,
                          ),
                        ),
                      ],
                    ),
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
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (res != true) return;
    final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
    final rate = double.tryParse(rateCtrl.text.trim()) ?? 0;
    if (busCtrl.text.trim().isEmpty ||
        driverCtrl.text.trim().isEmpty ||
        qty <= 0 ||
        rate <= 0)
      return;
    setState(() {
      if (edit == null) {
        _entries.add({
          'bus': busCtrl.text.trim(),
          'driver': driverCtrl.text.trim(),
          'station': stationCtrl.text.trim(),
          'qty': qty,
          'rate': rate,
          'total': qty * rate,
          'odometer': double.tryParse(odometerCtrl.text.trim()) ?? 0,
          'date': DateTime.now(),
        });
      } else {
        edit['bus'] = busCtrl.text.trim();
        edit['driver'] = driverCtrl.text.trim();
        edit['station'] = stationCtrl.text.trim();
        edit['qty'] = qty;
        edit['rate'] = rate;
        edit['total'] = qty * rate;
        edit['odometer'] = double.tryParse(odometerCtrl.text.trim()) ?? 0;
      }
    });
  }

  void _delete(int index) {
    setState(() => _entries.removeAt(index));
  }

  List<Map<String, dynamic>> get _filtered {
    if (_busFilter == 'All') return List.of(_entries);
    return _entries.where((e) => e['bus'] == _busFilter).toList();
  }

  Map<String, dynamic> get _busStats {
    final byBus = <String, Map<String, dynamic>>{};
    for (final e in _entries) {
      final b = e['bus'] as String;
      byBus.putIfAbsent(
        b,
        () => {'qty': 0.0, 'total': 0.0, 'count': 0, 'odo': <double>[]},
      );
      final s = byBus[b]!;
      s['qty'] = (s['qty'] as double) + (e['qty'] as double);
      s['total'] = (s['total'] as double) + (e['total'] as double);
      s['count'] = (s['count'] as int) + 1;
      final odo = (e['odometer'] as double);
      if (odo > 0) (s['odo'] as List<double>).add(odo);
    }
    final result = <String, dynamic>{};
    for (final entry in byBus.entries) {
      final s = entry.value;
      final odoList = s['odo'] as List<double>;
      double avgKmpl = 0;
      if (odoList.length >= 2) {
        odoList.sort();
        final diff = odoList.last - odoList.first;
        final used = (s['qty'] as double);
        if (used > 0 && diff > 0) avgKmpl = diff / used;
      }
      result[entry.key] = {
        'qty': s['qty'] as double,
        'total': s['total'] as double,
        'count': s['count'] as int,
        'avgPerEntry': ((s['total'] as double) / (s['count'] as int)),
        'avgKmpl': avgKmpl,
      };
    }
    return result;
  }

  double get _totalFuel =>
      _entries.fold<double>(0, (s, e) => s + (e['total'] as double));
  double get _totalQty =>
      _entries.fold<double>(0, (s, e) => s + (e['qty'] as double));
  double get _avgRate => _totalQty > 0 ? _totalFuel / _totalQty : 0;

  Future<void> _exportPdf() async {
    final doc = pw.Document(theme: await PdfFonts.theme());
    final logo = await PdfLogo.load();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context c) {
          final busStats = _busStats;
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
              pw.SizedBox(height: 8),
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
                      'Total Entries: ${_entries.length}',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      'Total Fuel: ${_totalQty.toStringAsFixed(1)} L',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      'Total Amount: ${_pdfMoney.format(_totalFuel)}',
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
                data: busStats.entries.map((e) {
                  final s = e.value;
                  return [
                    e.key,
                    s['count'].toString(),
                    (s['qty'] as double).toStringAsFixed(1),
                    _pdfMoney.format(s['total'] as double),
                    _pdfMoney.format(s['avgPerEntry'] as double),
                    (s['avgKmpl'] as double).toStringAsFixed(1),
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
                border: pw.TableBorder.all(color: PdfColor.fromHex('#CFCFCF')),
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
                  final d = e['date'] as DateTime;
                  return [
                    _dateFmt.format(d),
                    e['bus'] as String,
                    e['driver'] as String,
                    e['station'] as String,
                    (e['qty'] as double).toStringAsFixed(1),
                    _pdfMoney.format(e['rate'] as double),
                    _pdfMoney.format(e['total'] as double),
                    (e['odometer'] as double).toStringAsFixed(0),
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
                border: pw.TableBorder.all(color: PdfColor.fromHex('#CFCFCF')),
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                'Grand Total Fuel: ${_totalQty.toStringAsFixed(1)} L   |   Grand Total Amount: ${_pdfMoney.format(_totalFuel)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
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
    final busStats = _busStats;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Fuel / Diesel Management',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              DropdownButtonFormField<String>(
                value: _busFilter,
                decoration: const InputDecoration(
                  labelText: 'Filter by Bus',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                items:
                    [
                          'All',
                          ..._entries
                              .map((e) => e['bus'] as String)
                              .toSet()
                              .toList()
                            ..sort(),
                        ]
                        .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                        .toList(),
                onChanged: (v) => setState(() => _busFilter = v ?? 'All'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _add,
                icon: const Icon(Icons.add),
                label: const Text('Add Fuel Entry'),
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
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _stat('Total Entries', '${_entries.length}'),
              _stat('Total Fuel', '${_totalQty.toStringAsFixed(1)} L'),
              _stat(
                'Total Amount',
                _money.format(_totalFuel),
                color: const Color(0xFF1F3864),
              ),
              _stat('Avg Rate/L', _money.format(_avgRate)),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Bus-wise Summary',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (busStats.isEmpty)
            const Center(child: Text('No fuel entries yet.'))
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
                rows: busStats.entries.map((e) {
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
                        Text((s['avgKmpl'] as double).toStringAsFixed(1)),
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
          Expanded(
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
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: _filtered.map((e) {
                        final idx = _entries.indexOf(e);
                        return DataRow(
                          cells: [
                            DataCell(
                              Text(_dateFmt.format(e['date'] as DateTime)),
                            ),
                            DataCell(Text(e['bus'] as String)),
                            DataCell(Text(e['driver'] as String)),
                            DataCell(Text(e['station'] as String)),
                            DataCell(
                              Text((e['qty'] as double).toStringAsFixed(1)),
                            ),
                            DataCell(Text(_money.format(e['rate'] as double))),
                            DataCell(Text(_money.format(e['total'] as double))),
                            DataCell(
                              Text(
                                (e['odometer'] as double).toStringAsFixed(0),
                              ),
                            ),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18),
                                    onPressed: () => _add(edit: e),
                                    tooltip: 'Edit',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _delete(idx),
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
