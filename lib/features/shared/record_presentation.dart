import 'package:intl/intl.dart';

Object? _dateValue(Object? raw) => raw is Map ? raw['iso'] : raw;

/// Delivery and document dates are civil calendar dates, not timestamps.
DateTime? recordDate(Object? raw) {
  final value = _dateValue(raw);
  if (value is DateTime) return DateTime(value.year, value.month, value.day);
  final input = value is String ? value.trim() : '';
  final br = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(input);
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:$|T| )').firstMatch(input);
  if (br == null && iso == null) return null;
  final year = int.parse(br != null ? br[3]! : iso![1]!);
  final month = int.parse(br != null ? br[2]! : iso![2]!);
  final day = int.parse(br != null ? br[1]! : iso![3]!);
  if (year < 1 || year > 9999) return null;
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day ? date : null;
}

String recordDateLabel(Object? raw, {String fallback = '—'}) {
  final date = recordDate(raw);
  return date == null ? fallback : DateFormat('dd/MM/yyyy').format(date);
}

String recordDatePayload(Object? raw) {
  final date = recordDate(raw);
  return date == null ? '' : DateFormat('yyyy-MM-dd').format(date);
}

/// For server UTC event timestamps, show business time (Brasília, UTC-03).
/// A date-only legacy value is kept as a date without an invented hour.
String recordTimestampLabel(Object? raw, {String fallback = '—'}) {
  final value = _dateValue(raw);
  if (value is String && !RegExp(r'[T ]\d{2}:\d{2}').hasMatch(value)) {
    return recordDateLabel(value, fallback: fallback);
  }
  final date = value is DateTime ? value : value is String ? DateTime.tryParse(value) : null;
  if (date == null) return fallback;
  final local = date.isUtc ? date.subtract(const Duration(hours: 3)) : date;
  return '${DateFormat('dd/MM/yyyy').format(local)} às ${DateFormat('HH:mm').format(local)}';
}

String _plain(Object? raw) => raw is String || raw is num ? raw.toString().trim() : '';

String recordMoneyLabel(Object? raw) {
  if (raw == null) return '—';
  final str = _plain(raw).replaceAll(RegExp(r'R\$|\s'), '');
  final value = raw is num ? raw : double.tryParse(str.contains(',') ? str.replaceAll('.', '').replaceAll(',', '.') : str);
  if (value == null || !value.isFinite) return '—';
  return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$', decimalDigits: 2).format(value);
}

/// Only explicitly selected business information is rendered.
/// No arbitrary Parse keys, pointers, files, or internal identifiers.
Map<String, String> recordBusinessFields(Map<String, dynamic> item) {
  final fields = <String, String>{};
  void add(String label, Object? value) {
    final text = _plain(value);
    if (text.isNotEmpty && text != '—') fields[label] = text;
  }
  final client = _plain(item['clientName']);
  if (client.isNotEmpty) {
    add('Cliente', client);
  } else {
    add('Nome', item['name']);
  }
  add('Telefone / WhatsApp', _plain(item['clientPhone']).isNotEmpty ? item['clientPhone'] : item['phone']);
  add('Endereço / cidade', item['cityAddress']);
  add('Status', item['status']);
  add('Tipo de documento', item['type']);
  final number = _plain(item['number']);
  if (item['generated'] != true && number != _plain(item['objectId']) && number != _plain(item['sourceId']) && number != _plain(item['serviceId'])) {
    add('Número', number);
  }
  add('Cor base', item['baseColor']);
  add('Tipo de serviço', item['serviceType']);
  add('Descrição', item['description']);
  add('Metragem', item['measurements']);
  add('Metragem adicional', item['additionalMeasurements']);
  if (item['value'] != null) add('Valor', recordMoneyLabel(item['value']));
  add('Forma de pagamento', item['paymentMethod']);
  add('Prazo de entrega', recordDateLabel(item['dueDate'] ?? item['dueDateText'], fallback: ''));
  add('Data do documento', recordDateLabel(item['date'], fallback: ''));
  add('Origem', item['origin']);
  add('Cláusulas e condições', item['content']);
  add('Observação', item['note']);
  return fields;
}

Map<String, String> recordActivityFields(Map<String, dynamic> item) {
  final result = <String, String>{};
  const labels = {'createdAt': 'Criado em', 'updatedAt': 'Atualizado em', 'completedAt': 'Concluído em'};
  for (final entry in labels.entries) {
    final formatted = recordTimestampLabel(item[entry.key], fallback: '');
    if (formatted.isNotEmpty) result[entry.value] = formatted;
  }
  return result;
}
