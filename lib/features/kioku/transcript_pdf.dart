import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/format.dart';
import '../../data/models/kioku.dart';

/// Nama "Pembicara n" berdasarkan urutan kemunculan label speaker.
Map<String, String> speakerNames(List<TranscriptSegment> segments) {
  final names = <String, String>{};
  for (final s in segments) {
    names.putIfAbsent(s.speaker, () => 'Pembicara ${names.length + 1}');
  }
  return names;
}

/// Buat PDF transkrip lengkap (backend Kioku hanya menyediakan PDF notulen).
Future<File> writeTranscriptPdf(MeetingDetail m, String path) async {
  final names = speakerNames(m.segments);
  final doc = pw.Document(title: 'Transkrip ${m.title}');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      header: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Transkrip Rapat',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text(m.title, style: const pw.TextStyle(fontSize: 12)),
          pw.Text(
            '${Fmt.dateLong(m.scheduledAt)} · ${Fmt.timeRange(m.scheduledAt, m.endAt)} WIB · ${m.placeLabel}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.Divider(),
        ],
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
      ),
      build: (ctx) => [
        if (m.segments.isEmpty)
          pw.Text('Transkrip belum tersedia.')
        else
          for (final s in m.segments)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '[${Fmt.clock(Duration(milliseconds: (s.start * 1000).round()))}] ${names[s.speaker]}',
                    style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900),
                  ),
                  pw.Text(s.text, style: const pw.TextStyle(fontSize: 11)),
                ],
              ),
            ),
      ],
    ),
  );
  final file = File(path);
  await file.writeAsBytes(await doc.save());
  return file;
}
