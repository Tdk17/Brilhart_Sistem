import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/api_client.dart';
import '../../core/services/external_links.dart';
import '../../core/theme/app_theme.dart';
import 'module_format.dart';

enum ModuleFieldType { text, multiline, phone, number, money, date, file }

class ModuleField {
  const ModuleField({
    required this.key,
    required this.label,
    this.type = ModuleFieldType.text,
    this.required = false,
  });

  final String key;
  final String label;
  final ModuleFieldType type;
  final bool required;
}

enum ModuleActionType { cloud, whatsapp, navigate }

class ModuleAction {
  const ModuleAction.navigate({
    required this.label,
    required String route,
    this.icon = Icons.open_in_new,
  }) : type = ModuleActionType.navigate,
       function = route,
       payload = const {},
       confirmMessage = null,
       openReturnedUrl = false;

  const ModuleAction.cloud({
    required this.label,
    required this.function,
    this.icon = Icons.play_arrow_outlined,
    this.payload = const {},
    this.confirmMessage,
    this.openReturnedUrl = false,
  }) : type = ModuleActionType.cloud;

  const ModuleAction.whatsapp({
    this.label = 'Chamar no WhatsApp',
    this.icon = Icons.chat_outlined,
  })  : type = ModuleActionType.whatsapp,
        function = null,
        payload = const {},
        confirmMessage = null,
        openReturnedUrl = false;

  final String label;
  final IconData icon;
  final ModuleActionType type;
  final String? function;
  final Map<String, dynamic> payload;
  final String? confirmMessage;
  final bool openReturnedUrl;
}

