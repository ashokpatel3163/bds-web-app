import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../staff/staff_attendance_edit_store.dart';
import '../../staff/staff_repository.dart';

/// Loads [GET /staff-attendance/me] for one staff member (vendorCode).
class StaffAttendanceTab extends StatefulWidget {
  const StaffAttendanceTab({
    super.key,
    required this.repo,
    required this.vendorCode,
  });

  final StaffRepository repo;
  final String vendorCode;

  @override
  State<StaffAttendanceTab> createState() => _StaffAttendanceTabState();
}

class _StaffAttendanceTabState extends State<StaffAttendanceTab> {
  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  _Range _range = _Range.defaultBackend;
  bool _loading = true;
  String? _error;
  List<StaffAttendanceRow> _rows = [];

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
      final String? from;
      final String? to;
      final now = DateTime.now();
      switch (_range) {
        case _Range.defaultBackend:
          from = null;
          to = null;
          break;
        case _Range.week:
          from = _ymd(now.subtract(const Duration(days: 7)));
          to = _ymd(now);
          break;
        case _Range.month:
          from = _ymd(now.subtract(const Duration(days: 30)));
          to = _ymd(now);
          break;
        case _Range.quarter:
          from = _ymd(now.subtract(const Duration(days: 90)));
          to = _ymd(now);
          break;
      }
      final rows = await widget.repo.fetchStaffAttendance(
        widget.vendorCode,
        from: from,
        to: to,
      );
      rows.sort((a, b) => b.workDate.compareTo(a.workDate));
      if (mounted) {
        setState(() {
          _rows = rows;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _editAttendance() async {
    DateTime selectedDate = DateTime.now();
    String status = 'Present';
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSt) {
          return AlertDialog(
            title: const Text('Edit Attendance'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setSt(() => selectedDate = picked);
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  items: const [
                    DropdownMenuItem(value: 'Present', child: Text('Present')),
                    DropdownMenuItem(value: 'Half Day', child: Text('Half Day')),
                    DropdownMenuItem(value: 'CL', child: Text('CL (Casual Leave)')),
                    DropdownMenuItem(value: 'Leave', child: Text('Leave')),
                  ],
                  onChanged: (v) => setSt(() => status = v ?? 'Present'),
                  decoration: const InputDecoration(labelText: 'Status'),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              FilledButton(
                onPressed: () {
                  StaffAttendanceEditStore.set(
                    widget.vendorCode,
                    _ymd(selectedDate),
                    status,
                  );
                  Navigator.of(ctx).pop();
                  _load();
                },
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFmt = DateFormat('EEE, dd MMM yyyy');
    final timeFmt = DateFormat('hh:mm a');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Clock-in and clock-out from the staff app are listed here.',
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor, height: 1.35),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Range', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            ChoiceChip(
              label: const Text('~3 months (default)'),
              selected: _range == _Range.defaultBackend,
              onSelected: (_) {
                setState(() => _range = _Range.defaultBackend);
                _load();
              },
            ),
            ChoiceChip(
              label: const Text('7 days'),
              selected: _range == _Range.week,
              onSelected: (_) {
                setState(() => _range = _Range.week);
                _load();
              },
            ),
            ChoiceChip(
              label: const Text('30 days'),
              selected: _range == _Range.month,
              onSelected: (_) {
                setState(() => _range = _Range.month);
                _load();
              },
            ),
            ChoiceChip(
              label: const Text('90 days'),
              selected: _range == _Range.quarter,
              onSelected: (_) {
                setState(() => _range = _Range.quarter);
                _load();
              },
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: _loading ? null : _load,
              icon: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: _editAttendance,
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('Edit Attendance'),
          ),
        ),
        const SizedBox(height: 16),
        if (!_loading && _error == null && _rows.isNotEmpty) ...[
          _TotalWorkingHoursSummary(rows: _rows),
          const SizedBox(height: 12),
        ],
        if (_error != null)
          Material(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, color: Colors.red.shade800),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: Colors.red.shade900, height: 1.35),
                    ),
                  ),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            ),
          )
        else if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No attendance records for this range.',
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.hintColor),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 640;
              if (narrow) {
                return Column(
                  children: [
                    for (final r in _rows) ...[
                      _AttendanceCard(
                        workDate: r.workDate,
                        dateFmt: dateFmt,
                        timeFmt: timeFmt,
                        checkInAt: r.checkInAt,
                        checkOutAt: r.checkOutAt,
                        checkInLocation: r.checkInLocation,
                        checkOutLocation: r.checkOutLocation,
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              }
              return _AttendanceTable(
                rows: _rows,
                dateFmt: dateFmt,
                timeFmt: timeFmt,
              );
            },
          ),
      ],
    );
  }
}

