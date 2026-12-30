import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/services/api_client.dart';
import 'quote_pdf.dart';

class QuotePdfPage extends StatefulWidget {
  const QuotePdfPage({super.key, required this.quoteId});
  final String quoteId;

  @override
  State<QuotePdfPage> createState() => _QuotePdfPageState();
}

class _ReadyPdf {
  const _ReadyPdf(this.bytes, this.filename);
  final Uint8List bytes;
  final String filename;
}

class _QuotePdfPageState extends State<QuotePdfPage> {
  late Future<_ReadyPdf> _pdf;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _pdf = _load();
  }

  Future<_ReadyPdf> _load() async {
    final api = GetIt.I<ApiClient>();
    final responses = await Future.wait([
      api.cloud('v1-quotes-detail', {'id': widget.quoteId}),
      api.cloud('v1-company-settings-get'),
    ]);
    final quote = responses[0];
    final settings = responses[1];
    final logo = await rootBundle.load('assets/images/brilhart_print.jpg');
    final bytes = await buildQuotePdf(
      quote: quote,
      settings: settings,
      logoBytes: logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes),
    );
    return _ReadyPdf(bytes, quotePdfFilename(quote));
  }

  Future<void> _action(Future<void> Function() run) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await run();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível concluir a ação: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _save(_ReadyPdf pdf) => _action(() async {
    await FilePicker.platform.saveFile(
      dialogTitle: 'Salvar orçamento em PDF',
      fileName: pdf.filename,
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: pdf.bytes,
    );
  });

  Future<void> _print(_ReadyPdf pdf) => _action(() async {
    await Printing.layoutPdf(
      name: pdf.filename,
      format: PdfPageFormat.a4,
      dynamicLayout: false,
      onLayout: (_) async => pdf.bytes,
    );
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Orçamento em PDF')),
    body: FutureBuilder<_ReadyPdf>(
      future: _pdf,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 12),
                  const Text('Não foi possível gerar o orçamento.'),
                  Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => setState(() => _pdf = _load()),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
          );
        }
        final pdf = snapshot.data;
        if (pdf == null) return const Center(child: CircularProgressIndicator());
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _working ? null : () => _save(pdf),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Salvar PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _working ? null : () => _print(pdf),
                    icon: const Icon(Icons.print_outlined),
                    label: const Text('Imprimir'),
                  ),
                ],
              ),
            ),
            if (_working) const LinearProgressIndicator(),
            Expanded(
              child: PdfPreview(
                build: (_) async => pdf.bytes,
                initialPageFormat: PdfPageFormat.a4,
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
                useActions: false,
                maxPageWidth: 770,
                onError: (context, error) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'A prévia não pôde ser exibida neste dispositivo. '
                      'Use Salvar PDF para acessar o arquivo.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