class ModulePage extends StatefulWidget {
  const ModulePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.listFunction,
    required this.icon,
    this.createFunction,
    this.updateFunction,
    this.deleteFunction,
    this.fields = const [],
    this.actions = const [],
    this.originBadge = false,
    this.allowCreate = true,
  });

  final String title;
  final String subtitle;
  final String listFunction;
  final String icon;
  final String? createFunction;
  final String? updateFunction;
  final String? deleteFunction;
  final List<ModuleField> fields;
  final List<ModuleAction> actions;
  final bool originBadge;
  final bool allowCreate;

  @override
  State<ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends State<ModulePage> {
  final _search = TextEditingController();
  String _status = '';
  List<dynamic> items = const [];
  bool loading = true;
  Object? error;
  int _loadVersion = 0;
  final Set<String> _runningActions = {};

  List<String> get _statuses => switch (widget.icon) {
    'solicitacoes' => const ['Novo', 'Em atendimento', 'Aguardando cliente', 'Convertido em orçamento', 'Não convertido/Encerrado'],
    'orcamentos' => const ['Rascunho', 'Aguardando', 'Aprovado', 'Rejeitado', 'Cancelado'],
    'producao' => const ['Aguardando', 'Em Produção', 'Concluído', 'Cancelado'],
    'contratos' => const ['Rascunho', 'Enviado', 'Aceito/Assinado', 'Cancelado'],
    _ => const [],
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final loadVersion = ++_loadVersion;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await GetIt.I<ApiClient>().cloud(widget.listFunction, {
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
        if (_status.isNotEmpty) 'status': _status,
      });
      final raw = result['items'] ?? result['data'] ?? result['results'] ?? const [];
      if (mounted && loadVersion == _loadVersion) setState(() => items = raw is List ? raw : [raw]);
    } catch (e) {
      if (mounted && loadVersion == _loadVersion) setState(() => error = e);
    } finally {
      if (mounted && loadVersion == _loadVersion) setState(() => loading = false);
    }
  }

  String _idOf(Map<String, dynamic> item) => '${item['objectId'] ?? item['id'] ?? ''}';

  IconData get _moduleIcon {
    switch (widget.icon) {
      case 'clientes':
        return Icons.people_alt_outlined;
      case 'solicitacoes':
        return Icons.notifications_active_outlined;
      case 'orcamentos':
        return Icons.request_quote_outlined;
      case 'producao':
        return Icons.precision_manufacturing_outlined;
      case 'contratos':
        return Icons.description_outlined;
      case 'documentos':
        return Icons.folder_copy_outlined;
      default:
        return Icons.dashboard_customize_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 26, 28, 40),
        children: [
          _pageHeader(),
          const SizedBox(height: 22),
          _summaryStrip(),
          const SizedBox(height: 18),
          _filters(),
          const SizedBox(height: 18),
          if (loading)
            _loadingState()
          else if (error != null)
            _errorCard()
          else if (items.isEmpty)
            _emptyState()
          else if (MediaQuery.sizeOf(context).width >= 1100)
            _recordsTable()
          else
            ...items.map((raw) {
              final item = raw is Map
                  ? Map<String, dynamic>.from(raw)
                  : <String, dynamic>{'value': raw};
              return _recordCard(item);
            }),
        ],
      ),
    );
  }

  Widget _recordsTable() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: DataTable(
            headingRowColor: const WidgetStatePropertyAll(AppColors.surfaceElevated),
            headingTextStyle: const TextStyle(color: AppColors.textMuted, fontSize: 11, letterSpacing: .8, fontWeight: FontWeight.w700),
            dataRowMinHeight: 70,
            dataRowMaxHeight: 78,
            columnSpacing: 28,
            columns: const [
              DataColumn(label: Text('REGISTRO / CLIENTE')),
              DataColumn(label: Text('SITUAÇÃO')),
              DataColumn(label: Text('VALOR')),
              DataColumn(label: Text('PRAZO / DATA')),
              DataColumn(label: Text('AÇÕES')),
            ],
            rows: items.map((raw) {
              final item = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
              final title = '${item['name'] ?? item['clientName'] ?? item['number'] ?? item['serviceType'] ?? 'Registro'}';
              final description = '${item['description'] ?? item['type'] ?? item['phone'] ?? item['cityAddress'] ?? ''}';
              final status = moduleStatus(item['status']).isEmpty ? '—' : moduleStatus(item['status']);
              return DataRow(cells: [
                DataCell(SizedBox(width: 250, child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                )), onTap: () => _showDetails(item)),
                DataCell(_softBadge(Icons.circle, status, _statusColor(status))),
                DataCell(Text(moduleMoneyLabel(item['value']))),
                DataCell(Text(moduleDateLabel(item['dueDate'] ?? item['date'] ?? item['dueDateText']))),
                DataCell(TextButton.icon(onPressed: () => _showDetails(item), icon: const Icon(Icons.arrow_forward, size: 16), label: const Text('Abrir'))),
              ]);
            }).toList(),
          ),
        ),
      )),
    );
  }

  Widget _pageHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.primary.withValues(alpha: .32)),
              ),
              child: Icon(_moduleIcon, color: AppColors.primary, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.4),
                  ),
                  const SizedBox(height: 6),
                  Text(widget.subtitle, style: const TextStyle(color: AppColors.textMuted, height: 1.4)),
                ],
              ),
            ),
          ],
        );

        final action = widget.allowCreate && widget.createFunction != null
            ? FilledButton.icon(
                onPressed: () => _showForm(),
                icon: const Icon(Icons.add),
                label: const Text('Novo registro'),
              )
            : null;

        if (constraints.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              if (action != null) ...[
                const SizedBox(height: 16),
                action,
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: title),
            if (action != null) ...[
              const SizedBox(width: 20),
              action,
            ],
          ],
        );
      },
    );
  }

  Widget _summaryStrip() {
    final visibleCount = items.length;
    final withStatus = items.where((raw) {
      if (raw is! Map) return false;
      final status = raw['status']?.toString() ?? '';
      return status.isNotEmpty;
    }).length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _summaryItem(Icons.inventory_2_outlined, '$visibleCount', 'registros exibidos'),
          _summaryItem(Icons.flag_outlined, '$withStatus', 'com status'),
          _summaryItem(Icons.sync_outlined, loading ? 'Atualizando' : error != null ? 'Indisponível' : 'Atualizado', 'dados da operação'),
        ],
      ),
    );
  }

  Widget _summaryItem(IconData icon, String value, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }

  Widget _filters() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final search = TextField(
            controller: _search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Buscar por nome, telefone, número ou descrição',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(tooltip: 'Buscar', onPressed: _load, icon: const Icon(Icons.arrow_forward)),
            ),
          );
          final status = DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(
              labelText: 'Status',
              prefixIcon: Icon(Icons.filter_alt_outlined),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Todos os status')),
              for (final status in _statuses) DropdownMenuItem(value: status, child: Text(status)),
            ],
            onChanged: (value) {
              setState(() => _status = value ?? '');
              _load();
            },
          );
          final refresh = SizedBox(
            height: 54,
            child: OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Atualizar'),
            ),
          );

          if (constraints.maxWidth < 780) {
            return Column(
              children: [
                search,
                const SizedBox(height: 10),
                if (_statuses.isNotEmpty) ...[status, const SizedBox(height: 10)],
                SizedBox(width: double.infinity, child: refresh),
              ],
            );
          }
          return Row(children: [
            Expanded(flex: 3, child: search),
            const SizedBox(width: 10),
            if (_statuses.isNotEmpty) ...[Expanded(flex: 2, child: status), const SizedBox(width: 10)],
            refresh,
          ]);
        },
      ),
    );
  }

  Widget _loadingState() => Container(
        padding: const EdgeInsets.symmetric(vertical: 72),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Carregando informações...', style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );

  Widget _emptyState() => Container(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(_moduleIcon, color: AppColors.primary, size: 30),
            ),
            const SizedBox(height: 16),
            const Text('Nenhum registro encontrado', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            const SizedBox(height: 6),
            Text(
              widget.allowCreate ? 'Altere os filtros ou adicione um novo registro para começar.' : 'As solicitações recebidas pelo formulário público aparecem aqui.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      );

  Widget _errorCard() => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.danger.withValues(alpha: .35)),
        ),
        child: Column(children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.danger, size: 42),
          const SizedBox(height: 12),
          const Text('Não foi possível carregar os dados.', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          Text('$error', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Tentar novamente')),
        ]),
      );

  Widget _recordCard(Map<String, dynamic> item) {
    final title = item['name'] ?? item['clientName'] ?? item['number'] ?? item['title'] ?? item['serviceType'] ?? 'Registro';
    final status = moduleStatus(item['status']);
    final origin = item['origin']?.toString();
    final subtitle = item['phone'] ?? item['description'] ?? item['cityAddress'] ?? item['value'] ?? '';
    final value = item['value'];
    final dueDate = item['dueDate'] ?? item['date'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showDetails(item),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$title', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  if ('$subtitle'.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      '$subtitle',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textMuted, height: 1.35),
                    ),
                  ],
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.originBadge && origin != null && origin.isNotEmpty)
                        _softBadge(Icons.source_outlined, 'Origem: $origin', AppColors.textSecondary),
                      if (status.isNotEmpty)
                        _softBadge(Icons.circle, status, _statusColor(status)),
                      if (value != null && '$value'.isNotEmpty)
                        _softBadge(Icons.payments_outlined, moduleMoneyLabel(value), AppColors.primarySoft),
                      if (dueDate != null && '$dueDate'.isNotEmpty)
                        _softBadge(Icons.event_outlined, moduleDateLabel(dueDate), AppColors.textSecondary),
                    ],
                  ),
                ],
              );

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_moduleIcon, color: AppColors.primary, size: 23),
                  ),
                  const SizedBox(width: 15),
                  Expanded(child: details),
                  const SizedBox(width: 12),
                  const Icon(Icons.chevron_right, color: AppColors.primary),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _softBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    final value = status.toLowerCase();
    if (value.contains('conclu') || value.contains('aprov') || value.contains('assinado')) return AppColors.success;
    if (value.contains('cancel') || value.contains('atras')) return AppColors.danger;
    if (value.contains('produção') || value.contains('atendimento')) return AppColors.primary;
    return AppColors.textSecondary;
  }

  static const _visibleFields = [
    'name', 'clientName', 'phone', 'clientPhone', 'cityAddress', 'status',
    'type', 'number', 'baseColor', 'serviceType', 'description', 'measurements',
    'additionalMeasurements', 'value', 'paymentMethod', 'dueDate', 'date',
    'origin', 'content', 'note', 'createdAt', 'updatedAt', 'completedAt',
  ];

  String _displayValue(String key, Object? value) {
    if (['dueDate', 'date', 'createdAt', 'updatedAt', 'completedAt'].contains(key)) {
      return moduleDateLabel(value);
    }
    if (key == 'value') return moduleMoneyLabel(value);
    if (key == 'status') return moduleStatus(value);
    return value?.toString() ?? '';
  }

  bool _actionAllowed(ModuleAction action, Map<String, dynamic> item) {
    if (action.type == ModuleActionType.whatsapp) {
      return validBrazilianPhone('${item['phone'] ?? item['whatsapp'] ?? item['clientPhone'] ?? ''}');
    }
    final status = moduleStatus(item['status']);
    if (action.function == 'v1-quotes-convert-service') {
      return status == 'Aprovado' && '${item['serviceId'] ?? ''}'.isEmpty;
    }
    if (action.function == 'v1-services-complete') {
      return status != 'Concluído' && status != 'Cancelado';
    }
    return true;
  }

  Widget _history(Future<Map<String, dynamic>> future) {
    const sections = {'quoteRequests':'Solicitações', 'quotes':'Orçamentos', 'services':'Serviços', 'contracts':'Contratos', 'documents':'Documentos'};
    return FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text('Não foi possível carregar o histórico: ${snapshot.error}');
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final data = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Histórico do cliente', style: TextStyle(fontWeight: FontWeight.w800)),
            for (final section in sections.entries) ...[
              const SizedBox(height: 10),
              Text(section.value, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (data[section.key] is List && (data[section.key] as List).isNotEmpty) ...[
                for (final raw in data[section.key] as List)
                  if (raw is Map)
                    ListTile(
                      dense: true, contentPadding: EdgeInsets.zero,
                      title: Text('${raw['description'] ?? raw['type'] ?? raw['serviceType'] ?? section.value}'),
                      subtitle: Text([moduleStatus(raw['status']), moduleDateLabel(raw['dueDate'] ?? raw['date'] ?? raw['createdAt']), if(raw['value'] != null) moduleMoneyLabel(raw['value'])].where((v) => v.isNotEmpty).join(' • ')),
                    ),
              ] else const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Text('Nenhum registro', style: TextStyle(color: AppColors.textMuted))),
            ],
          ],
        );
      },
    );
  }

  Future<void> _showDetails(Map<String, dynamic> item) async {
    final history = widget.icon == 'clientes' ? GetIt.I<ApiClient>().cloud('v1-clients-detail', {'id': _idOf(item)}) : null;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_moduleIcon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800))),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 16,
                    children: [
                      for (final key in _visibleFields)
                        if (item[key] != null && _displayValue(key, item[key]).trim().isNotEmpty)
                          SizedBox(
                            width: 210,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_fieldLabel(key), style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              SelectableText(_displayValue(key, item[key]), style: const TextStyle(fontWeight: FontWeight.w600)),
                            ]),
                          ),
                    ],
                  ),
                ),
                if (history != null) ...[const SizedBox(height: 18), _history(history)],
                if (widget.actions.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text('Ações rápidas', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final action in widget.actions)
                        OutlinedButton.icon(
                          onPressed: !_actionAllowed(action, item) ? null : () {
                            if (action.type != ModuleActionType.whatsapp) Navigator.pop(dialogContext);
                            _runAction(action, item);
                          },
                          icon: Icon(action.icon),
                          label: Text(action.label),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (widget.updateFunction != null && widget.fields.isNotEmpty && item['generated'] != true)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showForm(item: item);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar'),
            ),
          if (widget.deleteFunction != null)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _delete(item);
              },
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              label: const Text('Excluir', style: TextStyle(color: AppColors.danger)),
            ),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Fechar')),
        ],
      ),
    );
  }

  String _fieldLabel(String key) {
    const labels = {
      'objectId': 'ID',
      'clientId': 'Cliente',
      'clientName': 'Cliente',
      'clientPhone': 'Telefone',
      'name': 'Nome',
      'phone': 'Telefone / WhatsApp',
      'cityAddress': 'Endereço / cidade',
      'serviceType': 'Tipo de serviço',
      'description': 'Descrição',
      'value': 'Valor',
      'paymentMethod': 'Forma de pagamento',
      'dueDate': 'Prazo / data',
      'measurements': 'Metragem',
      'additionalMeasurements': 'Metragem adicional',
      'baseColor': 'Cor base',
      'status': 'Status',
      'origin': 'Origem',
      'number': 'Número',
      'type': 'Tipo',
      'date': 'Data',
      'note': 'Observação',
      'content': 'Cláusulas e condições',
      'completedAt': 'Concluído em',
      'createdAt': 'Criado em',
      'updatedAt': 'Atualizado em',
    };
    return labels[key] ?? key;
  }

  Future<void> _runAction(ModuleAction action, Map<String, dynamic> item) async {
    if (action.type == ModuleActionType.navigate) {
      context.go(Uri(path: action.function, queryParameters: {'serviceId': _idOf(item)}).toString());
      return;
    }
    if (action.type == ModuleActionType.whatsapp) {
      final phone = '${item['phone'] ?? item['whatsapp'] ?? item['clientPhone'] ?? ''}';
      if (!validBrazilianPhone(phone)) {
        _snack('Registro sem telefone válido.');
        return;
      }
      final opened = await ExternalLinks.openWhatsApp(phone);
      if (!opened) _snack('Não foi possível abrir o WhatsApp.');
      return;
    }

    if (action.confirmMessage != null) {
      final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(action.label),
              content: Text(action.confirmMessage!),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
              ],
            ),
          ) ??
          false;
      if (!confirmed) return;
    }

    final actionKey = '${action.function}:${_idOf(item)}';
    if (!_runningActions.add(actionKey)) return;
    try {
      final result = await GetIt.I<ApiClient>().cloud(action.function!, {
        'id': _idOf(item),
        ...action.payload,
      });
      if (action.openReturnedUrl) {
        final url = result['url'] ?? result['pdfUrl'] ?? result['downloadUrl'] ?? result['fileUrl'];
        if (url == null || '$url'.isEmpty) {
          _snack('Documento gerado, mas o backend não retornou a URL.');
        } else {
          final opened = await ExternalLinks.openUrl('$url');
          if (!opened) _snack('Não foi possível abrir o documento.');
        }
      } else {
        _snack('${action.label} concluído.');
      }
      await _load();
    } catch (e) {
      _snack('Erro: $e');
    } finally {
      _runningActions.remove(actionKey);
    }
  }

  Future<void> _showForm({Map<String, dynamic>? item}) async {
    final editing = item != null;
    final controllers = <String, TextEditingController>{};
    final files = <String, PlatformFile>{};
    final original = <String, String>{};
    const references = {'clientId':'v1-clients-list', 'serviceId':'v1-services-list', 'quoteId':'v1-quotes-list'};
    final options = <String, List<Map<String, dynamic>>>{};
    try {
      await Future.wait(references.entries.where((entry) => widget.fields.any((f) => f.key == entry.key)).map((entry) async {
        final result = await GetIt.I<ApiClient>().cloud(entry.value);
        final records = result['items'];
        options[entry.key] = records is List ? records.whereType<Map>().map((r) => Map<String,dynamic>.from(r)).toList() : [];
      }));
    } catch (e) {
      _snack('Não foi possível carregar os vínculos: $e');
      return;
    }
    if (!mounted) return;

    for (final field in widget.fields) {
      if (field.type == ModuleFieldType.file) continue;
      final raw = item?[field.key];
      var initial = raw?.toString() ?? '';
      if (field.type == ModuleFieldType.date) initial = moduleDateInput(raw ?? item?['dueDateText']);
      if (field.key == 'status') {
        initial = moduleStatus(raw);
        if (!editing && _statuses.isNotEmpty) {
          initial = widget.icon == 'orcamentos' || widget.icon == 'producao' ? 'Aguardando' : _statuses.first;
        }
      }
      if (field.key == 'origin' && !editing) initial = 'Manual';
      original[field.key] = initial;
      controllers[field.key] = TextEditingController(text: initial);
    }
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? formError;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocalState) {
          Future<void> chooseFile(ModuleField field) async {
            FilePickerResult? result;
            try { result = await FilePicker.platform.pickFiles(allowMultiple: false, withData: true); } catch (e) {
              if (dialogContext.mounted) setLocalState(() => formError = 'Não foi possível selecionar o arquivo: $e');
              return;
            }
            if (!dialogContext.mounted) return;
            if (result == null || result.files.isEmpty) return;
            final file = result.files.first;
            if (file.bytes == null) {
              setLocalState(() => formError = 'Não foi possível ler o arquivo selecionado.');
              return;
            }
            if (file.size > 12 * 1024 * 1024) {
              setLocalState(() => formError = 'Arquivo muito grande. Limite: 12 MB.');
              return;
            }
            setLocalState(() { files[field.key] = file; formError = null; });
          }

          String? validateField(ModuleField field, String? raw) {
            final value = raw?.trim() ?? '';
            if (editing && value == original[field.key]) return null;
            if (field.required && value.isEmpty) return 'Campo obrigatório.';
            if (value.isEmpty) return null;
            if (field.type == ModuleFieldType.phone && !validBrazilianPhone(value)) return 'Informe um telefone válido com DDD.';
            if (field.type == ModuleFieldType.date && moduleDate(value) == null) return 'Data inválida. Use dd/mm/aaaa.';
            if (field.type == ModuleFieldType.money && moduleMoneyPayload(value) == null) return 'Informe um valor válido.';
            return null;
          }

          Widget referenceField(ModuleField field) {
            final chosen = controllers[field.key]!.text;
            final client = controllers['clientId']?.text ?? '';
            final choices = <String, String>{};
            for (final record in options[field.key] ?? <Map<String,dynamic>>[]) {
              final id = _idOf(record);
              if (id.isEmpty) continue;
              if (field.key == 'clientId') {
                if (record['active'] == false && id != chosen) continue;
                choices[id] = [record['name'] ?? 'Cliente', record['phone'] ?? ''].where((v) => v.toString().isNotEmpty).join(' • ');
              } else {
                if (client.isEmpty || record['clientId']?.toString() != client) continue;
                choices[id] = [record['description'] ?? record['serviceType'] ?? 'Registro', moduleDateLabel(record['dueDate']), moduleStatus(record['status'])].where((v) => v.toString().isNotEmpty).join(' • ');
              }
            }
            if (chosen.isNotEmpty && !choices.containsKey(chosen)) {
              choices[chosen] = field.key == 'clientId' ? '${item?['clientName'] ?? 'Cliente vinculado'}' : 'Vínculo existente';
            }
            return DropdownButtonFormField<String>(
              key: ValueKey('${field.key}:${field.key == 'clientId' ? '' : client}'),
              initialValue: chosen,
              isExpanded: true,
              decoration: InputDecoration(labelText: field.label),
              items: [
                DropdownMenuItem(value: '', child: Text(field.required ? 'Selecione' : 'Sem vínculo')),
                for (final entry in choices.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value, overflow: TextOverflow.ellipsis)),
              ],
              validator: (v) => validateField(field, v),
              onChanged: saving ? null : (value) => setLocalState(() {
                controllers[field.key]!.text = value ?? '';
                if (field.key == 'clientId' && chosen != value) {
                  controllers['serviceId']?.clear();
                  controllers['quoteId']?.clear();
                }
              }),
            );
          }

          Future<void> pickDate(ModuleField field) async {
            final initial = moduleDate(controllers[field.key]!.text);
            final selection = await showDatePicker(
              context: dialogContext,
              firstDate: DateTime(1900),
              lastDate: DateTime(2100, 12, 31),
              initialDate: initial != null && initial.year >= 1900 && initial.year <= 2100 ? initial : DateTime.now(),
            );
            if (selection != null && dialogContext.mounted) {
              setLocalState(() => controllers[field.key]!.text = moduleDateInput(selection));
            }
          }

          Future<void> save() async {
            if (!(formKey.currentState?.validate() ?? false)) return;
            for (final field in widget.fields.where((field) => field.type == ModuleFieldType.file && field.required)) {
              if (!editing && files[field.key] == null) {
                setLocalState(() => formError = 'Selecione ${field.label}.');
                return;
              }
            }

            setLocalState(() { saving = true; formError = null; });
            try {
              final payload = <String, dynamic>{if (editing) 'id': _idOf(item)};
              for (final field in widget.fields) {
                if (field.type == ModuleFieldType.file) {
                  final file = files[field.key];
                  if (file != null && file.bytes != null) {
                    payload[field.key] = {'name': file.name, 'base64': base64Encode(file.bytes!)};
                  }
                } else {
                  final value = controllers[field.key]!.text.trim();
                  if (editing && value == original[field.key]) continue;
                  payload[field.key] = field.type == ModuleFieldType.date ? moduleDatePayload(value) : field.type == ModuleFieldType.money && value.isNotEmpty ? moduleMoneyPayload(value) : value;
                }
              }

              await GetIt.I<ApiClient>().cloud(editing ? widget.updateFunction! : widget.createFunction!, payload);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              _snack(editing ? 'Registro atualizado.' : 'Registro criado.');
              await _load();
            } catch (e) {
              if (dialogContext.mounted) setLocalState(() => formError = '$e');
            } finally {
              if (dialogContext.mounted) setLocalState(() => saving = false);
            }
          }

          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
            contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 6),
            title: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(editing ? Icons.edit_outlined : Icons.add, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(editing ? 'Editar registro' : 'Novo registro', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(widget.title, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 680,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        for (final field in widget.fields) ...[
                          if (field.type == ModuleFieldType.file)
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: saving ? null : () => chooseFile(field),
                                icon: const Icon(Icons.attach_file),
                                label: Text(files[field.key]?.name ?? field.label),
                              ),
                            )
                          else if (references.containsKey(field.key))
                            referenceField(field)
                          else if (field.key == 'status' && _statuses.isNotEmpty)
                            DropdownButtonFormField<String>(
                              initialValue: controllers[field.key]!.text,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: field.label),
                              items: [
                                for (final status in {..._statuses, controllers[field.key]!.text})
                                  DropdownMenuItem(value: status, child: Text(status.isEmpty ? 'Selecione' : status)),
                              ],
                              validator: (value) => validateField(field, value),
                              onChanged: saving ? null : (value) => controllers[field.key]!.text = value ?? '',
                            )
                          else
                            TextFormField(
                              controller: controllers[field.key],
                              enabled: !saving,
                              autovalidateMode: AutovalidateMode.onUserInteraction,
                              minLines: field.type == ModuleFieldType.multiline ? 3 : 1,
                              maxLines: field.type == ModuleFieldType.multiline ? 6 : 1,
                              keyboardType: _keyboardType(field.type),
                              validator: (value) => validateField(field, value),
                              decoration: InputDecoration(
                                labelText: field.label,
                                hintText: field.type == ModuleFieldType.date ? 'dd/mm/aaaa' : null,
                                suffixIcon: field.type == ModuleFieldType.date ? IconButton(tooltip: 'Selecionar data', onPressed: saving ? null : () => pickDate(field), icon: const Icon(Icons.event_outlined)) : null,
                              ),
                            ),
                          const SizedBox(height: 12),
                        ],
                        if (formError != null) Text(formError!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: saving
                    ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(editing ? 'Salvar alterações' : 'Criar registro'),
              ),
            ],
          );
        },
      ),
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  TextInputType _keyboardType(ModuleFieldType type) {
    switch (type) {
      case ModuleFieldType.phone:
        return TextInputType.phone;
      case ModuleFieldType.number:
      case ModuleFieldType.money:
        return const TextInputType.numberWithOptions(decimal: true);
      default:
        return TextInputType.text;
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Excluir registro'),
            content: const Text('Confirma a exclusão? As regras de segurança do backend serão aplicadas.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;

    try {
      await GetIt.I<ApiClient>().cloud(widget.deleteFunction!, {'id': _idOf(item)});
      _snack('Registro excluído.');
      await _load();
    } catch (e) {
      _snack('Erro: $e');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
