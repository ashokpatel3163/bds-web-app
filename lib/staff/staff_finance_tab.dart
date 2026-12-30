import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../common/pdf_fonts.dart';
import '../../common/pdf_logo.dart';

import './staff_attendance_edit_store.dart';
import './staff_repository.dart';

/// Finance tab for staff/teacher profile: attendance-based salary calc + month-wise paid/due.
class StaffFinanceTab extends StatefulWidget {
  const StaffFinanceTab({super.key, required this.repo, required this.member});

  final StaffRepository repo;
  final StaffMember member;

  @override
  State<StaffFinanceTab> createState() => _StaffFinanceTabState();
}

class _StaffFinanceTabState extends State<StaffFinanceTab> {
  static final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '\u20B9',
    decimalDigits: 0,
  );
  static final _pdfMoney = NumberFormat.currency(
    locale: 'en_IN',
    symbol: 'Rs.',
    decimalDigits: 0,
  );
  static final _ymd = DateFormat('yyyy-MM-dd');
  static final _mon = DateFormat('MMM yyyy');
  static final _dmy = DateFormat('dd MMM yyyy');

  bool _loading = true;
  String? _error;
  List<StaffAttendanceRow> _attendance = [];
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  // Local payment records (frontend-only, per staff member).
  final List<Map<String, dynamic>> _payments = [];

  // Date filters for PDF report.
  DateTime? _fromDate;
  DateTime? _toDate;
  String _quickFilter = 'All Time';
  bool _pdfLoading = false;

  double get _monthlySalary {
    final raw = widget.member.monthlySalary.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(raw) ?? 0;
  }

  int get _daysInMonth =>
      DateUtils.getDaysInMonth(_selectedYear, _selectedMonth);

  List<StaffAttendanceRow> get _monthAttendance {
    return _attendance.where((a) {
      final d = DateTime.tryParse(a.workDate);
      return d != null && d.year == _selectedYear && d.month == _selectedMonth;
    }).toList()..sort((a, b) => a.workDate.compareTo(b.workDate));
  }

  int? _breakdownCacheYear;
  int? _breakdownCacheMonth;
  Map<String, dynamic>? _breakdownCache;

  /// Computes attendance breakdown for the selected month (cached per month):
  /// - Sundays always count as paid days (no deduction)
  /// - Present / Half Day / CL / Leave from edits or attendance records
  Map<String, dynamic> get _attendanceBreakdown {
    if (_breakdownCacheYear == _selectedYear &&
        _breakdownCacheMonth == _selectedMonth &&
        _breakdownCache != null) {
      return _breakdownCache!;
    }

    final monthDays = _daysInMonth;
    final vendorCode = widget.member.employeeId.isNotEmpty
        ? widget.member.employeeId
        : widget.member.id;
    final edits = StaffAttendanceEditStore.editsFor(vendorCode);

    // Index attendance rows by ymd date string for O(1) lookup.
    final byDate = <String, StaffAttendanceRow>{};
    for (final row in _monthAttendance) {
      final d = row.workDate.length >= 10
          ? row.workDate.substring(0, 10)
          : row.workDate;
      if (d.isNotEmpty) byDate[d] = row;
    }

    int presentDays = 0;
    int halfDays = 0;
    int clDays = 0;
    int leaveDays = 0;
    int sundays = 0;

    for (var day = 1; day <= monthDays; day++) {
      final date = DateTime(_selectedYear, _selectedMonth, day);
      final ymd =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final isSunday = date.weekday == DateTime.sunday;

      if (isSunday) {
        sundays++;
        continue;
      }

      final edited = edits[ymd];
      if (edited != null) {
        switch (edited) {
          case 'Present':
            presentDays++;
            break;
          case 'Half Day':
            halfDays++;
            break;
          case 'CL':
            clDays++;
            break;
          case 'Leave':
            leaveDays++;
            break;
        }
        continue;
      }

      final row = byDate[ymd];
      if (row != null && row.checkInAt != null) {
        presentDays++;
      }
    }

    final result = {
      'presentDays': presentDays,
      'halfDays': halfDays,
      'clDays': clDays,
      'leaveDays': leaveDays,
      'sundays': sundays,
      'totalPaidDays': presentDays + (halfDays * 0.5) + sundays,
    };

    _breakdownCacheYear = _selectedYear;
    _breakdownCacheMonth = _selectedMonth;
    _breakdownCache = result;
    return result;
  }

  int get _presentDaysCount =>
      _attendanceBreakdown['presentDays'] as int;
  int get _halfDaysCount => _attendanceBreakdown['halfDays'] as int;
  int get _clDaysCount => _attendanceBreakdown['clDays'] as int;
  int get _leaveDaysCount => _attendanceBreakdown['leaveDays'] as int;
  int get _sundaysCount => _attendanceBreakdown['sundays'] as int;
  double get _totalPaidDays =>
      _attendanceBreakdown['totalPaidDays'] as double;

  double get _expectedSalary =>
      _monthlySalary * _totalPaidDays / _daysInMonth;
  double get _paidTotal =>
      _payments.fold<double>(0, (s, p) => s + (p['amount'] as double));
  double get _due => _expectedSalary - _paidTotal;

  List<Map<String, dynamic>> get _monthPayments {
    return _payments.where((p) {
      final d = p['date'] as DateTime;
      return d.year == _selectedYear && d.month == _selectedMonth;
    }).toList()..sort(
      (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime),
    );
  }

  /// Payments within the selected date range, oldest to newest.
  List<Map<String, dynamic>> get _rangePayments {
    return _payments.where((p) {
      final d = p['date'] as DateTime;
      if (_fromDate != null && d.isBefore(_fromDate!)) return false;
      if (_toDate != null && d.isAfter(_toDate!)) return false;
      return true;
    }).toList()..sort(
      (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime),
    );
  }

  double get _rangeTotal =>
      _rangePayments.fold<double>(0, (s, p) => s + (p['amount'] as double));

  String get _rangeLabel {
    if (_quickFilter == 'All Time' && _fromDate == null && _toDate == null) {
      return 'All Time';
    }
    final from = _fromDate != null ? _dmy.format(_fromDate!) : '-';
    final to = _toDate != null ? _dmy.format(_toDate!) : '-';
    return '$from - $to';
  }

  String get _pdfFileName {
    final name = widget.member.fullName.replaceAll(' ', '_');
    final range = (_fromDate != null || _toDate != null)
        ? '_${_fromDate != null ? _ymd.format(_fromDate!) : 'start'}_to_${_toDate != null ? _ymd.format(_toDate!) : 'end'}'
        : '';
    return 'Salary_Statement_${name}$range.pdf';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.repo.fetchStaffAttendance(widget.member.id);
      setState(() {
        _attendance = rows;
        _breakdownCache = null;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _recordPayment() async {
    final amtCtrl = TextEditingController();
    final modeCtrl = TextEditingController(text: 'Cash');
    final receiptCtrl = TextEditingController();
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Salary Payment'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amtCtrl,
                decoration: const InputDecoration(
                  labelText: 'Amount paid (\u20B9)',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: modeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Payment Mode',
                  hintText: 'e.g. Cash / Bank / UPI',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: receiptCtrl,
                decoration: const InputDecoration(
                  labelText: 'Transaction / Receipt ID (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Record'),
          ),
        ],
      ),
    );
    if (res != true) return;
    final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
    if (amt <= 0) return;
    setState(
      () => _payments.add({
        'amount': amt,
        'date': DateTime.now(),
        'note': 'Salary payment',
        'mode': modeCtrl.text.trim().isNotEmpty ? modeCtrl.text.trim() : 'Cash',
        'receiptId': receiptCtrl.text.trim().isNotEmpty
            ? receiptCtrl.text.trim()
            : '-',
      }),
    );
  }

  Future<void> _applyQuickFilter(String filter) async {
    setState(() {
      _quickFilter = filter;
      if (filter == 'All Time') {
        _fromDate = null;
        _toDate = null;
        return;
      }
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      switch (filter) {
        case 'This Month':
          _fromDate = DateTime(now.year, now.month, 1);
          _toDate = today;
          break;
        case 'Last Month':
          {
            final last = DateTime(now.year, now.month - 1, 1);
            _fromDate = DateTime(last.year, last.month, 1);
            _toDate = DateTime(
              last.year,
              last.month,
              DateUtils.getDaysInMonth(last.year, last.month),
            );
            break;
          }
        case 'Last 3 Months':
          {
            final start = DateTime(now.year, now.month - 2, 1);
            _fromDate = DateTime(start.year, start.month, 1);
            _toDate = today;
            break;
          }
        case 'This Year':
          _fromDate = DateTime(now.year, 1, 1);
          _toDate = today;
          break;
      }
    });
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      final day = DateTime(picked.year, picked.month, picked.day);
      setState(() {
        _quickFilter = 'Custom';
        if (isFrom) {
          _fromDate = day;
          if (_toDate != null && day.isAfter(_toDate!)) {
            _toDate = day;
          }
        } else {
          _toDate = day;
          if (_fromDate != null && day.isBefore(_fromDate!)) {
            _fromDate = day;
          }
        }
      });
    }
  }

  Future<void> _clearDateFilters() async {
    setState(() {
      _quickFilter = 'All Time';
      _fromDate = null;
      _toDate = null;
    });
  }

  Future<void> _exportPdf() async {
    setState(() => _pdfLoading = true);
    try {
final doc = pw.Document(theme: await PdfFonts.theme());
    final logo = await PdfLogo.load();
    final schoolName = 'BLOOMING DALES SR. SEC. SCHOOL RAMSEEN';
      final staffId = widget.member.employeeId.isNotEmpty
          ? widget.member.employeeId
          : widget.member.id;
      final rangeStr = _rangeLabel;
      final now = DateTime.now();

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 40),
          build: (pw.Context c) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // ============ SCHOOL HEADER ============
                pw.Row(
                  children: [
                    pw.Image(logo, width: 60, height: 60, fit: pw.BoxFit.contain),
                    pw.SizedBox(width: 12),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            schoolName,
                            style: pw.TextStyle(
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'Ramseen',
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                          pw.Text(
                            'STAFF SALARY PAYMENT STATEMENT',
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.Divider(),
                pw.Row(children: [
                  pw.Expanded(child: pw.Text('Report Period: $rangeStr')),
                  pw.Expanded(child: pw.Text('Generated: ${_dmy.format(now)}')),
                ]),
                pw.SizedBox(height: 6),

                // ============ STAFF INFO ============
                pw.Text('Staff Details', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                _pdfRow('Staff Name', widget.member.fullName),
                _pdfRow('Staff ID', staffId),
                _pdfRow('Designation', widget.member.designation.isNotEmpty ? widget.member.designation : '-'),
                _pdfRow('Monthly Salary', _pdfMoney.format(_monthlySalary)),
                _pdfRow('Present Days', '$_presentDaysCount'),
                _pdfRow('Half Days', '$_halfDaysCount'),
                _pdfRow('CL', '$_clDaysCount'),
                _pdfRow('Leave', '$_leaveDaysCount'),
                _pdfRow('Sundays', '$_sundaysCount'),
                _pdfRow('Total Paid Days', '${_totalPaidDays.toStringAsFixed(1)}'),
                pw.SizedBox(height: 6),

                // ============ PAYMENT TABLE ============
                pw.Text(
                  'Salary Payment History',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromInt(0xFF0F172A),
                  ),
                ),
                pw.SizedBox(height: 8),
                if (_rangePayments.isEmpty)
                  pw.Container(
                    padding: const pw.EdgeInsets.all(20),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF5F7FA),
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(
                        color: PdfColor.fromInt(0xFFE2E8F0),
                      ),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'No salary payments found for the selected period.',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromInt(0xFF64748B),
                        ),
                      ),
                    ),
                  )
                else
                  pw.TableHelper.fromTextArray(
                    headers: const [
                      'S.No.',
                      'Payment Date',
                      'Salary Month',
                      'Salary Amount',
                      'Payment Mode',
                      'Receipt ID',
                    ],
data: _rangePayments.asMap().entries.map((entry) {
                     final p = entry.value;
                     final d = p['date'] as DateTime;
                     return [
                       (entry.key + 1).toString(),
                       _dmy.format(d),
                       _mon.format(d),
                       _pdfMoney.format(p['amount'] as double),
                       p['mode'] as String? ?? 'Cash',
                       p['receiptId'] as String? ?? '-',
                     ];
                   }).toList(),
                    headerStyle: pw.TextStyle(
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 9,
                    ),
                    headerDecoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFF000000),
                    ),
                    cellStyle: pw.TextStyle(fontSize: 8.5),
