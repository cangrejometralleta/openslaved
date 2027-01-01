# Slave of Disco — Diseño Técnico e Ingeniería de Sistemas

Documento de arquitectura e ingeniería que registra el diseño gráfico, matemático, acústico y operativo implementado tras la migración del club a **Godot 4.8 WebGL 2 (`gl_compatibility`)**. Complementa las reglas de juego de [game-design.md](game-design.md), la dirección artística de [visual-design.md](visual-design.md) y la topología sonora base de [audio-design.md](audio-design.md).

---

## 1. Propósito y Contexto

La transición desde el prototipo original en Three.js (`legacy/index.html`, `src/engine.js`) hacia **Godot 4.8 Web (`gl_compatibility`)** introdujo personajes *low-poly* facetados, sombreado plano risográfico de 4 tintas y un post-procesador a pantalla completa (`strobe_pass.gdshader`). Durante esa migración quedaron pendientes o desalineados varios subsistemas críticos de retroalimentación visual, sonora y de flujo de desarrollo.

Esta iteración resuelve cinco frentes de ingeniería acoplados:

1. **Recuperación de los dos sistemas de corazones rítmicos:**
   - El **corazón reactivo del jugador en el HUD** (`godot/core/heartbeat_state.gd`, `godot/scenes/hud_heart.gd`), que marca la ventana de acierto de `±0.15 s`, el pulso del beat y el crecimiento por combo (`x1` → `x4`).
   - El **pool espacial de corazones flotantes 3D** (`godot/core/dance_hearts.gd`, `godot/scenes/club_interactions.gd`), emitidos al bailar en proximidad (`GUEST_INTERACT_REACH = 2.0 m`) junto a cualquiera de los bailarines de la pista.
2. **Corazones como poliedros sólidos blanco-gris sin contornos (`HeartMesh`):** construcción de una malla cerrada *watertight* de **60 caras triangulares** (ecuador de 10 vértices, faldón biselado de 18 facetas y cúpula cristalina de 12 facetas por hemisferio) iluminada únicamente por sombreado plano continuo por normal de cara en una rampa acromática blanco-gris (`#333845` → `#8f99ab` → `#e6ebf5` → `#ffffff`), proyectada en 3D real en `HudHeart` y protegida del tinte estroboscópico en 3D mediante `screen_mask.gdshader` (`blend_mul`).
3. **Arquitectura unificada del HUD:** consolidación de las pastillas nativas de Godot (`ClubHud`) y la barra HTML de Web Audio (`shell.html`, `tab-audio.js`, `audio-bridge.js`) bajo un único sistema espacial `Palette.CLUB_BLACK` al `82%`, eliminando indicadores redundantes y estilos heredados.
4. **Síntesis de melodía *lead* distorsionada a partir de análisis espectral (`0:15`–`1:02`):** reemplazo del antiguo *pluck* metálico por una topología de doble sierra sostenida, doble etapa *fuzz* asimétrica `4x` centrada en cero, formantes vocales medidos (`1180 Hz` / `2150 Hz`) y mutación melódica intermitente (`mutateLeadPhrase`).
5. **Iteración rápida en Debug sin comprometer la seguridad en Release:** enrutamiento transparente de binarios `--export-debug` desde `dist/debug/` en `scripts/dev-server.cjs` para omitir la pantalla de entrada en local (`OS.is_debug_build()`), preservando intacto el build `--export-release` de la raíz para garantizar la advertencia de epilepsia fotosensible en producción.

```mermaid
flowchart LR
    subgraph WebShell["Browser Shell (shell.html + JS)"]
        AUDIO["src/audio.js (135 BPM Acid + Fuzz Lead)"]
        TAB["src/tab-audio.js (Tab Audio/Video + 2s Sync)"]
        MIC["godot/web/mic-audio.js + beat-listener.js"]
        BRIDGE["godot/web/audio-bridge.js (openSlavedBridge)"]
        AUDIO --> BRIDGE
        TAB --> BRIDGE
        MIC --> BRIDGE
    end

    subgraph GodotEngine["Godot 4.8 WebGL 2 (gl_compatibility)"]
        PROV["AudioProvider (JavaScriptBridge)"]
        CLUB["ClubMain (club.gd)"]
        HB["HeartbeatState + HudHeart (2D CanvasLayer)"]
        DH["DanceHearts + ClubInteractions (3D Pool)"]
        PASS["strobe_pass.gdshader (Risograph Post-Process)"]
        PROV --> CLUB
        CLUB --> HB
        CLUB --> DH
        DH --> PASS
    end

    BRIDGE <-->|"readFrame / setDynamics / setHudVisible"| PROV
```

