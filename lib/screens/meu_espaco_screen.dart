import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/listing.dart';
import '../models/meu_espaco.dart';
import '../services/repository.dart';

/// Área do usuário do site original: perfil do prestador e vagas do
/// contratante. Administradores veem as duas áreas em abas, como no HTML.
class MeuEspacoScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const MeuEspacoScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<MeuEspacoScreen> createState() => _MeuEspacoScreenState();
}

class _MeuEspacoScreenState extends State<MeuEspacoScreen> {
  final Repository _repo = Repository();
  final GlobalKey<FormState> _formPerfil = GlobalKey<FormState>();
  final GlobalKey<FormState> _formVaga = GlobalKey<FormState>();

  final TextEditingController _nome = TextEditingController();
  final TextEditingController _descricaoPerfil = TextEditingController();
  final TextEditingController _bairroPerfil = TextEditingController();
  final TextEditingController _cidadePerfil = TextEditingController();
  final TextEditingController _whatsappPerfil = TextEditingController();

  final TextEditingController _tituloVaga = TextEditingController();
  final TextEditingController _descricaoVaga = TextEditingController();
  final TextEditingController _bairroVaga = TextEditingController();
  final TextEditingController _cidadeVaga = TextEditingController();
  final TextEditingController _whatsappVaga = TextEditingController();

  MeuPerfil? _perfil;
  MeuRegistro? _meuPrestador;
  List<MeuRegistro> _minhasVagas = [];
  List<Categoria> _categorias = [];
  int? _categoriaPerfil;
  int? _categoriaVaga;
  PlatformFile? _foto;
  String? _fotoUrl;
  bool _carregando = true;
  bool _processando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricaoPerfil.dispose();
    _bairroPerfil.dispose();
    _cidadePerfil.dispose();
    _whatsappPerfil.dispose();
    _tituloVaga.dispose();
    _descricaoVaga.dispose();
    _bairroVaga.dispose();
    _cidadeVaga.dispose();
    _whatsappVaga.dispose();
    super.dispose();
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final resultados = await Future.wait<dynamic>([
        _repo.meuPerfil(),
        _repo.categorias(),
        _repo.meuPrestador(),
        _repo.minhasVagas(),
      ]);
      if (!mounted) return;

      final perfil = resultados[0] as MeuPerfil?;
      final categorias = resultados[1] as List<Categoria>;
      final prestador = resultados[2] as MeuRegistro?;
      final vagas = resultados[3] as List<MeuRegistro>;
      final primeiraCategoria =
          categorias.isEmpty ? null : categorias.first.id;

      setState(() {
        _perfil = perfil;
        _categorias = categorias;
        _meuPrestador = prestador;
        _minhasVagas = vagas;
        _fotoUrl = prestador?.fotoUrl;
        _foto = null;
        _categoriaPerfil = prestador?.categoriaId ?? primeiraCategoria;
        _categoriaVaga ??= primeiraCategoria;

        _nome.text = prestador?.titulo ?? '';
        _descricaoPerfil.text = prestador?.descricao ?? '';
        _bairroPerfil.text = prestador?.bairro ?? '';
        _cidadePerfil.text = prestador?.cidade ?? '';
        _whatsappPerfil.text = prestador?.whatsapp ?? '';
        _carregando = false;
      });

      if (perfil == null) {
        if (mounted) {
          setState(() => _erro = 'Perfil não encontrado. Entre novamente.');
        }
      }
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Erro ao carregar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _escolherFoto() async {
    final arquivo = await FilePicker.pickFile(
      type: FileType.image,
      dialogTitle: 'Escolher foto',
    );
    if (arquivo == null || !mounted) return;
    setState(() => _foto = arquivo);
  }

