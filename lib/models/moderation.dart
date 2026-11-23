import 'listing.dart';

/// Um registro na fila de moderação. Usa as mesmas tabelas da busca, mas
/// inclui o status e o motivo de reprovação, que só o admin precisa ver.
class ModerationItem {
  final ListingType tipo;
  final String id;
  final String titulo;
  final String descricao;
  final String bairro;
  final String cidade;
  final String whatsapp;
  final String? fotoUrl;
  final String? categoriaNome;
  final String status;
  final String? motivoReprovacao;

  const ModerationItem({
    required this.tipo,
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.bairro,
    required this.cidade,
    required this.whatsapp,
    this.fotoUrl,
    this.categoriaNome,
    this.status = 'pendente',
    this.motivoReprovacao,
  });

  factory ModerationItem.fromJson(
    Map<String, dynamic> json, {
    required ListingType tipo,
  }) {
    final categoria = json['categorias'];
    return ModerationItem(
      tipo: tipo,
      id: json['id'] as String,
      titulo: switch (tipo) {
        ListingType.prestadores => json['nome'] as String? ?? '',
        ListingType.vagas => json['titulo'] as String? ?? '',
      },
      descricao: json['descricao'] as String? ?? '',
      bairro: json['bairro'] as String? ?? '',
      cidade: json['cidade'] as String? ?? '',
      whatsapp: json['whatsapp'] as String? ?? '',
      fotoUrl: json['foto_url'] as String?,
      categoriaNome: categoria is Map ? categoria['nome'] as String? : null,
      status: json['status'] as String? ?? 'pendente',
      motivoReprovacao: json['motivo_reprovacao'] as String?,
    );
  }

  String get tipoLabel => switch (tipo) {
        ListingType.prestadores => 'Prestador',
        ListingType.vagas => 'Vaga',
      };
}
