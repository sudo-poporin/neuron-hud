import 'package:flutter/widgets.dart';
import 'package:neuron_hud/src/neuron_registry.dart';

/// Le da a una fila la memoria de lo que ya revelo, mientras la fila viva.
///
/// Envuelve al item de una lista y se lleva sus claves del registro cuando el
/// item se destruye. Es la mitad que convierte un registro global en uno con
/// alcance de fila, y con eso separa los dos casos que remontan un revelado:
///
/// - **El vuelo de un `Hero` no destruye la fila.** Cambia lo que cuelga del
///   `Hero` —dos veces por vuelo, una al empezar y otra al terminar— y arma una
///   copia mas en el overlay. La fila sigue montada, asi que la memoria sigue
///   ahi y ninguna de esas copias vuelve a revelar.
/// - **El scroll si la destruye.** Un `ListView.builder` tira lo que sale del
///   viewport; cuando vuelve, este `State` es otro, el registro ya no tiene sus
///   claves y el elemento se revela de nuevo. Que es lo que se decidio que
///   tiene que pasar.
/// - **Un remonte no la destruye del todo.** Cuando una lista reubica una fila
///   bajo otra key, la copia nueva se monta en el build y la vieja recien se
///   desmonta al final del frame. Por eso se olvida al desmontarse la **ultima**
///   copia viva de un dueno, y no cualquiera: si no, el `dispose` de la vieja
///   borraria las claves que la nueva acaba de usar.
class NeuronRevealMemory extends StatefulWidget {
  /// Le da a una fila la memoria de lo que ya revelo.
  const new({required this.owner, required this.child, super.key});

  /// Identidad de la fila: la misma que arma las claves de sus partes.
  final String owner;

  /// La fila.
  final Widget child;

  @override
  State<NeuronRevealMemory> createState() => _NeuronRevealMemoryState();
}

/// Cuantas copias de [NeuronRevealMemory] hay montadas por dueno.
final _liveOwners = <String, int>{};

void _retain(String owner) =>
    _liveOwners[owner] = (_liveOwners[owner] ?? 0) + 1;

/// Suelta una copia de [owner], y olvida sus claves si al final del frame no
/// queda ninguna.
///
/// Al final del frame y no en el acto: dos filas sin key que intercambian
/// duenos sueltan uno antes de que el otro slot lo retome, y olvidar ahi se
/// llevaria la memoria de un dueno que sigue montado.
void _release(String owner) {
  final remaining = (_liveOwners[owner] ?? 1) - 1;
  if (remaining > 0) {
    _liveOwners[owner] = remaining;
    return;
  }
  _liveOwners.remove(owner);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_liveOwners.containsKey(owner)) forgetNeuronRevealed(owner);
  });
}

class _NeuronRevealMemoryState extends State<NeuronRevealMemory> {
  @override
  void initState() {
    super.initState();
    _retain(widget.owner);
  }

  @override
  void didUpdateWidget(NeuronRevealMemory oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.owner == widget.owner) return;

    // El `Element` se reuso para otra fila: pasa cuando una lista no keyea sus
    // filas por identidad y reubica una en el slot de otra. Lo que recordaba ya
    // no es de esta fila, y sin soltarlo el elemento nuevo heredaria la memoria
    // del anterior. Si otra copia del dueno viejo sigue montada, su memoria
    // sigue siendo de alguien: se suelta una copia y no se olvida a ciegas.
    _release(oldWidget.owner);
    _retain(widget.owner);
  }

  @override
  void dispose() {
    _release(widget.owner);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      // **La `key` es lo que hace que un dueño nuevo remonte al hijo.** Limpiar
      // el registro no alcanza: el `Element` del hijo es el mismo, y un
      // `NeuronReveal` que ya terminó conserva su estado, así que la fila nueva
      // aparecería resuelta sin revelarse.
      KeyedSubtree(key: ValueKey(widget.owner), child: widget.child);
}
