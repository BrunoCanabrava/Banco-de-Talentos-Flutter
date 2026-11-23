import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _nome = TextEditingController();
  String _papel = 'prestador';
  bool _aceitou = false;
  bool _criarConta = false;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    _nome.dispose();
    super.dispose();
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _entrar() async {
    if (_email.text.trim().isEmpty || _senha.text.isEmpty) {
      _aviso('Informe e-mail e senha.');
      return;
    }
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _senha.text,
      );
    } on AuthException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível entrar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _criar() async {
    if (_nome.text.trim().isEmpty || _email.text.trim().isEmpty) {
      _aviso('Informe seu nome e e-mail.');
      return;
    }
    if (!_aceitou) {
      _aviso('Você precisa aceitar os termos para continuar.');
      return;
    }
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signInWithOtp(
        email: _email.text.trim(),
        emailRedirectTo: Uri.base.origin,
        data: {
          'nome': _nome.text.trim(),
          'papel': _papel,
          'aceitou': 'true',
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pronto! Abra seu e-mail e toque no link para entrar.'),
            duration: Duration(seconds: 6),
          ),
        );
      }
    } on AuthException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('Não foi possível enviar o link. Tente de novo.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _mostrarTermos() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Termos de uso (v1)'),
        content: const SingleChildScrollView(
          child: Text(
            'Seus dados de perfil e anúncio ficam visíveis no Banco de Talentos '
            'apenas após aprovação da moderação. O contato é feito diretamente '
            'pelo WhatsApp. Você pode excluir sua conta e seus dados a qualquer '
            'momento na área "Meu espaço".',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.work_outline, size: 56, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Banco de Talentos',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Profissionais e oportunidades perto de você.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Entrar')),
                    ButtonSegment(value: true, label: Text('Criar conta')),
                  ],
                  selected: {_criarConta},
                  onSelectionChanged: (v) =>
                      setState(() => _criarConta = v.first),
                ),
                const SizedBox(height: 24),
                if (_criarConta) ...[
                  TextField(
                    controller: _nome,
                    decoration: const InputDecoration(
                      labelText: 'Seu nome',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                if (!_criarConta) ...[
                  TextField(
                    controller: _senha,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Senha',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    onSubmitted: (_) => _loading ? null : _entrar(),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _loading ? null : _entrar,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Entrar'),
                  ),
                ] else ...[
                  Text(
                    'Como você quer usar o app?',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'prestador',
                        label: Text('Prestador'),
                        icon: Icon(Icons.handyman_outlined),
                      ),
                      ButtonSegment(
                        value: 'contratante',
                        label: Text('Contratante'),
                        icon: Icon(Icons.work_outline),
                      ),
                    ],
                    selected: {_papel},
                    onSelectionChanged: (v) =>
                        setState(() => _papel = v.first),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Checkbox(
                        value: _aceitou,
                        onChanged: (v) =>
                            setState(() => _aceitou = v ?? false),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: _mostrarTermos,
                          child: Text(
                            'Li e aceito os termos de uso (v1)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _loading ? null : _criar,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Enviar link de acesso'),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'A versão $appVersion usa o mesmo banco do site.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
