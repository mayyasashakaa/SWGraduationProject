import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'ai_coach_api.dart';
import 'package:printing/printing.dart';

class ProgressReportPdf {
  ProgressReportPdf._();

  /// Builds and shares/downloads a PDF report (last 7 days).
  ///
  /// [weightRows] should come from `WeightProgressApi.getProgress().entries`.
  static Future<void> export({
    required String token,
    required List<Map<String, dynamic>> weightRows,
  }) async {
    final weekly = await AiCoachApi.fetchWeeklyInsight(token);
    if (weekly == null) {
      throw Exception('Could not load weekly insight');
    }

    final period = weekly['period'] as Map<String, dynamic>? ?? const {};
    final goals = weekly['goals'] as Map<String, dynamic>? ?? const {};
    final daily =
        (weekly['daily'] as List?)?.whereType<Map>().toList() ?? const [];

    // Weight entries are already included in weekly, but we keep [weightRows]
    // in case the backend lacks weight table; we pick best-effort from both.
    final weightEntries =
        (weekly['weightEntries'] as List?)
            ?.whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList() ??
        const [];

    final weightByDate = <String, num>{};
    for (final e in weightEntries) {
      final d = e['date']?.toString()?.substring(0, 10);
      final w = e['weight'];
      final wNum = w is num ? w : num.tryParse(w?.toString() ?? '');
      if (d != null && wNum != null) weightByDate[d] = wNum;
    }
    for (final r in weightRows) {
      final d = r['record_date']?.toString();
      if (d != null && d.length >= 10) {
        final key = d.substring(0, 10);
        if (!weightByDate.containsKey(key)) {
          final w = r['weight'];
          final wNum = w is num ? w : num.tryParse(w?.toString() ?? '');
          if (wNum != null) weightByDate[key] = wNum;
        }
      }
    }
    for (final r in weightRows) {
      final d = r['record_date']?.toString();
      final w = r['weight'];
      if (d != null && d.length >= 10) {
        final key = d.substring(0, 10);
        final ww = w is num ? w : num.tryParse(w?.toString() ?? '');
        if (ww != null) weightByDate[key] = ww;
      }
    }

    final base = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();

    final theme = pw.ThemeData.withFont(base: base, bold: bold);

    final doc = pw.Document(theme: theme);
    final start = period['start']?.toString() ?? '';
    final end = period['end']?.toString() ?? '';

    final table = <List<String>>[
      ['Date', 'Weight (kg)', 'Steps', 'Water (ml)', 'Calories'],
      ...daily.map((d) {
        final date = d['date']?.toString() ?? '';
        final steps = d['steps'];
        final water = d['waterMl'];
        final cal = d['caloriesLogged'];
        final w = weightByDate[date];
        return [
          date,
          w != null ? w.toStringAsFixed(1) : '—',
          steps == null ? '—' : steps.toString(),
          (water ?? 0).toString(),
          (cal ?? 0).toString(),
        ];
      }),
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            'Finesse – Progress Report',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            start.isNotEmpty && end.isNotEmpty
                ? 'Period: $start to $end (last 7 days)'
                : 'Last 7 days',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 14),
          pw.Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _pill(
                'Calorie target',
                '${(goals['calorieTarget'] ?? '—')} kcal',
              ),
              _pill('Steps goal', '${(goals['stepsGoal'] ?? '—')}'),
              _pill('Water goal', '${(goals['waterGoalMl'] ?? '—')} ml'),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Table.fromTextArray(
            data: table,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellAlignment: pw.Alignment.centerLeft,
            columnWidths: {
              0: const pw.FlexColumnWidth(1.35),
              1: const pw.FlexColumnWidth(1.1),
              2: const pw.FlexColumnWidth(1.1),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(1.0),
            },
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Notes',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Calories are based on your logged intake. Steps/water depend on what you synced or logged in the app.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await _shareOrPrint(bytes);
  }

  static pw.Widget _pill(String k, String v) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Text('$k: $v', style: const pw.TextStyle(fontSize: 10)),
    );
  }

  static Future<void> _shareOrPrint(Uint8List bytes) async {
    // On mobile: share sheet. On web/desktop: opens print/save dialog.
    try {
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'finesse-progress-report.pdf',
      );
    } catch (_) {
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    }
  }
}
