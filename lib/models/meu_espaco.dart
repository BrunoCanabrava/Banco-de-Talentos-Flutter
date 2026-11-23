import 'listing.dart';

/// Perfil autenticado, usado para decidir qual formulário mostrar.
class MeuPerfil {
  final String papel;
  final String nome;

  const MeuPerfil({required this.papel, required this.nome});

  factory MeuPerfil.fromJson(Map<String, dynamic> json) {
    return MeuPerfil(
      papel: json['papel'] as String? ?? '',
      nome: json['nome'] as String? ?? '',
    );
  }
}

/// Registro do próprio usuário em "Meu espaço".
///
/// Usa o mesmo modelo para perfil de prestador e para vagas: os campos para
/// edição são praticamente os mesmos, mas o título vem de `nome` ou `titulo`.
class MeuRegistro {
  final ListingType tipo;
  final String id;
  final String titulo;
  final int? categoriaId;
  final String? categoriaNome;
  final String descricao;
  final String bairro;
  final String cidade;
  final String whatsapp;
  final String? fotoUrl;
  final String status;
  final String? motivoReprovacao;

  const MeuRegistro({
    required this.tipo,
    required this.id,
    required this.titulo,
    this.categoriaId,
    this.categoriaNome,
    this.descricao = '',
    required this.bairro,
    required this.cidade,
    required this.whatsapp,
    this.fotoUrl,
    this.status = 'pendente',
    this.motivoReprovacao,
  });

  factory MeuRegistro.fromJson(
    Map<String, dynamic> json, {
    required ListingType tipo,
  }) {
    final categoria = json['categorias'];
    return MeuRegistro(
      tipo: tipo,
      id: json['id'] as String,
      titulo: switch (tipo) {
        ListingType.prestadores => json['nome'] as String? ?? '',
        ListingType.vagas => json['titulo'] as String? ?? '',
      },
      categoriaId: (json['categoria_id'] as num?)?.toInt(),
      categoriaNome: categoria is Map ? categoria['nome'] as String? : null,
      descricao: json['descricao'] as String? ?? '',
      bairro: json['bairro'] as String? ?? '',
      cidade: json['cidade'] as String? ?? '',
      whatsapp: json['whatsapp'] as String? ?? '',
      fotoUrl: json['foto_url'] as String?,
      status: json['status'] as String? ?? 'pendente',
      motivoReprovacao: json['motivo_reprovacao'] as String?,
    );
  }
}
