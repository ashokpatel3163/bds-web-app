import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

/// Cached school logo for PDF generation to avoid repeated asset loading.
class PdfLogo {
  static pw.MemoryImage? _cached;

  static Future<pw.MemoryImage> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final data = await rootBundle.load('assets/images/logo.png');
    final img = pw.MemoryImage(data.buffer.asUint8List());
    _cached = img;
    return img;
  }
}
