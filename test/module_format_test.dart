import 'package:brilhart_sistem/features/shared/module_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Parse dates, Brazilian presentation and invalid dates', () {
    expect(moduleDateInput({'__type':'Date','iso':'2027-01-15T00:00:00.000Z'}), '15/01/2027');
    expect(moduleDatePayload('15/01/2027'), '2027-01-15');
    expect(moduleDate('31/02/2027'), isNull);
  });
  test('legacy statuses and invalid phone', () {
    expect(moduleStatus('Em Processo'), 'Em Produção');
    expect(validBrazilianPhone('abc'), isFalse);
    expect(validBrazilianPhone('(00) 00000-0000'), isFalse);
    expect(validBrazilianPhone('(47) 98888-1234'), isTrue);
  });
  test('BR money payload does not silently turn invalid input into zero', () {
    expect(moduleMoneyPayload('R\$ 1.234,56'), '1234.56');
    expect(moduleMoneyPayload('abc'), isNull);
    expect(moduleMoneyPayload('-1'), isNull);
  });
}
