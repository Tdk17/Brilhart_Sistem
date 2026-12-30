import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../shared/record_presentation.dart';

String _text(Object? value) =>
    value is String || value is num ? value.toString().trim() : '';

String _fallback(Object? value, String fallback) =>
    _text(value).isEmpty ? fallback : _text(value);

String quoteMeasurement(Object? value) {
  final plain = _text(value)
      .replaceAll(RegExp(r'(?:\s*m\s*(?:²|2|\^2))+\s*$', caseSensitive: false), '')
      .trim();
  return plain.isEmpty ? '' : '$plain m²';
}

String quoteDeliveryDate(Map<String, dynamic> quote) {
  final primary = recordDateLabel(quote['dueDate'], fallback: '');
  return primary.isNotEmpty
      ? primary
      : recordDateLabel(quote['dueDateText'], fallback: '');
}

/// Business fields only. No database IDs, status, or internal URLs.
List<MapEntry<String, String>> quotePdfRows(
  Map<String, dynamic> quote,
  Map<String, dynamic> settings,
) {
  final measurements = quoteMeasurement(quote['measurements']);
  final additional = quoteMeasurement(quote['additionalMeasurements']);
  final pix = _text(settings['pixKey']);
  return [
    MapEntry('Cor Base', _text(quote['baseColor'])),
    MapEntry('Tipo de Serviço', _text(quote['serviceType'])),
    if (measurements.isNotEmpty) MapEntry('Metragem', measurements),
    if (additional.isNotEmpty) MapEntry('Metragem adicional', additional),
    MapEntry('Descrição', _text(quote['description'])),
    MapEntry('Forma de Pagamento',
        _fallback(quote['paymentMethod'], _text(settings['paymentTerms']))),
    if (pix.isNotEmpty) MapEntry('Pix', pix),
  ];
}

/// Reference footer supplied by the owner; settings take precedence.
/// PIX has no default: the payment key must be configured.
List<String> quotePdfFooter(Map<String, dynamic> settings) {
  final name = _text(settings['tradeName']);
  final contact = [
    name.isEmpty || name == 'Brilhart Laqueamentos'
        ? 'Brilhart laqueamento de móveis'
        : name,
    _fallback(settings['address'], 'Rua Tiroleses, 835 (fundos)\nBairro Capitais - SC'),
    'E-mail: ' + _fallback(settings['email'], 'brilhartlacas@gmail.com'),
    'Fone: ' + _fallback(settings['phone'], '(47) 99273-3668'),
    _text(settings['documentFooter']),
  ];
  return contact.where((v) => v.isNotEmpty).expand((v) => v.split('\n')).toList();
}

String quotePdfFilename(Map<String, dynamic> quote) {
  final name = _text(quote['clientName'])
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final safe = name.isEmpty ? 'Cliente' : String.fromCharCodes(name.runes.take(80));
  return 'Orçamento - $safe.pdf';
}

// Divide long values into bounded, printable rows, preserving paragraphs.
List<String> _chunks(String value) {
  final rows = <String>[];
  for (final paragraph in value.split('\n')) {
    final words = paragraph.split(RegExp(r'\s+'));
    var current = '';
    for (final word in words) {
      if (word.isEmpty) continue;
      final chars = word.runes.toList();
      for (var i = 0; i < chars.length; i += 36) {
        final part = String.fromCharCodes(chars.skip(i).take(36));
        if (current.isNotEmpty && current.length + part.length + 1 > 220) {
          rows.add(current);
          current = '';
        }
        current = current.isEmpty ? part : '$current $part';
      }
    }
    rows.add(current);
  }
  return rows.isEmpty ? [''] : rows;
}

Future<Uint8List> buildQuotePdf({
  required Map<String, dynamic> quote,
  required Map<String, dynamic> settings,
  required Uint8List logoBytes,
}) async {
  final value = recordMoneyLabel(quote['value']);
  if (value == '—') {
    throw const FormatException('O orçamento não possui um valor válido.');
  }
  final client = _fallback(quote['clientName'], 'Não informado');
  final dueDate = quoteDeliveryDate(quote);
  final logo = pw.MemoryImage(logoBytes);
  final normal = pw.Font.helvetica();
  final bold = pw.Font.helveticaBold();
  final text = pw.TextStyle(font: normal, fontSize: 11);
  final strong = pw.TextStyle(font: bold, fontSize: 11);
  final border = pw.Border.all(color: PdfColors.black, width: .65);
  final tableBorder = pw.TableBorder.all(width: .65, color: PdfColors.black);
  final document = pw.Document(title: 'Orçamento - $client', author: 'Brilhart Laqueamentos');

  pw.Widget cell(String value, {bool emphasis = false, bool center = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: pw.Text(value,
          style: emphasis ? strong : text,
          textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        ),
      );

  final tableRows = <pw.TableRow>[
    pw.TableRow(
      repeat: true,
      children: [
        cell('Dados de Serviços', emphasis: true, center: true),
        cell('Trabalhos', emphasis: true, center: true),
      ],
    ),
    for (final row in quotePdfRows(quote, settings))
      for (final (index, part) in _chunks(row.value).indexed)
        pw.TableRow(children: [cell(index == 0 ? row.key : ''), cell(part)]),
  ];

  document.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(56, 70, 56, 56),
    maxPages: 100,
    footer: (_) => pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(top: 26),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          for (final value in quotePdfFooter(settings))
            pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 10.5),
                textAlign: pw.TextAlign.center),
        ],
      ),
    ),
    build: (_) => [
      pw.Center(child: pw.Image(logo, width: 190, height: 106, fit: pw.BoxFit.contain)),
      pw.Center(child: pw.Text('L A Q U E A M E N T O S',
          style: pw.TextStyle(font: bold, fontSize: 10))),
      pw.SizedBox(height: 29),
      pw.Container(
        width: double.infinity,
        height: 41,
        decoration: pw.BoxDecoration(border: border),
        alignment: pw.Alignment.center,
        child: pw.Text('Orçamento', style: pw.TextStyle(font: bold, fontSize: 17)),
      ),
      pw.SizedBox(height: 20),
      pw.Text('Cliente: $client', style: text),
      if (dueDate.isNotEmpty) pw.Text('Prazo de Entrega: $dueDate', style: text),
      pw.SizedBox(height: 20),
      pw.Table(
        border: tableBorder,
        columnWidths: const {0: pw.FlexColumnWidth(.39), 1: pw.FlexColumnWidth(.61)},
        children: tableRows,
      ),
      pw.SizedBox(height: 19),
      pw.Container(
        width: double.infinity,
        child: pw.Table(
          border: tableBorder,
          columnWidths: const {0: pw.FixedColumnWidth(61), 1: pw.FlexColumnWidth()},
          children: [
            pw.TableRow(children: [cell(''), cell('Valor Total', emphasis: true, center: true)]),
            pw.TableRow(children: [cell(''), cell(value, emphasis: true)]),
          ],
        ),
      ),
    ],
  ));
  return document.save();
}
