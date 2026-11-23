import 'package:flutter_test/flutter_test.dart';

import 'package:banco_de_talentos/models/listing.dart';
import 'package:banco_de_talentos/models/moderation.dart';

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

  test('converte vagas pendentes para a fila de moderação', () {
    final json = {
      'id': 'vaga-1',
      'titulo': 'Diarista 2x por semana',
      'descricao': 'Limpeza semanal',
      'bairro': 'Centro',
      'cidade': 'Sete Lagoas',
      'whatsapp': '31988888888',
      'status': 'pendente',
      'categorias': {'nome': 'Diarista'},
    };

    final item = ModerationItem.fromJson(json, tipo: ListingType.vagas);

    expect(item.titulo, 'Diarista 2x por semana');
    expect(item.tipoLabel, 'Vaga');
    expect(item.status, 'pendente');
    expect(item.categoriaNome, 'Diarista');
  });
}