---

## 2. Geometría y Sombreado de los Corazones: Poliedro Sólido Blanco-Gris (`HeartMesh`)

### 2.1. Contraste acromático y volumen facetado puro (estilo *Fighting Polygon* N64)

Los indicadores previos —tanto los corazones neón/ECG heredados de CSS como las variantes huecas de contorno negro— sufrían dos problemas frente a la escena 3D: el brillo neón chocaba con la serigrafía plana de `dancer_poster.gdshader`, mientras que un trazo negro hueco se perdía contra el techo y los muros oscuros `Palette.CLUB_BLACK` (`#120722`). Por otro lado, cuantizar una malla en solo 3 escalones *toon* fusionaba triángulos vecinos bajo un mismo color plano, haciendo que el objeto pareciera una pegatina 2D.

La solución adopta la estética de **poliedro sólido mineral/metálico blanco-gris sin bordes ni líneas dibujadas** (inspirada en los modelos facetados de primera generación 3D como el *Fighting Polygon Team*):

- **Cero contornos (*outlines*) y cero líneas internas:** cada arista del poliedro se define exclusivamente por el salto natural de luminancia entre las normales planas de dos triángulos contiguos.
- **Contraste universal:** al ser un objeto sólido acromático (desde gris pizarra profundo `#333845` en los biseles inferiores hasta blanco especular puro `#ffffff` en las facetas superiores), recorta con nitidez tanto contra el techo negro `#120722` como frente a los bailarines y pisos neón saturados.

### 2.2. Topología cerrada de 60 facetas (`godot/scenes/heart_mesh.gd`)

`HeartMesh.build_polyhedron_faces()` construye un volumen grueso (`Z ∈ [-0.39, +0.39]`) y 100% cerrado (*Euler-manifold*), compuesto por `30` triángulos frontales y `30` posteriores espejados:

| Anillo / Capa 3D | Vértices y Coordenadas (`Z`) | Función Volumétrica |
| --- | --- | --- |
| **Ecuador (`EQUATOR`)** | `10` vértices en `z = 0.0` (punta inferior `(0, -0.58)`, mejillas `(±0.56, 0.10)`, cimas `(±0.20, 0.52)`, hendidura `(0, 0.30)`) | Define la silueta angular exterior del corazón. |
| **Faldón biselado (`BEVEL_FRONT` / espejo)** | `8` vértices retraídos en `z = ±0.20..±0.24` (`18` triángulos por lado conectando ecuador y bisel) | Aporta grosor lateral pronunciado para que los bordes giren hacia sombra oscura sin necesitar *outline*. |
| **Cúpula cristalina (`APEX_*` / espejo)** | `3` ápices por cara en `z = ±0.37..±0.39` (`APEX_CENTER`, `APEX_RIGHT`, `APEX_LEFT`; `12` triángulos por lado) | Forma planos frontales amplios con orientaciones distintas que capturan luz clave, relleno lateral y brillo especular. |
| **Esquirlas (`make_octahedron_shard`)** | Octaedros cerrados de `8` caras triangulares (`r = 0.085 m` en 3D; proyección de `4` caras en 2D) | Acompañan los corazones de baile en 3D y estallan radialmente al acertar el beat en el HUD. |

### 2.3. Iluminación plana continua en reposo y destello risográfico al acertar el beat (`hud_heart.gd` + `dance_heart.gdshader`)

