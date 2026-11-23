import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/listing.dart';

class ListingCard extends StatelessWidget {
  final Listing item;
  final ListingType tipo;

  const ListingCard({super.key, required this.item, required this.tipo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mensagem = tipo == ListingType.vagas
        ? 'Olá! Vi a vaga "${item.titulo}" no Banco de Talentos.'
        : 'Olá! Vi seu perfil no Banco de Talentos.';

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (item.fotoUrl != null && item.fotoUrl!.isNotEmpty)
            SizedBox(
              height: 150,
              child: Image.network(
                item.fotoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Icon(
                    Icons.person_outline,
                    size: 48,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.titulo,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${item.categoriaNome ?? '—'} · ${item.bairro}, ${item.cidade}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.descricao.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(item.descricao, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () => _abrirWhatsApp(mensagem, context),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Chamar no WhatsApp'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirWhatsApp(String mensagem, BuildContext context) async {
    final digits = item.whatsapp.replaceAll(RegExp(r'\D'), '');
    final numero = digits.length <= 11 ? '55$digits' : digits;
    final uri = Uri.parse(
      'https://wa.me/$numero?text=${Uri.encodeComponent(mensagem)}',
    );
    final aberto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aberto && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }
}
