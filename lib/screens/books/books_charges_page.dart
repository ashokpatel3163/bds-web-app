import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../books/books_repository.dart';
import '../common/school_roster_listing.dart';

/// Class-wise book charge management. Admin sets and maintains book charges
/// per class. Data persists via shared_preferences.
class BooksChargesPage extends StatefulWidget {
  const BooksChargesPage({
    super.key,
    this.canWrite = true,
    this.canDelete = true,
  });

  final bool canWrite;
  final bool canDelete;

  @override
  State<BooksChargesPage> createState() => _BooksChargesPageState();
}

class _BooksChargesPageState extends State<BooksChargesPage> {
  final _repo = BooksRepository();
  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  bool _loading = true;
  List<BookCharge> _all = [];
  String _appliedQuery = '';
  String _statusFilter = 'All statuses';
  int _pageIndex = 0;
  int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await _repo.fetchCharges();
      setState(() {
        _all = list;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load book charges: $e')),
        );
      }
      setState(() => _loading = false);
    }
  }

  List<BookCharge> _filtered() {
    final q = _appliedQuery.toLowerCase();
    return _all.where((c) {
      final byStatus = _statusFilter == 'All statuses'
          ? true
          : _statusFilter == 'Active'
          ? c.isActive
          : !c.isActive;
      final bySearch = q.isEmpty
          ? true
          : [
              c.className,
              c.classCode,
              c.booksCharge.round().toString(),
            ].join(' ').toLowerCase().contains(q);
      return byStatus && bySearch;
    }).toList()..sort(
      (a, b) => a.className.toLowerCase().compareTo(b.className.toLowerCase()),
    );
  }

  Future<void> _openEditor({BookCharge? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.className ?? '');
    final codeCtrl = TextEditingController(text: existing?.classCode ?? '');
    final chargeCtrl = TextEditingController(
      text: existing != null ? existing.booksCharge.round().toString() : '',
    );
    bool active = existing?.isActive ?? true;

    final result = await showDialog<BookCharge?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(
            existing == null ? 'Add Book Charge' : 'Edit Book Charge',
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Class Name *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Class Code (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: chargeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Books Charge (₹) *',
                      hintText: 'e.g. 800',
                    ),
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Checkbox(
                        value: active,
                        onChanged: (v) => setSt(() => active = v ?? true),
                      ),
                      const Text('Active'),
                    ],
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
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    chargeCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Class name and charge are required.'),
                    ),
                  );
                  return;
                }
                final charge = double.tryParse(chargeCtrl.text.trim()) ?? 0;
                if (charge < 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Charge cannot be negative.')),
                  );
                  return;
                }
                final newCharge = BookCharge(
                  className: nameCtrl.text.trim(),
                  classCode: codeCtrl.text.trim(),
                  booksCharge: charge,
                  isActive: active,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                );
                if (existing == null) {
                  final ok = await _repo.addCharge(newCharge);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'A charge for this class already exists.',
                        ),
                      ),
                    );
                    return;
                  }
                } else {
                  final ok = await _repo.updateCharge(
                    existing.className,
                    newCharge,
                  );
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Duplicate class name or charge not found.',
                        ),
                      ),
                    );
                    return;
                  }
                }
                Navigator.pop(ctx, newCharge);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    if (mounted) {
      await _load();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Book charge added.' : 'Book charge updated.',
          ),
        ),
      );
    }
  }

  void _delete(BookCharge c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete book charge?'),
        content: Text('Remove the books charge for "${c.className}"?'),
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
    if (ok != true || !mounted) return;
    try {
      final removed = await _repo.deleteCharge(c.className);
      if (removed) {
        await _load();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Book charge removed.')));
      } else if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Charge not found.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final filtered = _filtered();
    final total = filtered.length;
    final totalPages = total == 0
        ? 1
        : ((total + _pageSize - 1) / _pageSize).ceil();
    final pageIdx = total == 0 ? 0 : _pageIndex.clamp(0, totalPages - 1);
    final start = pageIdx * _pageSize;
    final pageRows = filtered.skip(start).take(_pageSize).toList();

    final totalCharges = _all.fold<double>(0, (s, c) => s + c.booksCharge);
    final activeCount = _all.where((c) => c.isActive).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context),
          const SizedBox(height: 16),
          _statRow(total, totalCharges, activeCount),
          const SizedBox(height: 16),
          _toolbar(context),
          const SizedBox(height: 16),
          Expanded(child: _table(context, pageRows)),
          const SizedBox(height: 12),
          SchoolPaginationBar(
            totalItems: total,
            pageIndex: pageIdx,
            pageSize: _pageSize,
            itemLabel: 'classes',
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

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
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
              color: const Color(0xFF1F3864).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.book_outlined,
              color: Color(0xFF1F3864),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Books Management',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Set and maintain book charges class-wise. Charges persist and are available for fee collection.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: widget.canWrite ? () => _openEditor() : null,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Book Charge'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1F3864),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(int total, double totalCharges, int activeCount) {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Total Classes',
            '$total',
            Icons.class_,
            const Color(0xFF1F3864),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Total Book Charges',
            _money.format(totalCharges),
            Icons.attach_money,
            const Color(0xFF16A34A),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Active',
            '$activeCount',
            Icons.check_circle,
            const Color(0xFF15803D),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Inactive',
            '${_all.length - activeCount}',
            Icons.block,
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

  Widget _toolbar(BuildContext context) {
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
      decoration: InputDecoration(
        labelText: 'Search class name, code, charge…',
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
          borderSide: const BorderSide(color: Color(0xFF1F3864)),
        ),
      ),
      onSubmitted: (_) => setState(() {
        _appliedQuery = searchController.text.trim();
        _pageIndex = 0;
      }),
    );
    final searchBtn = FilledButton.icon(
      onPressed: () => setState(() {
        _appliedQuery = searchController.text.trim();
        _pageIndex = 0;
      }),
      icon: const Icon(Icons.search, size: 18),
      label: const Text('Search'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF1F3864),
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

  final TextEditingController searchController = TextEditingController();

  Widget _table(BuildContext context, List<BookCharge> rows) {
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
                Icon(Icons.book_outlined, size: 40, color: Colors.grey),
                SizedBox(height: 10),
                Text(
                  'No book charges found.',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                Text(
                  'Add a class book charge to get started.',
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
                _hCell('Class', flex: 3),
                _hCell('Code', flex: 2),
                _hCell('Books Charge', flex: 2),
                _hCell('Status', flex: 2),
                SizedBox(width: 120, child: _hText('Actions')),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: Colors.grey.shade100),
              itemBuilder: (context, i) {
                final c = rows[i];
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
                              c.className,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (c.classCode.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                c.classCode,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          c.classCode.isEmpty ? '—' : c.classCode,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          _money.format(c.booksCharge),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          c.isActive ? 'Active' : 'Inactive',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.isActive
                                ? const Color(0xFF15803D)
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: widget.canWrite
                                    ? () => _openEditor(existing: c)
                                    : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'Edit',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Delete',
                              onPressed: widget.canDelete ? () => _delete(c) : null,
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.shade400,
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