Tanto el shader espacial 3D (`dance_heart.gdshader`, usando `normalize(cross(dFdx(VERTEX), dFdy(VERTEX)))` en espacio de vista) como el proyector 3D-a-2D del HUD (`HeartMesh.shade_facet()` en `hud_heart.gd`, con rotación 3D suave, perspectiva `CAMERA_DIST = 2.8`, *backface culling* real y ordenamiento *painter* en `Z`) evalúan en reposo exactamente el mismo rig direccional de tres luces:

- **Luz clave superior-izquierda (`KEY_DIR = (-0.46, 0.62, 0.63)`):** aporta el gradiente principal entre facetas (`0.66 * key`).
- **Luz de contra lateral derecha (`SIDE_DIR = (0.76, -0.18, 0.62)`):** separa entre sí los biseles del flanco en sombra (`0.24 * side`).
- **Destello especular (`SPEC_DIR = (-0.28, 0.52, 0.81)`, exponente `7.0`):** dispara blanco puro en las facetas de corona y se intensifica con el pulso musical (`0.34 + pulse * 0.30`).

Para impedir que `strobe_pass.gdshader` tiña involuntariamente los poliedros 3D en reposo, `ClubInteractions.build_heart_pool()` encadena `mat.next_pass = mask` usando `godot/shaders/screen_mask.gdshader` (`render_mode blend_mul`, `ALBEDO = vec3(1.0)`, `ALPHA = 0.0`), limpiando `ALPHA = 0.0` sobre los píxeles ocupados por el poliedro sólido y su octaedro satélite.

Cuando el jugador **acierta un beat** (`Space` / `Beat` dentro de `RhythmRules.BEAT_HIT_WINDOW`), `HeartbeatState` activa dos envolventes complementarias: `spark` (`SPARK_DURATION = 0.36 s`, impacto inmediato) y `hit_glow` (`GLOW_DURATION = 0.68 s`, cola luminosa). Durante `hit_glow > 0`, tanto el corazón del HUD como los corazones 3D de pareja se iluminan internamente con los mismos efectos visuales del fondo del club:

1. **Proyección risográfica diagonal por faceta (`HeartMesh.shade_chord_facet` / `dance_heart.gdshader`):** proyecta sobre cada triángulo del poliedro franjas diagonales en movimiento (`slab_axis` a ~32° y `stripe_axis` cruzado con el `beat`) que alternan `paper`, `bleed`, `pop` y `dancer` del acorde activo (`[paper, ink, grid, dancer, bleed, pop]`), moduladas por la luminancia direccional 3D de cada cara para no perder nunca la lectura facetada del cristal.
2. **Haces cónicos de foco (`HudHeart.draw_background_beams`):** abanico de 6 cuñas traslúcidas detrás del poliedro del HUD que giran lentamente con `beat` alternando `bleed` y `pop`, replicando en 2D los conos de techo de `light_beam.gdshader` (reducidos en *Gentle Mode*).
3. **Desregistro cromático lateral (`CHROMATIC_SPLIT_PX = 9.5 px`):** dos fantasmas facetados desplazados a izquierda (`bleed`) y derecha (`pop`) replican la separación RGB horizontal de `strobe_pass.gdshader`.
4. **Corte *glitch* por franjas horizontales (`GLITCH_SLICE_PX = 7.0 px`):** exclusivamente en modo estrobo (`intense == true`) y durante el pico inicial del impacto (`spark > 0.18`), las facetas aplican un cizallamiento horizontal cuantizado por bandas `floor(y / 11 px)`, homólogo al *row-slice scanline tear* del post-proceso.
5. **Esquirlas octaédricas teñidas por el acorde (`draw_poly_shards`):** las 6 esquirlas cristalinas que estallan radialmente y el octaedro satélite 3D adoptan las tintas `pop`, `bleed` y `paper` del acorde activo.

### 2.4. Geometría del frustum de cámara y reciclaje FIFO en `DanceHearts`

Al bailar cerca de un invitado (`d ≈ 1.0–1.3 m`, dentro de `ClubLayout.GUEST_INTERACT_REACH = 2.0 m`), la cámara en primera persona opera con `PlayerRules.STAND_EYE_HEIGHT = 1.64 m` y un campo de visión vertical `PlayerRules.LANDSCAPE_FOV = 72.0°` ($\tan 36^\circ \approx 0.7265$). Con mirada horizontal (`pitch = 0`), la cota superior del *frustum* a distancia $d$ es:

