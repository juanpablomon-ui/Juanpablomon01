# Notas Adhesivas para Mac

App nativa para pegar notas tipo post-it en el escritorio del Mac. Vive en la barra de menús (sin ícono en el Dock).

## Qué hace

- Notas flotantes de 5 colores (amarillo, rosa, verde, azul, naranja).
- Barra superior que aparece al pasar el cursor: eliminar · color · fijar encima · nueva nota.
- Arrastrar la barra para mover; doble clic en la barra para contraer o desplegar.
- Esquina inferior derecha para cambiar el tamaño.
- Negrita, cursiva, tachado, listas con viñetas y listas con casillas (un clic en ☐ la marca y tacha la línea).
- Al pulsar Intro en una lista, la siguiente línea continúa la lista; Intro en una línea vacía la termina.
- Todo se guarda solo, incluida la posición y el tamaño de cada nota.
- Menú en la barra de menús: nueva nota, nueva nota desde el portapapeles, lista de notas, mostrar u ocultar todas, preferencias.
- Atajos globales (funcionan desde cualquier app):
  - ⌃⌥N nueva nota
  - ⌃⌥V nueva nota con lo copiado
  - ⌃⌥A mostrar todas
  - ⌃⌥H ocultar todas
- Atajos dentro de una nota: ⌘B, ⌘I, ⇧⌘X (tachado), ⇧⌘L (viñetas), ⇧⌘K (casillas), ⌘W (ocultar nota), ⌘Z (deshacer).
- Preferencias:
  - color por defecto
  - letra (sistema, manuscrita o monoespaciada) y su tamaño
  - opacidad de las notas sin foco
  - notas siempre encima
  - mostrar en todos los escritorios
  - abrir al iniciar sesión

## Requisitos

- macOS 13 Ventura o posterior.
- Herramientas de línea de comandos de Xcode (o Xcode completo). Si no las tiene:

```bash
xcode-select --install
```

## Compilar e instalar

Desde Terminal, dentro de esta carpeta:

```bash
./build-app.sh
```

```bash
cp -R "build/Notas Adhesivas.app" /Applications/
```

```bash
open "/Applications/Notas Adhesivas.app"
```

Aparecerá un ícono de nota en la barra de menús y una nota de bienvenida.

## Dónde se guardan las notas

`~/Library/Application Support/NotasAdhesivas/notas.json`

## Pendiente para una versión posterior

- Sincronización con iCloud entre Mac, iPad y iPhone (requiere cuenta de desarrollador de Apple y una app para iOS).
- Búsqueda dentro de las notas.
- Cambiar los atajos globales desde Preferencias.