enum _Range { defaultBackend, week, month, quarter }

class _TotalWorkingHoursSummary extends StatelessWidget {
  const _TotalWorkingHoursSummary({required this.rows});

  final List<StaffAttendanceRow> rows;

  @override
  Widget build(BuildContext context) {
    int totalMinutes = 0;
    int inProgress = 0;
    for (final r in rows) {
      if (r.checkInAt == null) continue;
      if (r.checkOutAt == null) {
        inProgress++;
        continue;
      }
      final diff = r.checkOutAt!.toLocal().difference(r.checkInAt!.toLocal());
      if (!diff.isNegative) totalMinutes += diff.inMinutes;
    }
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    final label = h == 0
        ? '$m min'
        : (m == 0 ? '$h hr' : '$h hr $m min');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, size: 18),
          const SizedBox(width: 8),
          Text(
            'Total Working Hours (this range): $label',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          if (inProgress > 0) ...[
            const SizedBox(width: 12),
            Text(
              '• $inProgress in progress',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttendanceTable extends StatelessWidget {
  const _AttendanceTable({
    required this.rows,
    required this.dateFmt,
    required this.timeFmt,
  });

  final List<StaffAttendanceRow> rows;
  final DateFormat dateFmt;
  final DateFormat timeFmt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 720),
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(1.4),
              1: FlexColumnWidth(1),
              2: FlexColumnWidth(1),
              3: FlexColumnWidth(1.3),
              4: FlexColumnWidth(1.6),
            },
            border: TableBorder.all(color: const Color(0xFFE2E8F0)),
            children: [
              TableRow(
                decoration: BoxDecoration(color: Colors.grey.shade50),
                children: [
                  _th('Work date'),
                  _th('Check-in'),
                  _th('Check-out'),
                  _th('Working Hours'),
                  _th('Location notes'),
                ],
              ),
              for (final r in rows)
                TableRow(
                  children: [
                    _td(_formatWorkDate(r.workDate, dateFmt), theme),
                    _td(_formatTime(r.checkInAt, timeFmt), theme),
                    _td(_formatTime(r.checkOutAt, timeFmt), theme),
                    _td(_workingHours(r.checkInAt, r.checkOutAt), theme),
                    _td(_locationLine(r.checkInLocation, r.checkOutLocation), theme),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _th(String s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(
          s,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.2),
        ),
      );

  Widget _td(String s, ThemeData theme) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(s, style: theme.textTheme.bodyMedium?.copyWith(height: 1.35)),
      );
}

String _formatWorkDate(String workDate, DateFormat dateFmt) {
  final d = DateTime.tryParse(workDate.length >= 10 ? workDate.substring(0, 10) : workDate);
  if (d == null) return workDate;
  return dateFmt.format(d);
}

String _formatTime(DateTime? t, DateFormat timeFmt) {
  if (t == null) return '—';
  return timeFmt.format(t.toLocal());
}

String _workingHours(DateTime? checkIn, DateTime? checkOut) {
  if (checkIn == null) return '—';
  if (checkOut == null) return 'In Progress';
  final diff = checkOut.toLocal().difference(checkIn.toLocal());
  if (diff.isNegative) return '—';
  final h = diff.inHours;
  final m = diff.inMinutes % 60;
  if (h == 0 && m == 0) return '0 min';
  if (h == 0) return '$m min';
  if (m == 0) return '$h hr';
  return '$h hr $m min';
}

String _locationLine(String inLoc, String outLoc) {
  final parts = <String>[];
  if (inLoc.isNotEmpty) parts.add('In: $inLoc');
  if (outLoc.isNotEmpty) parts.add('Out: $outLoc');
  if (parts.isEmpty) return '—';
  return parts.join('\n');
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({
    required this.workDate,
    required this.dateFmt,
    required this.timeFmt,
    required this.checkInAt,
    required this.checkOutAt,
    required this.checkInLocation,
    required this.checkOutLocation,
  });

  final String workDate;
  final DateFormat dateFmt;
  final DateFormat timeFmt;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String checkInLocation;
  final String checkOutLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatWorkDate(workDate, dateFmt),
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text('In: ${_formatTime(checkInAt, timeFmt)}', style: theme.textTheme.bodyMedium),
            Text('Out: ${_formatTime(checkOutAt, timeFmt)}', style: theme.textTheme.bodyMedium),
            Text('Working Hours: ${_workingHours(checkInAt, checkOutAt)}', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            if (checkInLocation.isNotEmpty || checkOutLocation.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                _locationLine(checkInLocation, checkOutLocation),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor, height: 1.35),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
