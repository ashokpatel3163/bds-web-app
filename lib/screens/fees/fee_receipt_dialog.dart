import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../common/pdf_fonts.dart';
import '../../common/pdf_logo.dart';
import '../../fees/fee_repository.dart';

const _schoolName = 'BLOOMING DALES SR. SEC. SCHOOL RAMSEEN';

String _inr(double v) => 'Rs. ${v.toStringAsFixed(2)}';

Future<void> showFeeReceiptDialog(BuildContext context, FeeReceipt fee) async {
  final dateFmt = DateFormat('dd MMM yyyy');
  final timeFmt = DateFormat('hh:mm a');
  final heads = fee.feeItems.isNotEmpty
      ? fee.feeItems.map((e) => (e.feeHead, e.amount)).toList(growable: false)
      : <(String, double)>[(fee.feeHead, fee.amount)];
  final totalPaid = fee.amount;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Fee Receipt'),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.black)),
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Text(_schoolName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
                  const Center(child: Text('A Co-Educational Institution', style: TextStyle(fontSize: 12))),
                  const Center(child: Text('FEE PAYMENT RECEIPT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                  const Divider(color: Colors.black),
                  Row(children: [
                    Expanded(child: Text('Receipt No: ${fee.receiptNo}')),
                    Expanded(child: Text('Date: ${dateFmt.format(fee.paidOn ?? DateTime.now())}')),
                    Expanded(child: Text('Time: ${timeFmt.format(fee.paidOn ?? DateTime.now())}')),
                  ]),
                  const SizedBox(height: 8),
                  const Text('Student Details', style: TextStyle(fontWeight: FontWeight.w800)),
                  _row('Student Name', fee.studentName),
                  _row('Admission No', fee.admissionId.isEmpty ? '-' : fee.admissionId),
                  _row('Father Name', fee.fatherName.isEmpty ? '-' : fee.fatherName),
                  _row('Class', fee.className.isEmpty ? '-' : fee.className),
                  _row('Section', fee.section.isEmpty ? '-' : fee.section),
                  _row('Roll No', fee.rollNo.isEmpty ? '-' : fee.rollNo),
                  const SizedBox(height: 8),
                  const Text('Payment Details', style: TextStyle(fontWeight: FontWeight.w800)),
                  _row('Payment Mode', 'Cash'),
                  _row('Transaction Ref', '-'),
                  _row('Received By', '-'),
                  const SizedBox(height: 8),
                  Table(
                    border: TableBorder.all(color: Colors.black),
                    columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(1.2)},
                    children: [
                      const TableRow(children: [
                        Padding(padding: EdgeInsets.all(6), child: Text('Fee Particulars', style: TextStyle(fontWeight: FontWeight.w700))),
                        Padding(padding: EdgeInsets.all(6), child: Text('Amount', style: TextStyle(fontWeight: FontWeight.w700), textAlign: TextAlign.right)),
                      ]),
                      ...heads.where((h) => h.$2 > 0).map((h) => TableRow(children: [
                            Padding(padding: const EdgeInsets.all(6), child: Text(h.$1)),
                            Padding(padding: const EdgeInsets.all(6), child: Text(_inr(h.$2), textAlign: TextAlign.right)),
                          ])),
                      TableRow(children: [
                        const Padding(padding: EdgeInsets.all(6), child: Text('Total', style: TextStyle(fontWeight: FontWeight.w800))),
                        Padding(padding: const EdgeInsets.all(6), child: Text(_inr(totalPaid), style: const TextStyle(fontWeight: FontWeight.w800), textAlign: TextAlign.right)),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _row('Previous Outstanding', 'Rs. 0.00'),
                  _row('Current Fee Amount', _inr(totalPaid)),
                  _row('Late Fine', 'Rs. 0.00'),
                  _row('Discount / Concession', 'Rs. 0.00'),
                  _row('Total Payable', _inr(totalPaid), bold: true),
                  _row('Amount Paid', _inr(totalPaid), bold: true),
                  _row('Remaining Balance', 'Rs. 0.00', bold: true),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
                    _Sig(label: 'Cashier'),
                    _Sig(label: 'Principal'),
                  ]),
                  const SizedBox(height: 8),
                  const Center(child: Text('Thank You for Choosing BLOOMING DALES SR SEC SCHOOL RAMSEEN')),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Close')),
          FilledButton.icon(
            onPressed: () async {
              final logo = await PdfLogo.load();
              final doc = pw.Document(theme: await PdfFonts.theme());
              doc.addPage(pw.Page(
                pageFormat: PdfPageFormat.a4,
                margin: const pw.EdgeInsets.all(20),
                build: (pw.Context c) {
                  return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
                    pw.Row(children: [
                      pw.Image(logo, width: 60, height: 60, fit: pw.BoxFit.contain),
                      pw.SizedBox(width: 12),
                      pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                        pw.Text(_schoolName, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                        pw.Text('A Co-Educational Institution', style: const pw.TextStyle(fontSize: 9)),
                        pw.Text('FEE PAYMENT RECEIPT', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ])),
                    ]),
                    pw.Divider(),
                    pw.Row(children: [
                      pw.Expanded(child: pw.Text('Receipt No: ${fee.receiptNo}')),
                      pw.Expanded(child: pw.Text('Date: ${dateFmt.format(fee.paidOn ?? DateTime.now())}')),
                      pw.Expanded(child: pw.Text('Time: ${timeFmt.format(fee.paidOn ?? DateTime.now())}')),
                    ]),
                    pw.SizedBox(height: 6),
                    pw.Text('Student Details', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    _pdfRow('Student Name', fee.studentName),
                    _pdfRow('Admission No', fee.admissionId.isEmpty ? '-' : fee.admissionId),
                    _pdfRow('Father Name', fee.fatherName.isEmpty ? '-' : fee.fatherName),
                    _pdfRow('Class', fee.className.isEmpty ? '-' : fee.className),
                    _pdfRow('Section', fee.section.isEmpty ? '-' : fee.section),
                    _pdfRow('Roll No', fee.rollNo.isEmpty ? '-' : fee.rollNo),
                    pw.SizedBox(height: 6),
                    pw.Text('Payment Details', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    _pdfRow('Payment Mode', 'Cash'),
                    _pdfRow('Transaction Ref', '-'),
                    _pdfRow('Received By', '-'),
                    pw.SizedBox(height: 6),
                    pw.TableHelper.fromTextArray(
                      headers: const ['Fee Particulars', 'Amount'],
                      data: [
                        ...heads.where((h) => h.$2 > 0).map((h) => [h.$1, _inr(h.$2)]),
                        ['Total', _inr(totalPaid)],
                      ],
                      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      cellAlignment: pw.Alignment.center,
                      border: pw.TableBorder.all(),
                    ),
                    pw.SizedBox(height: 6),
                    _pdfRow('Previous Outstanding', 'Rs. 0.00'),
                    _pdfRow('Current Fee Amount', _inr(totalPaid)),
                    _pdfRow('Late Fine', 'Rs. 0.00'),
                    _pdfRow('Discount / Concession', 'Rs. 0.00'),
                    _pdfRow('Total Payable', _inr(totalPaid), bold: true),
                    _pdfRow('Amount Paid', _inr(totalPaid), bold: true),
                    _pdfRow('Remaining Balance', 'Rs. 0.00', bold: true),
                    pw.SizedBox(height: 20),
                    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                      pw.Text('Cashier Signature'),
                      pw.Text('Principal Signature'),
                    ]),
                    pw.SizedBox(height: 8),
                    pw.Center(child: pw.Text('Thank You for Choosing BLOOMING DALES SR SEC SCHOOL RAMSEEN', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  ]);
                },
              ));
              await Printing.layoutPdf(onLayout: (_) async => doc.save());
            },
            icon: const Icon(Icons.print_outlined),
            label: const Text('Print / PDF'),
          ),
        ],
      );
    },
  );
}

Widget _row(String label, String value, {bool bold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Row(children: [
      SizedBox(width: 170, child: Text('$label:', style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
      Expanded(child: Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.normal))),
    ]),
  );
}

pw.Widget _pdfRow(String label, String value, {bool bold = false}) {
  return pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 1), child: pw.Row(children: [
    pw.SizedBox(width: 150, child: pw.Text('$label:', style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
    pw.Expanded(child: pw.Text(value, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
  ]));
}

class _Sig extends StatelessWidget {
  const _Sig({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(width: 120, height: 36, decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black)))),
      const SizedBox(height: 4),
      Text(label),
    ]);
  }
}