$$y_{\max}(d) = h_{\text{ojo}} + d \cdot \tan\left(\frac{\text{FOV}_y}{2}\right) = 1.64 + 0.7265\,d$$

- Para $d = 1.0\text{ m}$: $y_{\max} \approx 2.367\text{ m}$.
- Para $d = 1.2\text{ m}$: $y_{\max} \approx 2.512\text{ m}$.

Emitir corazones por encima de `2.2 m` hacía que salieran del borde superior del *viewport* casi al nacer. Para mantener todo su recorrido dentro del encuadre natural de baile (`y ≈ 2.36–2.51 m`):

- **Origen rebajado y adelantado (`club_interactions.gd`):** `HEART_SPAWN_HEIGHT = 1.92 m` (altura de cabeza/hombros altos), adelantado `HEART_FORWARD_OFFSET = 0.24 m` desde el bailarín hacia el jugador para evitar intersección con la malla facetada y su corona de aura.
- **Ascenso y deriva perpendicular:** elevación total `HEART_RISE = 0.72 m` con desvanecimiento `1.0 - smoothstep(0.76, 1.0, age)` antes de tocar el borde del *frustum*, combinada con oscilación lateral perpendicular al vector jugador-bailarín (`side = Vector3(-forward.z, 0.0, forward.x)`, amplitud `0.15 m` + `beat_sway` de `0.07 m`).
- **Corrección del bug modular en el pool (`dance_hearts.gd`):** con `POOL_SIZE = 6`, `LIFETIME = 2.2 s` y `SPAWN_INTERVAL = 0.65 s`, coexisten $\lceil 2.2 / 0.65 \rceil = 4$ corazones vivos simultáneos. Una selección de índice con incremento de paso `2` módulo `6` sufre $\gcd(2, 6) = 2$, visitando únicamente el subconjunto `{0, 2, 4}` (`3` de los `6` slots) y reciclando prematuramente corazones aún visibles mientras los slots impares `{1, 3, 5}` quedaban muertos. `DanceHearts.find_oldest_slot()` reemplaza la aritmética modular por búsqueda directa del menor `_born[idx]` (inicializado en `UNBORN = -100.0`), garantizando rotación FIFO uniforme sobre los 6 slots.

---

## 3. Arquitectura Unificada del HUD (`ClubHud`, `HudHeart`, `shell.html`, `tab-audio.js`)

### 3.1. Limpieza de duplicidades y elementos heredados

Se eliminaron dos focos de ruido visual arrastrados de etapas previas:

- **Multiplicador duplicado en la esquina superior izquierda:** `ClubHud.show_status()` dejó de imprimir `x1..x4` en `ChapterLabel`; el combo pertenece exclusivamente al corazón rítmico inferior.
- **Cartel verde lima `Music source · M` arriba a la derecha:** `src/tab-audio.js` inyectaba un bloque flotante de alto contraste (`background: #b7ff36`, `top: 68px; right: 24px`) diseñado para `legacy/index.html`, que competía con el reloj del club y rompía la paleta oscura.

### 3.2. Jerarquía espacial y lenguaje `CLUB_BLACK` (`82%`)

Tanto los nodos `Control` de Godot (`ClubHud.add_text_backing()`) como la barra DOM (`#sound-bar` en `godot/web/shell.html`) comparten exactamente los mismos tokens visuales: fondo `Palette.CLUB_BLACK` (`#120722` / `rgba(18, 7, 34, 0.82)`), borde `1 px` `Palette.ACCENT_CREAM` al `14%` (`rgba(250, 241, 200, 0.14)`), radio `6 px` y tipografía monoespaciada en `#faf1c8` / `#a9a497`.

