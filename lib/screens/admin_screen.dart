import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/listing.dart';
import '../models/moderation.dart';
import '../services/repository.dart';

/// Fila de aprovação do site original: prestadores e vagas pendentes,
/// com as ações "Aprovar" e "Reprovar".
class AdminScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const AdminScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final Repository _repo = Repository();
  List<ModerationItem> _itens = [];
  bool _carregando = true;
  bool _processando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final itens = await _repo.pendentes();
      if (mounted) setState(() => _itens = itens);
    } catch (e) {
      if (mounted) setState(() => _erro = 'Erro ao carregar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _moderar(ModerationItem item, String status, String? motivo) async {
    setState(() => _processando = true);
    try {
      await _repo.moderar(
        tipo: item.tipo,
        id: item.id,
        status: status,
        motivo: motivo,
      );
      _aviso(status == 'aprovado' ? 'Aprovado.' : 'Reprovado.');
      await _carregar();
    } on PostgrestException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível salvar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _reprovar(ModerationItem item) async {
    final motivo = await _pedirMotivo();
    if (motivo == null || motivo.isEmpty) return;
    await _moderar(item, 'reprovado', motivo);
  }

  Future<String?> _pedirMotivo() async {
    final controller = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reprovar'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Motivo da reprovação:',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final texto = controller.text.trim();
              if (texto.isEmpty) return;
              Navigator.pop(context, texto);
            },
            child: const Text('Reprovar'),
          ),
        ],
      ),
    );
    controller.dispose();
    return motivo;
  }

  void _alternarTema() {
    final proximo = widget.themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    widget.onThemeChanged(proximo);
  }

  Future<void> _sair() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderação'),
        leading: IconButton(
          tooltip: 'Voltar à busca',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            tooltip: 'Recarregar',
            onPressed: _processando ? null : _carregar,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Alternar tema',
            onPressed: _alternarTema,
            icon: Icon(widget.themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined),
          ),
          IconButton(
            tooltip: 'Sair',
            onPressed: _sair,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(child: _corpo()),
    );
  }

  Widget _corpo() {
    if (_carregando && _itens.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null && _itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erro!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: _carregar,
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }
    if (_itens.isEmpty) {
      return const Center(child: Text('Nenhuma pendência.'));
    }

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _itens.length,
        itemBuilder: (context, index) =>
            _card(context, _itens[index]),
      ),
    );
  }

  Widget _card(BuildContext context, ModerationItem item) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(item.tipoLabel),
                  visualDensity: VisualDensity.compact,
                ),
                if (item.fotoUrl != null && item.fotoUrl!.isNotEmpty) ...[
                  const Spacer(),
                  ClipOval(
                    child: Image.network(
                      item.fotoUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => CircleAvatar(
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.person_outline,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.titulo,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${item.categoriaNome ?? '—'} · ${item.bairro}, ${item.cidade}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (item.descricao.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(item.descricao, style: theme.textTheme.bodyMedium),
            ],
            if (item.motivoReprovacao != null &&
                item.motivoReprovacao!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Motivo: ${item.motivoReprovacao}',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: () => _abrirWhatsApp(item),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Chamar no WhatsApp'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _processando
                        ? null
                        : () => _moderar(item, 'aprovado', null),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Aprovar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _processando ? null : () => _reprovar(item),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reprovar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _abrirWhatsApp(ModerationItem item) async {
    final mensagem = item.tipo == ListingType.vagas
        ? 'Olá! Vi a vaga "${item.titulo}" no Banco de Talentos.'
        : 'Olá! Vi seu perfil no Banco de Talentos.';
    final digits = item.whatsapp.replaceAll(RegExp(r'\D'), '');
    final numero = digits.length <= 11 ? '55$digits' : digits;
    final uri = Uri.parse(
      'https://wa.me/$numero?text=${Uri.encodeComponent(mensagem)}',
    );
    final aberto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aberto && mounted) {
      _aviso('Não foi possível abrir o WhatsApp.');
    }
  }
}
