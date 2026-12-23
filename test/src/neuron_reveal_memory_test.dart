import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:neuron_hud/neuron_hud.dart';

void main() {
  setUp(resetNeuronRegistry);

  Widget montar(Widget hijo) => MaterialApp(home: Scaffold(body: hijo));

  group('NeuronRevealMemory =>', () {
    testWidgets('pinta a su hijo tal cual', (tester) async {
      await tester.pumpWidget(
        montar(const NeuronRevealMemory(owner: '123', child: Text('hola'))),
      );

      expect(find.text('hola'), findsOneWidget);
    });

    testWidgets('al desmontarse olvida lo que su dueño había revelado', (
      tester,
    ) async {
      await tester.pumpWidget(
        montar(const NeuronRevealMemory(owner: '123', child: SizedBox())),
      );

      markNeuronRevealed(neuronRevealKey('123', 'cover'));

      // Es lo que hace que el scroll siga re-revelando: un `ListView.builder`
      // destruye lo que sale del viewport, y con la fila se va su memoria.
      await tester.pumpWidget(montar(const SizedBox()));

      expect(neuronAlreadyRevealed(neuronRevealKey('123', 'cover')), isFalse);
    });

    testWidgets('cambiar de dueño olvida al anterior y no al nuevo', (
      tester,
    ) async {
      await tester.pumpWidget(
        montar(const NeuronRevealMemory(owner: '123', child: SizedBox())),
      );

      markNeuronRevealed(neuronRevealKey('123', 'cover'));
      markNeuronRevealed(neuronRevealKey('456', 'cover'));

      // Un `ListView.builder` recicla el slot de una fila para otra: lo que
      // recordaba el `Element` ya no es de nadie.
      await tester.pumpWidget(
        montar(const NeuronRevealMemory(owner: '456', child: SizedBox())),
      );

      expect(neuronAlreadyRevealed(neuronRevealKey('123', 'cover')), isFalse);
      expect(neuronAlreadyRevealed(neuronRevealKey('456', 'cover')), isTrue);
    });

    testWidgets('reconstruir con el mismo dueño no olvida nada', (
      tester,
    ) async {
      await tester.pumpWidget(
        montar(const NeuronRevealMemory(owner: '123', child: SizedBox())),
      );

      markNeuronRevealed(neuronRevealKey('123', 'cover'));

      await tester.pumpWidget(
        montar(
          const NeuronRevealMemory(owner: '123', child: Text('otro hijo')),
        ),
      );

      expect(neuronAlreadyRevealed(neuronRevealKey('123', 'cover')), isTrue);
    });

    testWidgets('con otra copia del mismo dueño montada, desmontar una no '
        'olvida', (tester) async {
      await tester.pumpWidget(
        montar(
          const Column(
            children: [
              NeuronRevealMemory(owner: 'a', child: SizedBox()),
              NeuronRevealMemory(owner: 'a', child: SizedBox()),
            ],
          ),
        ),
      );

      markNeuronRevealed(neuronRevealKey('a', 'cover'));

      await tester.pumpWidget(
        montar(
          const Column(
            children: [NeuronRevealMemory(owner: 'a', child: SizedBox())],
          ),
        ),
      );

      expect(neuronAlreadyRevealed(neuronRevealKey('a', 'cover')), isTrue);

      await tester.pumpWidget(montar(const SizedBox()));

      expect(neuronAlreadyRevealed(neuronRevealKey('a', 'cover')), isFalse);
    });

    testWidgets('una copia nueva que se monta antes de que se desmonte la '
        'vieja conserva la memoria', (tester) async {
      // Es el remonte de una fila: la copia nueva se arma en el build y la
      // vieja recién se desmonta al final del frame.
      Widget fila(int generacion) => montar(
        KeyedSubtree(
          key: ValueKey(generacion),
          child: const NeuronRevealMemory(owner: 'a', child: SizedBox()),
        ),
      );

      await tester.pumpWidget(fila(0));
      markNeuronRevealed(neuronRevealKey('a', 'cover'));

      await tester.pumpWidget(fila(1));

      expect(neuronAlreadyRevealed(neuronRevealKey('a', 'cover')), isTrue);
    });

    testWidgets('dos filas sin key que intercambian dueños no olvidan a '
        'ninguno', (tester) async {
      Widget par(String primero, String segundo) => montar(
        Column(
          children: [
            NeuronRevealMemory(owner: primero, child: const SizedBox()),
            NeuronRevealMemory(owner: segundo, child: const SizedBox()),
          ],
        ),
      );

      await tester.pumpWidget(par('a', 'b'));
      markNeuronRevealed(neuronRevealKey('a', 'cover'));
      markNeuronRevealed(neuronRevealKey('b', 'cover'));

      // El primer slot suelta a `a` antes de que el segundo lo retome: los
      // dos siguen montados al terminar el frame.
      await tester.pumpWidget(par('b', 'a'));

      expect(neuronAlreadyRevealed(neuronRevealKey('a', 'cover')), isTrue);
      expect(neuronAlreadyRevealed(neuronRevealKey('b', 'cover')), isTrue);
    });

    testWidgets('cambiar de dueño con otra copia del viejo montada no olvida '
        'al viejo', (tester) async {
      Widget dos(String segundo) => montar(
        Column(
          children: [
            const NeuronRevealMemory(owner: 'a', child: SizedBox()),
            NeuronRevealMemory(owner: segundo, child: const SizedBox()),
          ],
        ),
      );

      await tester.pumpWidget(dos('a'));
      markNeuronRevealed(neuronRevealKey('a', 'cover'));

      await tester.pumpWidget(dos('b'));

      expect(neuronAlreadyRevealed(neuronRevealKey('a', 'cover')), isTrue);
    });
  });

  testWidgets('acepta un owner armado en runtime, sin const', (tester) async {
    // El caso real: el dueno de una fila sale de `neuronRowOwner`, que combina
    // la lista con la identidad del elemento. Los demas tests pasan un literal
    // y construyen con `const`, que se evalua en compilacion y deja el
    // constructor sin ejercitar.
    final owner = neuronRowOwner('busqueda', '123');

    await tester.pumpWidget(
      montar(NeuronRevealMemory(owner: owner, child: const SizedBox())),
    );

    markNeuronRevealed(neuronRevealKey(owner, 'cover'));

    expect(neuronAlreadyRevealed(neuronRevealKey(owner, 'cover')), isTrue);
  });

  testWidgets('reciclada para otro dueño, el hijo se revela de nuevo', (
    tester,
  ) async {
    // El `didUpdateWidget` limpia el registro del dueño viejo, pero el
    // `Element` del hijo es el mismo: un `NeuronReveal` que ya termino conserva
    // su estado y el item nuevo aparece resuelto sin revelarse.
    Widget conDueno(String owner) => montar(
      NeuronRevealMemory(
        owner: owner,
        child: const NeuronReveal(
          child: Text('portada', textDirection: TextDirection.ltr),
        ),
      ),
    );

    await tester.pumpWidget(conDueno('a'));
    await tester.pumpAndSettle();

    // Terminado: sin capas.
    expect(find.byType(GuideLines), findsNothing);

    await tester.pumpWidget(conDueno('b'));
    await tester.pump();

    // Otra fila: tiene que arrancar su propio revelado.
    expect(find.byType(GuideLines), findsOneWidget);

    await tester.pumpWidget(montar(const SizedBox()));
  });
}