```mermaid
flowchart TB
    subgraph Viewport["Viewport Unificado (Tecla H oculta Godot HUD + HTML #sound-bar)"]
        direction TB
        TL["Arriba-Izquierda (ChapterLabel): Sala · Modo de luz · Vaso y sorbos"]
        TR["Arriba-Derecha (TimerLabel): Reloj MM:SS"]
        TC["Arriba-Centro (HintLabel + fit_hint): Pista contextual autoajustada (se oculta sola en dance floor)"]
        BL["Abajo-Izquierda (#sound-bar HTML): Sound · Vol · Mic · Music · M"]
        BC["Abajo-Centro (HudHeart): Poliedro 3D sólido blanco-gris creciendo desde su punta inferior + Space/Beat · x1..x4"]
    end
```

| Región | Componente | Comportamiento Técnico |
| --- | --- | --- |
| **Arriba-izquierda** | `TopBar/ChapterLabel` (`hud.gd`) | Muestra `<zona> · strobe\|gentle lights` y añade `· 1 glass · N/6 sips` solo con vaso en mano. |
| **Arriba-derecha** | `TopBar/TimerLabel` (`hud.gd`) | Tiempo transcurrido `MM:SS` sin texto superfluo. |
| **Arriba-centro** | `HintLabel` + `fit_hint()` (`hud.gd`) | Mide el ancho exacto con `font.get_string_size()`, ajusta el panel al texto (`TEXT_PADDING = 10×4 px`), activa `AUTOWRAP_WORD_SMART` solo si excede el ancho disponible y se auto-oculta en `"dance floor"` cuando no hay interacción ni aviso temporal. |
| **Abajo-centro** | `HudHeart` + `HeartbeatState` | Anclado en `(view.x * 0.5, view.y - bottom_gap)` (`16 px` escritorio, `236 px` móvil vertical, `18 px` móvil horizontal). Crece **hacia arriba desde su punta inferior** (`tip_y = -label_h - 10.0`, `center.y = tip_y - 0.58 * draw_scale`) con `SIZE_PER_TIER = 0.30`, sin desbordar jamás por debajo de la etiqueta `Space · x1` (`Beat · x1` vía `TouchHints`, o `SYNC...` durante el *buffer* de `2 s`). Proyecta en 3D real las `60` facetas de `HeartMesh` en blanco-gris mineral en reposo, ilumina facetas, haces `bleed`/`pop`, desregistro cromático, *glitch* horizontal (estrobo) y esquirlas con el acorde del fondo durante `hit_glow` (`0.68 s`) al acertar un beat, y al perder el combo desinfla su tamaño con una curva Hermite cúbica proporcional (`0.87 s–1.51 s`, derivada inicial y final `0`) acompañada en fallos activos por una sacudida 3D amortiguada (`0.56 s`) y eco gris pizarra. |
| **Abajo-izquierda** | `#sound-bar` (`shell.html`, `tab-audio.js`) | Agrupa `Sound: on/off`, `Vol` (`58 px`), micrófono móvil y `.tab-audio-controls` (`Music · M`). En `@media (pointer: coarse)` sube a `top: 82px` centrado para despejar ambos pulgares. Si `#sound-bar` no existe en el DOM (`legacy/index.html` / `scripts/export.py`), `tab-audio.js` activa intacto su *fallback* flotante original. |
| **Modo limpio (`H`)** | `toggle_hud_chrome()` + `setHudVisible()` | `ClubMain` conmuta `_hud.toggle_hud_chrome()` y llama a `AudioProvider.set_hud_visible(shown)` → `openSlavedBridge.setHudVisible()` → `document.body.classList.toggle('hud-hidden', !visible)`, ocultando simultáneamente Godot y `#sound-bar`. |

---

## 4. Análisis Espectral (`0:15`–`1:02`) y Síntesis del Lead Distorsionado (`src/audio.js`)

### 4.1. Pipeline de captura en navegador y aislamiento de subagentes

Para diseñar un *lead* original que compartiera la densidad física y tímbrica de la pista de baile sin copiar notas, se muestreó el intervalo `0:15`–`1:02` (entrada y desarrollo del *lead* ácido agudo) directamente en el navegador mediante `video.captureStream()`, grabación con `MediaRecorder` y análisis espectral con `AnalyserNode` (`fftSize = 8192`, resolución de `~5.86 Hz/bin` a `48 kHz`), depositando las capturas y tablas espectrales en `dist/reference/` (excluido de Git mediante `dist/` en `.gitignore`).

