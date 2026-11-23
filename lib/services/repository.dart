import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/listing.dart';
import '../models/moderation.dart';

/// Camada de acesso aos dados. As regras de visibilidade ficam no RLS do
/// Supabase: este app só lê registros com status 'aprovado'.
class Repository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Categoria>> categorias() async {
    final rows = await _client
        .from('categorias')
        .select()
        .order('nome', ascending: true);
    return rows.map((r) => Categoria.fromJson(r)).toList();
  }

  Future<List<Listing>> listar({
    required ListingType tipo,
    required int pagina,
    int? categoriaId,
    String bairro = '',
  }) async {
    var query = _client
        .from(tipo.table)
        .select('*, categorias(nome)')
        .eq('status', 'aprovado');

    if (categoriaId != null) {
      query = query.eq('categoria_id', categoriaId);
    }
    if (bairro.trim().isNotEmpty) {
      query = query.ilike('bairro', '%${bairro.trim()}%');
    }

    final inicio = pagina * pageSize;
    final rows = await query
        .order('created_at', ascending: false)
        .range(inicio, inicio + pageSize - 1);

    return rows.map((r) => Listing.fromJson(r, tipo: tipo)).toList();
  }

  /// O papel fica em `profiles`; o RLS permite que o usuário leia o próprio
  /// perfil, então esta checagem funciona com a chave publishable.
  Future<bool> ehAdmin() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return false;
    try {
      final perfil = await _client
          .from('profiles')
          .select('papel')
          .eq('id', uid)
          .maybeSingle();
      return perfil?['papel'] == 'admin';
    } catch (_) {
      return false;
    }
  }

  /// Fila de moderação: pendentes de prestadores e vagas, nessa ordem,
  /// exatamente como no site original (sem paginação e sem ordenação).
  Future<List<ModerationItem>> pendentes() async {
    final prestadores = await _client
        .from('prestadores')
        .select('*, categorias(nome)')
        .eq('status', 'pendente');
    final vagas = await _client
        .from('vagas')
        .select('*, categorias(nome)')
        .eq('status', 'pendente');

    return [
      ...prestadores.map(
        (r) => ModerationItem.fromJson(r, tipo: ListingType.prestadores),
      ),
      ...vagas.map(
        (r) => ModerationItem.fromJson(r, tipo: ListingType.vagas),
      ),
    ];
  }

  /// O trigger `guard()` do banco libera a mudança de status para admins e
  /// limpa `motivo_reprovacao` quando uma aprovação é enviada.
  Future<void> moderar({
    required ListingType tipo,
    required String id,
    required String status,
    String? motivo,
  }) async {
    await _client.from(tipo.table).update({
      'status': status,
      'motivo_reprovacao': motivo,
    }).eq('id', id);
  }
}
