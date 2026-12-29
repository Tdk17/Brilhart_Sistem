import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

String _text(dynamic value) => value?.toString().trim() ?? '';

String _date(dynamic value) {
  final raw = value is Map ? value['iso'] : value;
  final parsed = DateTime.tryParse(_text(raw));
  return parsed == null ? _text(raw) : DateFormat('dd/MM/yyyy').format(parsed);
}

Future<void> printQuote(Map<String, dynamic> quote, Map<String, dynamic> settings) async {
  final logo = await rootBundle.load('assets/images/brilhart_logo.png');
  final pdf = pw.Document();
  final rows = <List<String>>[
    ['Dados de Serviços', 'Trabalhos'],
    ['Cor Base', _text(quote['baseColor'])],
    ['Tipo de Serviço', _text(quote['serviceType'])],
    if (_text(quote['measurements']).isNotEmpty) ['Metragem', _text(quote['measurements'])],
    if (_text(quote['additionalMeasurements']).isNotEmpty && _text(quote['additionalMeasurements']) != '0') ['Metragem adicional', _text(quote['additionalMeasurements'])],
    ['Descrição', _text(quote['description'])],
    ['Forma de Pagamento', _text(quote['paymentMethod'])],
    ['Pix', _text(settings['pixKey'])],
  ];
  final value = num.tryParse(_text(quote['value']));
  if (value == null) throw FormatException('Valor do orçamento inválido.');
  final total = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(value);
  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    footer: (_) => pw.Column(children: [
      for (final line in [
        _text(settings['tradeName']).isEmpty ? 'Brilhart Laqueamentos' : _text(settings['tradeName']),
        _text(settings['address']),
        _text(settings['email']),
        _text(settings['phone']),
      ]) if (line.isNotEmpty) pw.Center(child: pw.Text(line, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold))),
    ]),
    build: (_) => [
      pw.Center(child: pw.Image(pw.MemoryImage(logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes)), width: 200, height: 140, fit: pw.BoxFit.contain)),
      pw.SizedBox(height: 20),
      pw.Container(width: double.infinity, decoration: pw.BoxDecoration(border: pw.Border.all()), padding: const pw.EdgeInsets.all(10), child: pw.Center(child: pw.Text('Orçamento', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)))),
      pw.SizedBox(height: 20),
      pw.Text('Cliente: ${_text(quote['clientName'])}'),
      pw.Text('Prazo de Entrega: ${_date(quote['dueDate'])}'),
      pw.SizedBox(height: 20),
      pw.TableHelper.fromTextArray(data: rows, headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300), cellAlignment: pw.Alignment.centerLeft, columnWidths: {0: const pw.FlexColumnWidth(1), 1: const pw.FlexColumnWidth(2)}),
      pw.SizedBox(height: 20),
      pw.TableHelper.fromTextArray(data: [['', 'Valor Total'], ['', total]], headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300)),
    ],
  ));
  final bytes = await pdf.save();
  await Printing.layoutPdf(onLayout: (_) async => bytes, name: 'orcamento.pdf');
}