  Future<void> _salvarPerfil() async {
    if (!_formPerfil.currentState!.validate()) return;
    final categoria = _categoriaPerfil;
    if (categoria == null) {
      _aviso('Selecione uma categoria.');
      return;
    }

    setState(() => _processando = true);
    try {
      var fotoUrl = _meuPrestador?.fotoUrl;
      if (_foto != null) {
        final bytes = await _foto!.readAsBytes();
        fotoUrl = await _repo.enviarFoto(bytes);
      }
      await _repo.salvarPrestador(
        id: _meuPrestador?.id,
        nome: _nome.text,
        categoriaId: categoria,
        descricao: _descricaoPerfil.text,
        bairro: _bairroPerfil.text,
        cidade: _cidadePerfil.text,
        whatsapp: _whatsappPerfil.text,
        fotoUrl: fotoUrl,
      );
      _aviso('Salvo! Seu perfil está em análise.');
      await _carregar();
    } on PostgrestException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível salvar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _salvarVaga() async {
    if (!_formVaga.currentState!.validate()) return;
    final categoria = _categoriaVaga;
    if (categoria == null) {
      _aviso('Selecione uma categoria.');
      return;
    }

    setState(() => _processando = true);
    try {
      await _repo.salvarVaga(
        titulo: _tituloVaga.text,
        categoriaId: categoria,
        descricao: _descricaoVaga.text,
        bairro: _bairroVaga.text,
        cidade: _cidadeVaga.text,
        whatsapp: _whatsappVaga.text,
      );
      _aviso('Vaga enviada! Ela aparece após a aprovação.');
      _tituloVaga.clear();
      _descricaoVaga.clear();
      _bairroVaga.clear();
      _cidadeVaga.clear();
      _whatsappVaga.clear();
      await _carregar();
    } on PostgrestException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível salvar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _executar(Future<void> Function() acao) async {
    setState(() => _processando = true);
    try {
      await acao();
      await _carregar();
    } on PostgrestException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível salvar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _confirmarExclusaoConta() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir conta'),
        content: const Text(
          'Excluir sua conta e todos os seus dados? Isso não pode ser desfeito.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;

    setState(() => _processando = true);
    try {
      await _repo.excluirConta();
      await Supabase.instance.client.auth.signOut();
      if (mounted) Navigator.of(context).pop();
    } on PostgrestException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível excluir a conta. Tente de novo.');
    } finally {
      if (mounted) setState(() => _processando = false);
    }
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
        title: const Text('Meu espaço'),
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
    if (_carregando && _perfil == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_perfil == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _erro ?? 'Não foi possível carregar seu perfil.',
                textAlign: TextAlign.center,
              ),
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

    final tema = Theme.of(context);
    return Column(
      children: [
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _erro!,
                    style: TextStyle(color: tema.colorScheme.error),
                  ),
                ),
                TextButton(
                  onPressed: _carregar,
                  child: const Text('Tentar de novo'),
                ),
              ],
            ),
          ),
        Expanded(child: _conteudo()),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: OutlinedButton.icon(
            onPressed: _processando ? null : _confirmarExclusaoConta,
            icon: const Icon(Icons.delete_forever_outlined, size: 18),
            label: const Text('Excluir minha conta e meus dados'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: tema.colorScheme.error,
              side: BorderSide(color: tema.colorScheme.error),
            ),
          ),
        ),
      ],
    );
  }

  Widget _conteudo() {
    if (_perfil!.papel == 'prestador') return _abaPerfil();
    if (_perfil!.papel == 'contratante') return _abaVagas();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.person_outline, size: 18),
                text: 'Perfil de prestador',
              ),
              Tab(
                icon: Icon(Icons.work_outline, size: 18),
                text: 'Vagas',
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [_abaPerfil(), _abaVagas()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _abaPerfil() {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'Meu perfil profissional',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (_meuPrestador != null) ...[
            const SizedBox(height: 8),
            Text(
              'Status: ${_meuPrestador!.status}',
              style: TextStyle(
                color: _meuPrestador!.status == 'reprovado'
                    ? Theme.of(context).colorScheme.error
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (_meuPrestador!.motivoReprovacao != null &&
                _meuPrestador!.motivoReprovacao!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Motivo: ${_meuPrestador!.motivoReprovacao}',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
          const SizedBox(height: 16),
          _fotoPerfil(),
          const SizedBox(height: 12),
          Form(
            key: _formPerfil,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nome,
                  validator: _obrigatorio,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                _campoCategoria(
                  value: _categoriaPerfil,
                  onChanged: (valor) =>
                      setState(() => _categoriaPerfil = valor),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descricaoPerfil,
                  maxLength: 300,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _bairroPerfil,
                  validator: _obrigatorio,
                  decoration: const InputDecoration(
                    labelText: 'Bairro',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cidadePerfil,
                  validator: _obrigatorio,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsappPerfil,
                  validator: _obrigatorio,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'WhatsApp com DDD',
                    hintText: '31999999999',
                    prefixIcon: Icon(Icons.chat_bubble_outline),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _processando ? null : _salvarPerfil,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Salvar'),
                ),
              ],
            ),
          ),
          if (_meuPrestador?.status == 'aprovado') ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _processando
                  ? null
                  : () => _executar(
                        () => _repo.alterarStatusPrestador(
                          id: _meuPrestador!.id,
                          status: 'pausado',
                        ),
                      ),
              icon: const Icon(Icons.pause_circle_outline, size: 18),
              label: const Text('Pausar perfil'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _fotoPerfil() {
    final tema = Theme.of(context);
    return Row(
      children: [
        ClipOval(
          child: _fotoUrl != null && _fotoUrl!.isNotEmpty
              ? Image.network(
                  _fotoUrl!,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _avatar(tema),
                )
              : _avatar(tema),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _processando ? null : _escolherFoto,
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: Text(
              _foto?.name ?? 'Escolher foto',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatar(ThemeData tema) {
    return Container(
      width: 56,
      height: 56,
      color: tema.colorScheme.surfaceContainerHighest,
      child: Icon(Icons.person_outline, color: tema.colorScheme.onSurfaceVariant),
    );
  }

  Widget _abaVagas() {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'Publicar vaga',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Form(
            key: _formVaga,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _tituloVaga,
                  validator: _obrigatorio,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    prefixIcon: Icon(Icons.work_outline),
                  ),
                ),
                const SizedBox(height: 12),
                _campoCategoria(
                  value: _categoriaVaga,
                  onChanged: (valor) => setState(() => _categoriaVaga = valor),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descricaoVaga,
                  maxLength: 300,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _bairroVaga,
                  validator: _obrigatorio,
                  decoration: const InputDecoration(
                    labelText: 'Bairro',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cidadeVaga,
                  validator: _obrigatorio,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsappVaga,
                  validator: _obrigatorio,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'WhatsApp com DDD',
                    hintText: '31999999999',
                    prefixIcon: Icon(Icons.chat_bubble_outline),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _processando ? null : _salvarVaga,
                  icon: const Icon(Icons.send_outlined, size: 18),
                  label: const Text('Enviar para análise'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Minhas vagas',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (_minhasVagas.isEmpty)
            const Text('Nenhuma vaga ainda.')
          else
            ..._minhasVagas.map(_cardVaga),
        ],
      ),
    );
  }

  Widget _campoCategoria({
    required int? value,
    required ValueChanged<int?> onChanged,
  }) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'Categoria',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: [
        ..._categorias.map(
          (c) => DropdownMenuItem<int>(value: c.id, child: Text(c.nome)),
        ),
      ],
      validator: (valor) => valor == null ? 'Escolha uma categoria.' : null,
      onChanged: onChanged,
    );
  }

  Widget _cardVaga(MeuRegistro vaga) {
    final tema = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              vaga.titulo,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Status: ${vaga.status}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: vaga.status == 'reprovado'
                    ? tema.colorScheme.error
                    : tema.colorScheme.onSurfaceVariant,
              ),
            ),
            if (vaga.motivoReprovacao != null &&
                vaga.motivoReprovacao!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Motivo: ${vaga.motivoReprovacao}',
                style: TextStyle(color: tema.colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 132,
                  child: OutlinedButton.icon(
                    onPressed: _processando
                        ? null
                        : () => _executar(
                              () => _repo.alterarStatusVaga(
                                id: vaga.id,
                                status: 'pausado',
                              ),
                            ),
                    icon: const Icon(Icons.pause_circle_outline, size: 18),
                    label: const Text('Pausar'),
                  ),
                ),
                SizedBox(
                  width: 136,
                  child: OutlinedButton.icon(
                    onPressed: _processando
                        ? null
                        : () => _executar(
                              () => _repo.alterarStatusVaga(
                                id: vaga.id,
                                status: 'encerrado',
                              ),
                            ),
                    icon: const Icon(Icons.stop_circle_outlined, size: 18),
                    label: const Text('Encerrar'),
                  ),
                ),
                SizedBox(
                  width: 126,
                  child: OutlinedButton.icon(
                    onPressed: _processando
                        ? null
                        : () => _executar(() => _repo.excluirVaga(vaga.id)),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Excluir'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _obrigatorio(String? valor) {
    return valor == null || valor.trim().isEmpty ? 'Campo obrigatório.' : null;
  }
}
