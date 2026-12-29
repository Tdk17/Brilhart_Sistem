import 'package:brilhart_sistem/core/services/api_client.dart';
import 'package:brilhart_sistem/features/shared/module_page.dart';
import 'package:brilhart_sistem/features/shared/record_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

final example = <String, dynamic>{
  'objectId': 'INTERNAL_ID',
  'clientId': 'INTERNAL_CLIENT',
  'serviceId': 'INTERNAL_SERVICE',
  'createdBy': {'__type': 'Pointer', 'objectId': 'INTERNAL_USER'},
  'pdfFile': {'__type': 'File', 'url': 'https://example.invalid/internal.pdf'},
  'pdfGeneratedAt': {'__type':'Date','iso':'2026-12-29T16:00:00.000Z'},
  'clientName': 'Cliente QA',
  'clientPhone': '(47) 98888-1234',
  'value': 1.50,
  'status': 'Aprovado',
  'description': 'Pintura',
  'dueDate': {'__type': 'Date', 'iso': '2027-01-15T00:00:00.000Z'},
  'createdAt': '2026-12-29T16:26:21.142Z',
  'updatedAt': '2026-12-29T01:05:00.000Z',
};

class TestApi extends ApiClient {
  @override
  Future<Map<String, dynamic>> cloud(String function, [Map<String, dynamic> payload = const {}]) async {
    if (function == 'v1-quotes-list') return {'items': [example]};
    throw StateError('Unexpected operation: $function');
  }
}

void main() {
  test('civil dates do not move a day when UTC is converted to Brazil time', () {
    expect(recordDateLabel(example['dueDate']), '15/01/2027');
    expect(recordDatePayload('15/01/2027'), '2027-01-15');
    expect(recordDateLabel('31/02/2027'), '—');
    expect(recordDateLabel('invalid'), '—');
  });

  test('events follow Brasília time including previous-day rollover', () {
    expect(recordTimestampLabel(example['createdAt']), '29/12/2026 às 13:26');
    expect(recordTimestampLabel(example['updatedAt']), '28/12/2026 às 22:05');
    expect(recordTimestampLabel('2026-12-29'), '29/12/2026');
    expect(recordTimestampLabel({'__type':'Date','iso':'2026-12-29T16:27:00.000Z'}), '29/12/2026 às 13:27');
  });

  test('display allowlist never returns pointers, document URLs or identifiers', () {
    final display = recordBusinessFields(example);
    expect(display['Cliente'], 'Cliente QA');
    expect(display['Prazo de entrega'], '15/01/2027');
    expect(display['Valor']!.replaceAll('\u00a0', ' '), 'R\$ 1,50');
    expect(display.toString(), isNot(contains('INTERNAL')));
    expect(display.toString(), isNot(contains('example.invalid')));
    expect(display.toString(), isNot(contains('__type')));
    expect(recordBusinessFields({...example, 'generated': true, 'number':'INTERNAL_ID'}).containsKey('Número'), isFalse);
  });

  testWidgets('quote detail renders business fields only and opens without errors', (tester) async {
    GetIt.I.registerSingleton<ApiClient>(TestApi());
    addTearDown(() async { await GetIt.I.reset(); });
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ModulePage(
      title: 'Orçamentos',
      subtitle: 'Orçamentos',
      listFunction: 'v1-quotes-list',
      icon: 'orcamentos',
      allowCreate: false,
    )))));
    await tester.pumpAndSettle();
    expect(find.text('15/01/2027'), findsOneWidget);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Prazo de entrega'), findsOneWidget);
    expect(find.text('Criado em: 29/12/2026 às 13:26'), findsOneWidget);
    expect(find.text('Atualizado em: 28/12/2026 às 22:05'), findsOneWidget);
    final visible = tester.widgetList<SelectableText>(find.byType(SelectableText)).map((w) => w.data ?? '').join(' ');
    expect(visible, contains('Cliente QA'));
    expect(visible, contains('15/01/2027'));
    expect(visible, isNot(contains('INTERNAL')));
    expect(visible, isNot(contains('__type')));
    expect(visible, isNot(contains('example.invalid')));
    expect(tester.takeException(), isNull);
  });
}
