import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;

/// Cached Unicode-capable font for PDF generation (avoids Helvetica warnings).
class PdfFonts {
  static pw.Font? _base;
  static pw.Font? _bold;

  static Future<pw.Font> base() async {
    _base ??= await PdfGoogleFonts.robotoRegular();
    return _base!;
  }

  static Future<pw.Font> bold() async {
    _bold ??= await PdfGoogleFonts.robotoBold();
    return _bold!;
  }

  static Future<pw.ThemeData> theme() async {
    return pw.ThemeData.withFont(base: await base(), bold: await bold());
  }
}
