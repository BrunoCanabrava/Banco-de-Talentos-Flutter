import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/listing.dart';
import 'admin_screen.dart';
import 'meu_espaco_screen.dart';
import '../services/repository.dart';
import '../widgets/listing_card.dart';

class HomeScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final bool ehAdmin;

  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
    this.ehAdmin = false,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Repository _repo = Repository();
  final TextEditingController _bairro = TextEditingController();

  ListingType _tipo = ListingType.prestadores;
  int? _categoriaId;
  List<Categoria> _categorias = [];
  List<Listing> _itens = [];
  int _pagina = 0;
  bool _carregando = true;
  bool _temMais = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarCategorias();
    _buscar();
  }

  @override
  void dispose() {
    _bairro.dispose();
    super.dispose();
  }

  Future<void> _carregarCategorias() async {
    try {
      final dados = await _repo.categorias();
      if (mounted) setState(() => _categorias = dados);
    } catch (_) {
      // A busca continua funcionando sem o filtro de categoria.
    }
  }

  Future<void> _buscar({bool reiniciar = true}) async {
    if (reiniciar) _pagina = 0;
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final dados = await _repo.listar(
        tipo: _tipo,
        pagina: _pagina,
        categoriaId: _categoriaId,
        bairro: _bairro.text,
      );
      if (!mounted) return;
      setState(() {
        _itens = reiniciar ? dados : [..._itens, ...dados];
        _temMais = dados.length == pageSize;
        _pagina++;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar. Verifique sua conexão.';
        _carregando = false;
        _temMais = false;
      });
    }
  }

  void _trocarTipo(Set<ListingType> selecionado) {
    setState(() => _tipo = selecionado.first);
    _buscar();
  }

  Future<void> _sair() async {
    await Supabase.instance.client.auth.signOut();
  }

  void _alternarTema() {
    final proximo = widget.themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    widget.onThemeChanged(proximo);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Banco de Talentos'),
        actions: [
          IconButton(
            tooltip: 'Meu espaço',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MeuEspacoScreen(
                  themeMode: widget.themeMode,
                  onThemeChanged: widget.onThemeChanged,
                ),
              ),
            ),
            icon: const Icon(Icons.person_outline),
          ),
          if (widget.ehAdmin)
            IconButton(
              tooltip: 'Moderação',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminScreen(
                    themeMode: widget.themeMode,
                    onThemeChanged: widget.onThemeChanged,
                  ),
                ),
              ),
              icon: const Icon(Icons.admin_panel_settings_outlined),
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
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  SegmentedButton<ListingType>(
                    segments: const [
                      ButtonSegment(
                        value: ListingType.prestadores,
                        label: Text('Profissionais'),
                        icon: Icon(Icons.handyman_outlined),
                      ),
                      ButtonSegment(
                        value: ListingType.vagas,
                        label: Text('Vagas'),
                        icon: Icon(Icons.work_outline),
                      ),
                    ],
                    selected: {_tipo},
                    onSelectionChanged: _trocarTipo,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int?>(
                    initialValue: _categoriaId,
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Todas as categorias'),
                      ),
                      ..._categorias.map(
                        (c) => DropdownMenuItem<int?>(
                          value: c.id,
                          child: Text(c.nome),
                        ),
                      ),
                    ],
                    onChanged: (valor) {
                      setState(() => _categoriaId = valor);
                      _buscar();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bairro,
                    decoration: InputDecoration(
                      labelText: 'Bairro',
                      prefixIcon: const Icon(Icons.place_outlined),
                      suffixIcon: IconButton(
                        tooltip: 'Buscar',
                        onPressed: () => _buscar(),
                        icon: const Icon(Icons.search),
                      ),
                    ),
                    onSubmitted: (_) => _buscar(),
                  ),
                ],
              ),
            ),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _erro!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _buscar(),
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                ),
              ),
            Expanded(child: _lista()),
          ],
        ),
      ),
    );
  }

  Widget _lista() {
    if (_carregando && _itens.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null && _itens.isEmpty) {
      return Center(
        child: FilledButton.tonal(
          onPressed: () => _buscar(),
          child: const Text('Recarregar'),
        ),
      );
    }
    if (_itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Nada encontrado. Tente limpar os filtros.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _buscar(),
      child: ListView.builder(
        key: PageStorageKey(_tipo),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _itens.length + (_temMais ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < _itens.length) {
            return ListingCard(item: _itens[index], tipo: _tipo);
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: OutlinedButton(
              onPressed: _carregando ? null : () => _buscar(reiniciar: false),
              child: _carregando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Ver mais'),
            ),
          );
        },
      ),
    );
  }
}
