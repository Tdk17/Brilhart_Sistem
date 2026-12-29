import 'package:url_launcher/url_launcher.dart';

import '../../features/shared/module_format.dart';

class ExternalLinks {
  const ExternalLinks._();

  static Future<bool> openWhatsApp(
    String rawPhone, {
    String message =
        'Olá! Aqui é da BrilhArte Laqueamentos. Estamos entrando em contato sobre seu atendimento.',
  }) async {
    var phone = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (!validBrazilianPhone(rawPhone)) return false;
    if (phone.length == 10 || phone.length == 11) phone = '55$phone';

    final uri = Uri.https(
      'wa.me',
      '/$phone',
      {'text': message},
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !['http', 'https'].contains(uri.scheme)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