cellAlignment: pw.Alignment.centerLeft,
                  cellAlignments: {1: pw.Alignment.centerRight},
                    cellPadding: const pw.EdgeInsets.all(6),
                    border: pw.TableBorder.all(
                      color: PdfColor.fromInt(0xFFCBD5E1),
                      width: 0.5,
                    ),
                  ),
                pw.SizedBox(height: 16),

// ============ ATTENDANCE BREAKDOWN ============
                pw.Text('Attendance Breakdown', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                pw.TableHelper.fromTextArray(
                  headers: const ['Present', 'Half Day', 'CL', 'Leave', 'Sundays', 'Total Paid Days'],
                  data: [
                    [
                      '$_presentDaysCount',
                      '$_halfDaysCount',
                      '$_clDaysCount',
                      '$_leaveDaysCount',
                      '$_sundaysCount',
                      _totalPaidDays.toStringAsFixed(1),
                    ],
                  ],
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                  headerDecoration: pw.BoxDecoration(color: PdfColors.grey300),
                  cellStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                  cellAlignment: pw.Alignment.center,
                  cellPadding: const pw.EdgeInsets.all(8),
                  border: pw.TableBorder.all(color: PdfColor.fromInt(0xFFCBD5E1), width: 0.5),
                ),
                pw.SizedBox(height: 16),

                // ============ SUMMARY ============
                pw.Text('Salary Summary', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                _pdfRow('Total Payments', '${_rangePayments.length}'),
                _pdfRow('Total Salary Paid', _pdfMoney.format(_rangeTotal), bold: true),
                _pdfRow('Pending Salary', _pdfMoney.format(_due), bold: true),
                _pdfRow('Report Period', rangeStr),
                pw.SizedBox(height: 20),
                pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                  pw.Text('Cashier Signature'),
                  pw.Text('Principal Signature'),
                ]),
                pw.SizedBox(height: 8),
                pw.Center(child: pw.Text('Thank You for Choosing BLOOMING DALES SR SEC SCHOOL RAMSEEN', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save(),
        name: _pdfFileName,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _pdfLoading = false);
    }
  }

  pw.Widget _pdfRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(children: [
        pw.SizedBox(width: 150, child: pw.Text('$label:', style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
        pw.Expanded(child: pw.Text(value, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
      ]),
    );
  }

  pw.Widget _infoBox(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF1F5F9),
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 7,
              color: PdfColor.fromInt(0xFF64748B),
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _summaryRow(String label, String value, Color color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 7,
            color: PdfColor.fromInt(0xFF64748B),
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromInt(color.value),
          ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakdownStat(String label, String value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color ?? Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text('Error: $_error'));

    final salary = _monthlySalary;
    final expected = _expectedSalary;
    final paid = _paidTotal;
    final due = _due;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ============ HEADER ============
          Container(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F3864).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF1F3864),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Salary Finance',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.member.fullName}  |  Staff ID: ${widget.member.employeeId.isNotEmpty ? widget.member.employeeId : widget.member.id}',
                            style: themeBody(context).copyWith(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _stat('Monthly Salary', _money.format(salary)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _stat(
                        'Expected Salary',
                        _money.format(expected),
                        color: const Color(0xFF1F3864),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _stat(
                        'Paid',
                        _money.format(paid),
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _stat(
                        'Due',
                        _money.format(due),
                        color: due > 0 ? Colors.red : const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // ============ ATTENDANCE BREAKDOWN ============
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attendance Breakdown',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _breakdownStat(
                        'Present',
                        '$_presentDaysCount',
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _breakdownStat(
                        'Half Days',
                        '$_halfDaysCount',
                        color: const Color(0xFFF59E0B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _breakdownStat(
                        'CL',
                        '$_clDaysCount',
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _breakdownStat(
                        'Leave',
                        '$_leaveDaysCount',
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _breakdownStat(
                        'Sundays',
                        '$_sundaysCount',
                        color: const Color(0xFF1F3864),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _breakdownStat(
                        'Total Paid',
                        '${_totalPaidDays.toStringAsFixed(1)}',
                        color: const Color(0xFF1F3864),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ============ MONTH SELECTION ============
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedYear,
                    decoration: const InputDecoration(
                      labelText: 'Year',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: List.generate(5, (i) => DateTime.now().year - 2 + i)
                        .map(
                          (y) => DropdownMenuItem(value: y, child: Text('$y')),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedYear = v!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedMonth,
                    decoration: const InputDecoration(
                      labelText: 'Month',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: List.generate(12, (i) => i + 1)
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              DateFormat('MMMM').format(DateTime(2021, m)),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedMonth = v!),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ============ DATE FILTERS ============
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Date Filter',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    if (_quickFilter != 'All Time' ||
                        _fromDate != null ||
                        _toDate != null)
                      TextButton(
                        onPressed: _clearDateFilters,
                        child: const Text('Clear Filter'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      [
                            'All Time',
                            'This Month',
                            'Last Month',
                            'Last 3 Months',
                            'This Year',
                            'Custom Range',
                          ]
                          .map(
                            (label) => ChoiceChip(
                              label: Text(
                                label,
                                style: const TextStyle(fontSize: 11),
                              ),
                              selected:
                                  _quickFilter == label ||
                                  (label == 'Custom Range' &&
                                      (_fromDate != null || _toDate != null)),
                              onSelected: (_) {
                                if (label == 'Custom Range') return;
                                _applyQuickFilter(label);
                              },
                              showCheckmark: false,
                              selectedColor: const Color(
                                0xFF1F3864,
                              ).withValues(alpha: 0.1),
                              labelStyle: TextStyle(
                                color:
                                    _quickFilter == label ||
                                        (label == 'Custom Range' &&
                                            (_fromDate != null ||
                                                _toDate != null))
                                    ? const Color(0xFF1F3864)
                                    : Colors.grey.shade700,
                              ),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isFrom: true),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          'From: ${_fromDate != null ? _dmy.format(_fromDate!) : 'Select'}',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isFrom: false),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          'To: ${_toDate != null ? _dmy.format(_toDate!) : 'Select'}',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // ============ ACTIONS & PAYMENT HISTORY ============
          Row(
            children: [
              Text(
                'Payment History',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: _pdfLoading ? null : _exportPdf,
                    icon: _pdfLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('Download Salary PDF'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1F3864),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _recordPayment,
                    icon: const Icon(Icons.add),
                    label: const Text('Record Payment'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_monthPayments.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No salary payments recorded for this month.',
                      style: TextStyle(fontSize: 15, color: Colors.grey),
                    ),
                    Text(
                      'Record your first payment to get started.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Amount')),
                    DataColumn(label: Text('Mode')),
                    DataColumn(label: Text('Receipt ID')),
                    DataColumn(label: Text('Note')),
                  ],
                  rows: _monthPayments
                      .map(
                        (p) => DataRow(
                          cells: [
                            DataCell(Text(_ymd.format(p['date'] as DateTime))),
                            DataCell(
                              Text(_money.format(p['amount'] as double)),
                            ),
                            DataCell(Text(p['mode'] as String? ?? 'Cash')),
                            DataCell(Text(p['receiptId'] as String? ?? '-')),
                            DataCell(Text(p['note'] as String)),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Calculation',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Expected = Monthly Salary × Total Paid Days ÷ Days in Month',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  'Due = Expected − Paid',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_money.format(salary)} × ${_totalPaidDays.toStringAsFixed(1)} ÷ $_daysInMonth = ${_money.format(expected)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_money.format(expected)} − ${_money.format(paid)} = ${_money.format(due)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle themeBody(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  }
}
