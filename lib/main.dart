import 'package:flutter/material.dart';

import 'app/app.dart';
import 'common/pdf_fonts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Pre-warm cached PDF font so PDF generation is fast.
  PdfFonts.base();
  PdfFonts.bold();
  runApp(const App());
}
