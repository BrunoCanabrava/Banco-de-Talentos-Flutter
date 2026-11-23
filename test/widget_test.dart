import 'package:flutter_test/flutter_test.dart';

import 'package:banco_de_talentos/models/listing.dart';

void main() {
  test('converte os dados do Supabase para o modelo de listagem', () {
    final json = {
      'id': 'abc',
      'nome': 'Maria da Silva',
      'descricao': 'Diarista',
      'bairro': 'Centro',
      'cidade': 'Belo Horizonte',
      'whatsapp': '31999999999',
      'categorias': {'nome': 'Diarista'},
    };

    final item = Listing.fromJson(json, tipo: ListingType.prestadores);

    expect(item.titulo, 'Maria da Silva');
    expect(item.categoriaNome, 'Diarista');
    expect(item.bairro, 'Centro');
  });
}