**Aprendizaje operativo sobre concurrencia de subagentes:** los subagentes dedicados a captura multimedia (`captureStream()`, `MediaRecorder`, FFT en tiempo real) deben ejecutarse **aislados** de los subagentes que conducen navegación e interacción 3D WebGL. Compartir sesión o pestaña activa entre ambos provoca contención en el hilo de composición/audio, invalidación de gestos de activación de `AudioContext` y pérdida de ventanas FFT estacionarias.

### 4.2. Hallazgos acústicos medidos vs. síntesis previa descartada

| Parámetro Acústico (`0:15`–`1:02`) | Medición Espectral | Síntesis Previa (Descartada) | Nueva Síntesis (`src/audio.js`) |
| --- | --- | --- | --- |
| **Factor de cresta (`Peak / RMS`)** | `crest ≈ 2.78` (compresión densa continua) | *Pluck* corto de decaimiento rápido y transitorio fino | Doble etapa *fuzz* `4x` (`drive 26` → `drive 7.5`) + limitador `8:1` |
| **Serie armónica** | Par e impar fuertes: `2x = -6.95 dB`, `3x = -11.32 dB`, `4x = -12.23 dB` | *Ring-mod* fijo a `131 Hz` + *bit-crush* de 2 niveles (bandas inarmónicas metálicas) | Curva `makeLeadFuzzCurve` asimétrica centrada en `0.0` (rica en `2x`, `3x`, `4x`) |
| **Formantes medios** | Garganta dominante en `1100–1300 Hz` y mordida en `2150 Hz` | Sin formantes vocales fijos | Pre-énfasis móvil `~1180 Hz` + `throatFormant` (`1180 Hz`, `+7.5 dB`) + `biteFormant` (`2150 Hz`, `+4.5 dB`) |
| **Caída en agudos** | `oct7 = -38.7 dB` (atenuación de gabinete) | Aliased *bit-crush* abierto en alta frecuencia | `leadCabinet` pasa-bajos a `4650 Hz` (`Q = 0.9`) acoplado a `energy` y `tipsiness` |
| **Articulación temporal** | Notas sostenidas de `2–5` semicorcheas con solapamiento, *slides* y roces de semitono | Notas aisladas de `1` paso sin portamento ni intermodulación | `leadHolds` de `1–5` pasos (`sustain + 0.46` pasos de cola solapada), *glide* y oscilador `rub` (`+1` / `+7` st) |

### 4.3. Topología del Lead Distorsionado (`buildTopLayers` + `playLead`)

```mermaid
flowchart LR
    OSC1["Sawtooth Body (hz + glide + vibrato)"] --> LPF_V["Note LPF (Q 3.6, 2.9-4.4 kHz -> 1.45-2.0 kHz)"]
    OSC2["Sawtooth Edge (hz * 1.008..1.016, gain 0.62)"] --> LPF_V
    OSC3["Optional Rub Saw (+1 st o +7 st)"] --> LPF_V
    LPF_V --> VCA["Sustained Step VCA (2-5 steps + overlap tail)"]
    VCA --> PRE["Wandering Throat Peak (~1180 Hz x 0.86..1.24, +6.5 dB)"]
    PRE --> FZ1["Asymmetric Diode Fuzz 1 (drive 26, 4x oversample)"]
    FZ1 --> HPF["Inter-stage Highpass (265 Hz, Q 0.8)"]
    HPF --> FZ2["Asymmetric Diode Fuzz 2 (drive 7.5, 4x oversample)"]
    FZ2 --> F1["Throat Formant (1180 Hz, Q 1.55, +7.5 dB)"]
    F1 --> F2["Bite Formant (2150 Hz, Q 1.35, +4.5 dB)"]
    F2 --> CAB["Lead Cabinet LPF (4650 Hz + energy - tipsiness)"]
    CAB --> DRY["Dry Gain (0.48)"]
    DRY --> TMIX["topMix -> Top Limiter (-12 dB, 8:1)"]
    DRY --> SEND["topSend"]
    SEND --> CLOUD["Spectral Cloud (2.4s, 30 F#m partials + Fuzz 9)"]
    SEND --> PONG["Dirty Ping-Pong Echo (3 steps, 1.4/1.9 kHz, fb 0.16)"]
    CLOUD --> TWET["topWet (Kick Sidechain Duck)"]
    PONG --> TWET
    TWET --> TMIX
    TMIX --> OUT["Master Output -> createRoomSound (460 Hz..16 kHz)"]
```

