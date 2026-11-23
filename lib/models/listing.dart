enum ListingType { prestadores, vagas }

extension ListingTypeX on ListingType {
  String get table => switch (this) {
        ListingType.prestadores => 'prestadores',
        ListingType.vagas => 'vagas',
      };

  String get label => switch (this) {
        ListingType.prestadores => 'Profissionais',
        ListingType.vagas => 'Vagas',
      };
}

class Categoria {
  final int id;
  final String nome;

  const Categoria({required this.id, required this.nome});

  factory Categoria.fromJson(Map<String, dynamic> json) {
    return Categoria(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String? ?? '',
    );
  }
}

class Listing {
  final String id;
  final String titulo;
  final String descricao;
  final String bairro;
  final String cidade;
  final String whatsapp;
  final String? fotoUrl;
  final String? categoriaNome;

  const Listing({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.bairro,
    required this.cidade,
    required this.whatsapp,
    this.fotoUrl,
    this.categoriaNome,
  });

  factory Listing.fromJson(
    Map<String, dynamic> json, {
    required ListingType tipo,
  }) {
    final categoria = json['categorias'];
    return Listing(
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
      categoriaNome: categoria is Map
          ? categoria['nome'] as String?
          : null,
    );
  }
}
