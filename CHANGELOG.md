# Changelog

Todos los cambios notables de este proyecto se documentan en este archivo.

El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y
el versionado sigue [Semantic Versioning](https://semver.org/lang/es/).

## [2.0.1] - 2026-12-23

### Corregido

- Una fila que se vuelve a montar —una lista que la reubica bajo otra key, la
  copia que flota durante un arrastre— ya no repite su revelado.
  `NeuronRevealMemory` cuenta sus copias montadas por dueño y sólo olvida las
  claves al desmontarse la última: antes, el desmontaje de la copia vieja, que
  llega al final del frame, borraba lo que la nueva acababa de usar.

  **Alcance:** cualquier pantalla en la que una fila con memoria se remonta
  mientras otra copia de su mismo dueño sigue viva deja de re-revelar. La API
  pública no cambia.

## [2.0.0] - 2026-11-15

### Modificado

- **Cambio que rompe:** el SDK mínimo sube de Dart 3.13 a Dart 3.14
  (`environment: sdk: ^3.14.0`, Flutter 3.50). Un proyecto en Dart 3.13 ya no
  resuelve esta versión. La API pública no cambia.

  **Migración:** subir el proyecto a Flutter 3.50 o posterior (Dart 3.14) y
  apuntar el `ref:` a `v2.0.0`. No hace falta tocar código.

### Interno

- Los tests y la app de ejemplo dejan `package:flutter/material.dart`, deprecado
  desde Flutter 3.47: los tests que no usan Material importan
  `package:flutter/widgets.dart`, y los que montan un `MaterialApp`, igual que el
  ejemplo, pasan a `package:material_ui`. `material_ui` entra como dependencia
  de desarrollo: quien consume el package no la recibe, y `dependencies:` sigue
  teniendo solo `flutter`.
- El lockfile del ejemplo, refrescado con `flutter pub upgrade`.

## [1.0.0] - 2026-09-19

Primera versión publicable. `lib/neuron_hud.dart` es el único punto de entrada y
lo que exporta es, desde acá, superficie pública sujeta a semver.

### Agregado

- **Capas**, `CustomPainter` sin reloj propio, con `progress` externo opcional:
  `BlockNoise`, `DotMatrix`, `TechFrame` y `GuideLines`. En `progress` 0 la capa
  se pinta completa y en 1 no se pinta nada, que es la inversa de lo que hace
  casi cualquier painter de progreso.
- **Ritmo**, con reloj propio y útiles sueltas en bucle: `ChromaticBurst`,
  `SlicedBox`, `NoiseSweep` y `TerminalCursor`.
- **Entrada**: `ExpandLine` para la apertura desde una línea y `Stagger` para el
  escalonado entre hermanos.
- **Modificador**: `Perspective`, que desfasa las partes de su hijo con sombra y
  no es un `Matrix4` sobre el hijo entero.
- **Orquestador**: `NeuronReveal`, que corre las siete fases de `NeuronPhase` en
  orden sobre su hijo y les mueve el `progress` a las capas. `ready` detiene el
  revelado entre la formación y la resolución; `phases` elige cuáles corren;
  `durations` sobreescribe las que haga falta; `fastPathAfter` lo saltea entero
  cuando el contenido llegó al instante.
- **Registro de revelados**: `neuronRevealKey`, `neuronRowOwner`,
  `neuronAlreadyRevealed`, `markNeuronRevealed`, `forgetNeuronRevealed` y el
  widget `NeuronRevealMemory`. Evita que un `Hero` en vuelo o un
  `ListView.builder` reciclando filas re-disparen un revelado que ya corrió.
  `resetNeuronRegistry` se exporta —a pesar de llevar `@visibleForTesting`— para
  que quien monte estos widgets en sus tests pueda vaciarlo entre uno y otro.
- **Línea de tiempo**: `NeuronTimeline`, `NeuronPhase`, `neuronPhaseDurations`,
  `NeuronPhaseWindow` y `NeuronFrame`.
- **Relojes del esqueleto**: `NeuronGuideDrift`, `NeuronCornerDrift`,
  `NeuronCornerDriftMode` y las constantes y períodos que los alimentan
  —`neuronGuideDriftAmplitude`, `neuronGuideDriftPeriod`,
  `neuronCornerDriftAmplitude`, `neuronCornerDriftPeriod`,
  `neuronSweepPeriod`—.
- **Colores por defecto**: `astralInk`, `astralInkDim`, `astralInkFaint`,
  `astralChromaticA` y `astralChromaticB`. Entran por parámetro en todas las
  piezas: un package no puede leer el tema de su consumidor.
- **Fallback de reducir movimiento** en todos los efectos. Con
  `MediaQuery.disableAnimations` quedan estáticos, sin controller y sin timers.

### Corregido

- El período de la deriva de las guías pasa de un piso de 3200 ms a uno de
  3440 ms. Con el anterior su rango se solapaba con el del barrido y el
  invariante del sistema —las guías más lentas que el barrido, el barrido más
  lento que el ruido— se daba vuelta en una de cada veinticuatro semillas. El
  desfase por semilla de los dos queda igual.
- Tres de los enlaces a las notas del blog de PlatinumGames que documentan cada
  pieza apuntaban a la nota equivocada: `hud_inanimation.mp4` está en la segunda
  y no en la primera, y `menu_open.mp4` y los dos videos del estudio de ángulo
  están en la primera y no en la segunda. Se verificó contra el embebido de cada
  artículo.

### Interno

- Los render objects `RenderChromaticBurst`, `RenderContentOpacity`,
  `RenderShadowedPart` y `RenderSlicedBox` **no** se exportan: son el cómo y no
  el qué, y sacarlos más adelante sería un cambio mayor de versión.
- App de ejemplo en `example/`: cinco tabs que cubren las cinco familias —los
  tres roles, el escalonado y el modificador—, cada efecto aislado y en bucle.
- Los cuatro archivos de código que pasaban las 200 líneas quedaron debajo, con
  el corte hecho en `part`s. No cambia el comportamiento de ninguna pieza.
- El README muestra los tres roles y el escalonado en movimiento, con cinco GIFs
  sacados del ejemplo. Las capturas viven en `assets/` y no se declaran como
  assets de Flutter: viajan en el repositorio, no en la aplicación de quien
  consume el package.
- El README lleva título con insignias de estado, lista de características, y
  una sección de referencias que enlaza las dos notas del blog de PlatinumGames
  de las que sale el lenguaje visual, con qué pieza salió de qué video.