Decisiones clave de procesamiento de señal en `src/audio.js`:

- **Asimetría centrada en cero (`makeLeadFuzzCurve`):** para generar el segundo armónico a `-6.95 dB` junto al tercero a `-11.32 dB`, el *waveshaper* aplica plegado positivo `tanh(d * 1.25) + 0.18 * sin(min(π, d * 0.85))` y compresión negativa más suave `0.66 * tanh(d * 0.72)` con sobremuestreo `4x`. A diferencia de un *bias* cuadrático constante (`+ c * x²` desplazado), evalúa exactamente `0.0` en `x = 0`, evitando *DC offset* y silbidos residuales durante los silencios.
- **Filtro pasa-altos inter-etapa (`LEAD_LOW_CUT_HZ = 265 Hz`):** cuando la cola de liberación (`+0.46 * STEP_SEC`) de una nota sostenida se solapa con la siguiente, o cuando entra el tercer oscilador `rub`, la primera etapa `drive = 26` produce tonos diferencia ($f_2 - f_1$) graves. Cortar por debajo de `265 Hz` antes de la segunda etapa `drive = 7.5` conserva el rugido de intermodulación en medios sin enturbiar el sub-bajo de `F#1` (`46.25 Hz`).
- **Estabilidad del eco distorsionado (`TOP_ECHO_FEEDBACK = 0.16`):** cada repetición del *ping-pong* (`STEP_SEC * 3`) atraviesa `makeAcidFuzzCurve(3.2)`, cuya pendiente cerca de cero amplifica señales débiles ~`4×`; limitar la realimentación base a `0.16` (`+0.045` con `tipsiness`) evita auto-oscilación infinita.
- **Inserción post-limitador (`topMix`):** tanto la maraca como el *lead* se suman a `output` **después** del compresor/limitador del bus de bajo (`14:1`), impidiendo que el sub-bajo (`59.7%` de la energía espectral) los ahogue por bombeo.

### 4.4. Mutación melódica intermitente (`mutateLeadPhrase`)

La melodía opera sobre una escala original de 10 notas en `F#` menor con segunda bemol (`G`), tritono (`C5`) y sexta dórica (`D#5`), expresada en semitonos desde `F#1 = 46.249 Hz`:

```text
LEAD_SCALE = [ 34 (E4), 36 (F#4), 37 (G4), 39 (A4), 42 (C5), 43 (C#5), 45 (D#5), 46 (E5), 48 (F#5), 49 (G5) ]
```

Cuatro frases originales de 16 pasos (`LEAD_PHRASES`) rotan según `LEAD_ORDER = [0, 0, 1, 2, 0, 3, 1, 3]` (entrando tras el primer compás y descansando en los compases `12` y `13` de cada `16`). Al inicio de cada compás, `mutateLeadPhrase(bar, time)` decide entre estabilidad y variación salvaje (`wild = bar > 1 && (bar % 4 === 3 || Math.random() < 0.36)`):

