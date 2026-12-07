import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/i18n/strings.dart';

void main() {
  test('English keys translate to Spanish and unknown keys fall back', () {
    expect(tr('es', 'Speak'), 'Hablar');
    expect(tr('es', 'Settings'), 'Ajustes');
    expect(tr('en', 'Speak'), 'Speak');
    expect(tr('es', 'A key that does not exist'), 'A key that does not exist');
  });

  test('Portuguese has its own table and fallback', () {
    expect(tr('pt', 'Speak'), 'Falar');
    expect(tr('pt', 'Settings'), 'Configurações');
    expect(tr('pt', 'Boards'), 'Pranchas');
    expect(tr('pt', 'A key that does not exist'), 'A key that does not exist');
    expect(tr('fr', 'Speak'), 'Speak');
  });

  test('every word category is translated', () {
    expect(tr('es', 'pronoun'), 'pronombre');
    expect(tr('es', 'verb'), 'verbo');
    expect(tr('es', 'noun'), 'sustantivo');
    expect(tr('es', 'adjective'), 'adjetivo');
    expect(tr('es', 'social'), 'social');
    expect(tr('es', 'folder'), 'carpeta');
    expect(tr('es', 'question'), 'pregunta');
    expect(tr('es', 'littleWord'), 'palabra corta');
    expect(tr('pt', 'pronoun'), 'pronome');
    expect(tr('pt', 'folder'), 'pasta');
    expect(tr('pt', 'littleWord'), 'palavra curta');
  });

  test('the new board chrome strings are translated', () {
    expect(tr('es', 'Back'), 'Atrás');
    expect(tr('pt', 'Back'), 'Voltar');
    expect(tr('es', 'Editing'), 'Editando');
    expect(
      tr('es', 'Show labels under symbols'),
      'Mostrar etiquetas bajo los símbolos',
    );
    expect(
      tr('pt', 'Show labels under symbols'),
      'Mostrar nomes abaixo dos símbolos',
    );
  });

  test('placeholders are filled before the text is shown', () {
    expect(
      trArgs('es', 'Too many attempts. Try again in {n} seconds.', {'n': '5'}),
      'Demasiados intentos. Vuelve a intentarlo en 5 segundos.',
    );
    expect(
      trArgs('en', 'Backup export failed: {error}', {'error': 'disk full'}),
      'Backup export failed: disk full',
    );
  });
}
