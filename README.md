<p align="center"><img src="docs/banner.jpg" alt="VESTIGIA: un héroe con capa roja lleva una luz bajo la tormenta, entre los pies de un gigante de piedra" width="100%"></p>

# VESTIGIA

Demo de 64k para Linux x86-64. Un único ejecutable de menos de 65.536 bytes que
genera en tiempo real un mundo 3D y su banda sonora, sin ningún archivo externo.
Homenaje al silencio, la escala y la melancolía de los juegos de Fumito Ueda, con
personajes, criatura y música originales.

<p align="center"><a href="https://youtu.be/3Q_3KQSnDr0"><img src="docs/video.jpg" alt="Ver VESTIGIA en YouTube" width="720"></a></p>

<p align="center"><strong><a href="https://youtu.be/3Q_3KQSnDr0">▶ Ver el vídeo en YouTube</a></strong> (4:16, 60 fps)</p>

⚠️ Contiene relámpagos y fundidos a blanco.

## Ejecutar

```bash
git clone https://github.com/pfelipm/vestigia
cd vestigia
./vestigia
```

El ejecutable va incluido. Necesita [SDL3](https://www.libsdl.org/) y una gráfica
con OpenGL 4.3. Está probada en Manjaro con una Radeon RX 9060 XT.

| Argumento | Efecto |
|---|---|
| `w` | en ventana (por defecto, pantalla completa) |
| `h` / `l` | resolución interna alta (1920) / ligera (1120); por defecto, 1440 |
| un número | empezar en ese segundo, p. ej. `./vestigia w 194` |

Teclas: `Esc` o `Q` salir, `F` pantalla completa, `←` `→` saltar 10 s.

Al arrancar crece una línea de brasa unos segundos: se compilan los shaders y se
sintetiza toda la música.

## La historia (4 min 16 s, sin una palabra)

| Tiempo | Secuencia |
|---|---|
| 0:00 | **Mar de nubes.** Una ciudadela en ruinas al amanecer. |
| 0:28 | **El puente.** Alguien diminuto, con capa roja, lleva una brasa. |
| 0:58 | **La sala.** Un relieve: un gigante con un hueco donde debía haber luz. |
| 1:30 | **La llanura.** La brasa señala el camino. |
| 1:54 | **El despertar.** La colina se levanta. |
| 2:20 | **La tormenta.** Los pasos caen al compás de los tambores. |
| 2:40 | **La escalada.** |
| 3:02 | **La corona.** No hay espada: la brasa vuelve a su sitio. |
| 3:14 | **La luz.** Las grietas se sueldan en oro. |
| 3:42 | **Epílogo.** Un árbol en flor. |

## Qué hay dentro

- `src/main.s`: motor. Punto de entrada `_start` propio, sin libc; ventana y
  sonido con SDL3, OpenGL 4.3 cargado a mano, tres pases por fotograma.
- `src/synth.s`: sintetizador SSE2. Sierras polyBLEP, FM, ruido, tres filtros SVF
  por voz, cuerda pulsada Karplus-Strong, reverb FDN de 8 líneas y saturación.
- `src/score.s`: 23 instrumentos y la partitura, escritos con macros.
- `shaders/`: lo que ejecuta la GPU, en GLSL (OpenGL no admite ensamblador
  portable). `common` guion y cámaras, `scene` mundo por raymarching de campos de
  distancia, `taa` acumulación temporal, `post` bloom, rayos, enfoque y color.

## Compilar

Requiere binutils, python3 (solo para minificar los shaders) y SDL3.

```bash
make
```

El `Makefile` falla si el binario supera los 64 KB.

## Créditos

- **Idea y dirección:** Pablo Felip
- **Código, imagen y música:** Claude Opus 5.6, con Claude Code

Homenaje sin ánimo de lucro, sin relación con Fumito Ueda, genDESIGN ni Sony.
*Ico*, *Shadow of the Colossus* y *The Last Guardian* pertenecen a sus titulares.

## Licencia

[MIT](LICENSE)
