import 'dart:typed_data';

import 'package:image/image.dart' as imagem;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/listing.dart';
import '../models/meu_espaco.dart';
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

  String _exigirUid() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sessão expirada. Entre novamente.');
    return uid;
  }

  /// Dados do próprio usuário em `profiles`, usados para escolher a área.
  Future<MeuPerfil?> meuPerfil() async {
    final uid = _exigirUid();
    final row = await _client
        .from('profiles')
        .select('papel, nome')
        .eq('id', uid)
        .maybeSingle();
    return row == null ? null : MeuPerfil.fromJson(row);
  }

  Future<MeuRegistro?> meuPrestador() async {
    final uid = _exigirUid();
    final row = await _client
        .from('prestadores')
        .select('*, categorias(nome)')
        .eq('user_id', uid)
        .maybeSingle();
    return row == null
        ? null
        : MeuRegistro.fromJson(row, tipo: ListingType.prestadores);
  }

  Future<List<MeuRegistro>> minhasVagas() async {
    final uid = _exigirUid();
    final rows = await _client
        .from('vagas')
        .select('*, categorias(nome)')
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return rows
        .map((r) => MeuRegistro.fromJson(r, tipo: ListingType.vagas))
        .toList();
  }

  /// O trigger `guard()` do banco força o status de volta para 'pendente'
  /// quando um perfil aprovado é editado por um usuário comum.
  Future<void> salvarPrestador({
    String? id,
    required String nome,
    required int categoriaId,
    required String descricao,
    required String bairro,
    required String cidade,
    required String whatsapp,
    String? fotoUrl,
  }) async {
    final linha = <String, dynamic>{
      'nome': nome.trim(),
      'categoria_id': categoriaId,
      'descricao': descricao.trim(),
      'bairro': bairro.trim(),
      'cidade': cidade.trim(),
      'whatsapp': whatsapp.trim(),
      'foto_url': fotoUrl,
    };
    if (id == null) {
      await _client.from('prestadores').insert({
        'user_id': _exigirUid(),
        ...linha,
      });
    } else {
      await _client.from('prestadores').update(linha).eq('id', id);
    }
  }

  Future<void> salvarVaga({
    required String titulo,
    required int categoriaId,
    required String descricao,
    required String bairro,
    required String cidade,
    required String whatsapp,
  }) async {
    await _client.from('vagas').insert({
      'user_id': _exigirUid(),
      'titulo': titulo.trim(),
      'categoria_id': categoriaId,
      'descricao': descricao.trim(),
      'bairro': bairro.trim(),
      'cidade': cidade.trim(),
      'whatsapp': whatsapp.trim(),
    });
  }

  Future<void> alterarStatusPrestador({
    required String id,
    required String status,
  }) async {
    await _client.from('prestadores').update({'status': status}).eq('id', id);
  }

  Future<void> alterarStatusVaga({
    required String id,
    required String status,
  }) async {
    await _client.from('vagas').update({'status': status}).eq('id', id);
  }

  Future<void> excluirVaga(String id) async {
    await _client.from('vagas').delete().eq('id', id);
  }

  /// Exclui usuário, perfil e conteúdo em cascata, como no site original.
  Future<void> excluirConta() async {
    await _client.rpc('excluir_minha_conta');
  }

  /// Foto reduzida a no máximo 600 px e salva como JPEG no bucket público.
  Future<String> enviarFoto(Uint8List bytes) async {
    final uid = _exigirUid();
    final processada = _comprimirFoto(bytes);
    final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.jpg';
    await _client.storage.from('fotos').uploadBinary(
          path,
          processada,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return _client.storage.from('fotos').getPublicUrl(path);
  }

  Uint8List _comprimirFoto(Uint8List bytes) {
    final original = imagem.decodeImage(bytes);
    if (original == null) return bytes;
    final reduzida = original.width > 600
        ? imagem.copyResize(original, width: 600)
        : original;
    return imagem.JpegEncoder(quality: 70).encode(reduzida);
  }
}
