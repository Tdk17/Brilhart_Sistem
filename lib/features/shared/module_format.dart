import 'package:intl/intl.dart';

/// Parse REST responses can contain a Date pointer, ISO strings or legacy dates.
DateTime? moduleDate(Object? raw) {
  if (raw is Map) raw = raw['iso'];
  if (raw is DateTime) return raw;
  final value = raw?.toString().trim() ?? '';
  final br = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(value);
  final iso = br == null ? value : '${br[3]}-${br[2]}-${br[1]}';
  final date = DateTime.tryParse(iso);
  if (date == null) return null;
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(iso) &&
      DateFormat('yyyy-MM-dd').format(date) != iso) {
    return null;
  }
  return date;
}

String moduleDateLabel(Object? raw, {String fallback = '—'}) {
  final date = moduleDate(raw);
  return date == null ? fallback : DateFormat('dd/MM/yyyy').format(date);
}

String moduleDateInput(Object? raw) => moduleDateLabel(raw, fallback: '');

String moduleDatePayload(String raw) {
  final date = moduleDate(raw);
  return date == null ? '' : DateFormat('yyyy-MM-dd').format(date);
}

String moduleStatus(Object? raw) {
  final value = raw?.toString().trim() ?? '';
  return value.toLowerCase() == 'em processo' ? 'Em Produção' : value;
}

bool validBrazilianPhone(String raw) {
  if (!RegExp(r'^[+\d\s().-]+$').hasMatch(raw.trim())) return false;
  var digits = raw.replaceAll(RegExp(r'\D'), '');
  if ((digits.length == 12 || digits.length == 13) && digits.startsWith('55')) {
    digits = digits.substring(2);
  }
  return RegExp(r'^[1-9]\d[2-9]\d{7,8}$').hasMatch(digits) &&
      !RegExp(r'^(\d)\1+$').hasMatch(digits);
}

String? moduleMoneyPayload(String raw) {
  var value = raw.replaceAll(RegExp(r'R\$|\s'), '');
  if (value.contains(',')) value = value.replaceAll('.', '').replaceAll(',', '.');
  final number = double.tryParse(value);
  if (number == null || !number.isFinite || number < 0) return null;
  return number.toStringAsFixed(2);
}

String moduleMoneyLabel(Object? raw) {
  if (raw == null || raw.toString().trim().isEmpty) return '—';
  final value = raw is num ? raw : double.tryParse(moduleMoneyPayload(raw.toString()) ?? '');
  return value == null ? '—' : NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(value);
}