- **~62% de comportamiento anclado al *hook* (`64%` en compases ordinarios `bar % 4 !== 3` y compás de presentación):** respeta las notas exactas de las 4 frases principales en `F#` con sus apoyos característicos en `C5` (`42`), `C#5` (`43`) y `D#5` (`45`), manteniendo duraciones llenas de `2–5` pasos, `38%` de probabilidad de *slide* y `14%` de roce armónico en notas largas (`span >= 3`).
- **~38% de excursiones salvajes (`36%` aleatorio en compases ordinarios + remate sistemático cada 4.º compás `bar % 4 === 3`):**
  - `45%` de probabilidad de conmutar a cualquier otra frase del banco fuera de `LEAD_ORDER`.
  - `42%` de mutación por nota activa hacia grados vecinos (`LEAD_NEIGHBORS = [-2, -1, 1, 2, 3, -5]`) o apertura de respiración (`14%` silencio).
  - `18%` de inyección de síncopas en semicorcheas impares vacías precedidas por nota.
  - Incremento de portamentos (`58%`), articulación recortada (`25%` en notas de `> 2` pasos) y duplicación de dobles cuerdas disonantes (`32%` en `span >= 3`, alternando roce áspero de semitono `+1` y quinta justa `+7`), además de desplazar `leadDetune` (`1.008–1.016`) y la resonancia de garganta `leadPreFilter` (`0.86×–1.24×`).

---

## 5. Modo Debug Local vs. Seguridad en Release (`dist/debug` + `scripts/dev-server.cjs`)

El requisito número uno de seguridad y confort ([game-design.md](game-design.md) §6) exige que **todo build público muestre siempre la advertencia de luces estroboscópicas** antes de emitir cualquier destello. Al mismo tiempo, recargar docenas de veces durante el ajuste de shaders y audio en `http://127.0.0.1:4173` requería entrar directamente al club sin modificar archivos rastreados por Git ni arriesgar una regresión en producción.

### Separación estricta entre `dist/debug/` y la raíz del repositorio

```mermaid
flowchart LR
    subgraph LocalDev["Iteración Local (npm run dev -> scripts/dev-server.cjs)"]
        REQ["GET /index.{html,js,pck,wasm} en 127.0.0.1:4173"] --> CHK{"RELEASE != 1 y existe en dist/debug/?"}
        CHK -->|"Sí (Modo Debug por defecto)"| DBG["Sirve dist/debug/index.* (--export-debug)"]
        CHK -->|"No (RELEASE=1 o sin build debug)"| REL_LOCAL["Sirve ./index.* de raíz (--export-release)"]
        JS_REQ["GET /audio.js, /tab-audio.js, /audio-bridge.js"] --> LIVE_JS["Sirve JS en vivo desde la raíz + SSE /__reload (400ms)"]
        DBG --> SKIP["OS.is_debug_build() == true -> choose_entry(false) salta IntroOverlay"]
    end

    subgraph ProdBuild["Producción (godot/build.sh -> GitHub Pages / itch.io)"]
        BSH["godot --headless --export-release Web ./index.html"] --> ROOT_OUT["Artefactos en raíz (dist/ ignorado en .gitignore)"]
        ROOT_OUT --> WARN["OS.is_debug_build() == false -> IntroOverlay obligatorio antes de cualquier destello"]
    end
```

| Entorno / Ruta | Comando / Artefacto | `OS.is_debug_build()` | Comportamiento de `IntroOverlay` y Archivos JS |
| --- | --- | --- | --- |
| **Desarrollo local (`http://127.0.0.1:4173`)** | `godot --export-debug "Web" ../dist/debug/index.html` + `npm run dev` | `true` | `ClubMain._ready()` invoca `_hud.choose_entry(false)` automáticamente; `dev-server.cjs` sirve `dist/debug/index.*`, lee los `.js` en vivo desde la raíz y recarga Chrome vía SSE `/__reload` al detectar cambios en el árbol o en `dist/debug/index.pck`. |
| **Verificación local de Release** | `RELEASE=1 npm run dev` | `false` | Desactiva la redirección a `dist/debug/` y sirve el build `--export-release` de la raíz para auditar la tarjeta de entrada localmente. |
| **Producción (GitHub Pages / itch.io)** | `godot/build.sh` (`--export-release "Web" "$OUT_DIR/index.html"`) | `false` | `dist/` está excluido en `.gitignore`. La raíz solo contiene binarios `--export-release`, garantizando que todo visitante vea la advertencia de fotosensibilidad y pueda elegir *Gentle Mode* o *Strobes* antes de iniciar. |
