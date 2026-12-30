import 'dart:io';

import 'package:brilhart_sistem/features/quotes/quote_pdf.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const quote = <String, dynamic>{
  'clientName': 'Requinte',
  'baseColor': 'J157',
  'serviceType': 'Base acetinada',
  'description': 'Pintura e acabamento de móveis (QA)',
  'paymentMethod': '50% de entrada e 50% na entrega',
  'value': 1500.50,
  'dueDate': {'__type': 'Date', 'iso': '2027-01-15T00:00:00.000Z'},
  'objectId': 'internal-id',
  'createdBy': {'__type': 'Pointer', 'objectId': 'secret-test-id'},
};
const settings = <String, dynamic>{'pixKey': 'Chave cadastrada (QA)'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('linhas opcionais, prazo brasileiro e dados comerciais', () {
    expect(quoteDeliveryDate(quote), '15/01/2027');
    final rows = quotePdfRows(quote, settings);
    expect(rows.map((r) => r.key), [
      'Cor Base', 'Tipo de Serviço', 'Descrição', 'Forma de Pagamento', 'Pix',
    ]);
    expect(quotePdfRows({...quote, 'measurements': '30 m² m²'}, settings)
        .firstWhere((row) => row.key == 'Metragem').value, '30 m²');
    expect(quotePdfRows(quote, {}).any((r) => r.key == 'Pix'), isFalse);
    expect(quotePdfRows({...quote, 'additionalMeasurements': '4'}, settings)
        .firstWhere((row) => row.key == 'Metragem adicional').value, '4 m²');
    expect(quotePdfFooter({'phone': '123'}), contains('Fone: 123'));
    expect(quotePdfFilename(quote), 'Orçamento - Requinte.pdf');
  });

  test('gera PDFs A4 reais com e sem metragem e descrição multipágina', () async {
    final data = await rootBundle.load('assets/images/brilhart_print.jpg');
    final logo = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final dir = await Directory('build/ui-previews').create(recursive: true);
    for (final (name, record) in [
      ('orcamento-sem-metragem', quote),
      ('orcamento-com-metragem', {...quote, 'measurements': '30'}),
      ('orcamento-longo', {...quote, 'description': List.filled(150, 'Pintura e acabamento de móveis.').join(' ')}),
    ]) {
      final bytes = await buildQuotePdf(quote: record, settings: settings, logoBytes: logo);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(10000));
      await File(dir.path + '/$name.pdf').writeAsBytes(bytes);
    }
  });
}
