import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/listing.dart';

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
}
