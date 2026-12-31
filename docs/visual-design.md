# Slave of Disco — Visual & Art Direction

## 1. Core Pillar: Overprinted Risograph Strobe

Slave of Disco uses flat, high-contrast color blocking inspired by *Slave of God* (2012):

- **4-ink risograph overprint** (`ink`, `midtone`, `accent`, `paper`) snapping on musical beats in Strobe mode.
- **Graphic silhouettes over surface detail** — faceted low-poly bodies, bold floor grid lines, and sweeping geometric beams.
- **One house black** — `Palette.CLUB_BLACK`, a violet near-black taken from the idle eye. The entrance, ceiling, walls, booth, speakers, sign plates, Gentle Mode floor, fog and the strobe's dark ink use it or a close shade. The eye keeps its own black, `SCREEN_INK` (section 4).
- **Gentle Mode (`L`)** — disables full-screen risograph inversions, glitch tears, light beams, and fiery aura flickers while keeping the stylized room legible.

## 2. Characters & Choreography (`guest_mesh.gd`, `club_guests.gd`)

- **Faceted V-taper torsos** (`5` radial segments) with bright core highlight blocks.
- **Small angular triangular heads** (`PrismMesh`) with zero facial features and spiky aura crowns.
- **Chunky flared rectangular forearms and boots** (`BoxMesh`) with blunt flat cuffs and color-bleed fringes.
- **Saturated color-bleed aura echoes** behind dancers that expand and shift on `pulse`.
- **Snappy wide-stanced poses** (`snap_window = 0.12` in Strobe mode) across four archetypes: *Diagonal Slash*, *Ecstatic Reach*, *Feral Hunch*, and *Vogue Twist*.

## 3. World & Post-Process Shaders (`godot/shaders/`)

- `floor_ripples.gdshader` — bold square floor tile grid (`ink` / crimson lines over cream, acid-yellow, and electric-cyan tiles).
- `ceiling_dots.gdshader` — perforated circular dot-matrix light banks across the ceiling.
- `wall_rings.gdshader` — diagonal multi-color scanlines and geometric strobe wedges on the side walls.
- `world_projection.gdshader` — moving color slabs and stripes over the walls and fixtures of the club, bent by the melody.
- `dancer_poster.gdshader` — flat three-color shading for the dancers, by facet.
- `club_screen.gdshader` — amber-framed dance-floor screen (`7.68m × 4.32m`) and unframed restroom screen (`3.84m × 2.16m`). Both show shared video, or the idle eye over swirling liquid op-art ribbons when there is none (see section 4).
- `light_beam.gdshader` — six translucent spotlight cones turning slowly from a ceiling hub over the dance floor, alternating the chord's `bleed` and `pop` colors. They add light only (never black), fade out before the tip, are cut where they would cross in front of the projection screen, and are hidden in Gentle Mode.
- `strobe_pass.gdshader` — full-screen 4-ink risograph quantizer, horizontal RGB chromatic separation (`8–24px`), row-slice scanline glitch jitter, and tipsiness blur. It never touches the projection screens (see section 4). It draws no shapes of its own: anything locked to the view instead of the room causes motion sickness.

## 4. Projection Screens & Idle States

An empty screen is still part of the club, never a loading state or an error. It layers one minimal drawing, almost always still, over the moving color of the room.

| State | When | What the screens show |
| --- | --- | --- |
| **Idle** | No music source, an audio-only source, or video still waiting on its delay | The black line eye over the liquid ribbons |
| **Live** | Shared tab video is arriving | The video; **V** toggles the YouTube crop |

**Free of effects:** screens and their frame show exactly as they are. Strobe colors, bleed, glitch tears and the tipsy blur skip them and pick up nothing from them, while anyone standing in front still gets every effect. `screen_mask.gdshader` marks the visible screen pixels in the image's alpha channel, and `strobe_pass.gdshader` leaves those alone.

### The idle eye

A minimal **Eye of Horus**, reduced to a few strokes:

- **Eye:** two lids, an iris ring and a solid pupil, with a straight kohl line extending the outer corner.
- **Lashes:** five short ones, on the upper lid only.
- **Mark:** a solid trapezoid falling from the lower lid, narrow at the top and wide at the base.
- **Tail:** one curve sweeping from the lower lid toward the outer side and closing in a spiral.
- **Nothing else:** no brow (the lashes take its place), highlight, shading or text.
- **One line weight** for every stroke: `5.2%` of the screen height. The pupil and the trapezoid are the only filled shapes.
- **One color:** `Palette.SCREEN_INK`. The eye has no fill, so the ribbons show through the white and the iris.
- **Always fully visible:** on the restroom screen the symbol spans about `63%` of the width and `85%` of the height, centered as a whole. On the main screen it is `77.5%` of that size and raised, so the DJ booth never covers it (`MAIN_EYE_SIZE`, `MAIN_EYE_LIFT` in `club_effects.gd`).
- **Clear surroundings:** no sign or fixture overlaps the screens. The "DANCE FLOOR" sign sits on the front of the DJ booth.
- **Rare blink:** while the player keeps looking at an eye, it has a small chance to blink: about one quick blink (`0.3 s`) every 25 seconds of looking. The upper lid and its lashes come down to the lower lid; everything else stays put. An eye nobody watches never blinks. Timing lives in `eye_blink.gd`.
- **Otherwise still:** it does not track the player or move to the beat. Apart from the blink, only the ribbons behind it move, drifting slowly at a constant pace that ignores the music.
- **Gentle Mode** dims the ribbons to `55%` (linear light) and stops their drift. The eye is unchanged.

Proportions are constants at the top of `club_screen.gdshader`, in drawing units (`1.25` per screen height, origin at the pupil).

### Adding another idle or empty state

1. Use one recognizable subject, readable from the far end of the dance floor.
2. Draw it with a single line weight and at most two small filled shapes.
3. Draw it in `Palette.SCREEN_INK` over the ribbons; do not add a new hue.
4. Keep the drawing still and leave movement to the ribbons behind it. The eye's blink is the only exception: it is rare, brief and never follows the music, so it surprises without distracting.
5. Put instructions in the HUD, not on the surface.
6. Check it in Gentle Mode and under all four strobe chords.

## 5. HUD Immersion (`hud.gd`, `hud_heart.gd`, `shell.html`)

- **One visual language:** every HUD pill—room status at top-left, timer at top-right, contextual hints at top-center, rhythm heartbeat at bottom-center, and the compact audio bar (`Sound`, `Vol`, `Music · M`) at bottom-left—shares `CLUB_BLACK` (`82%` opaque), subtle `ACCENT_CREAM` borders, and `6px` rounded corners.
- **Bottom-center heartbeat & dance hearts:** at rest, both the player's HUD heart and the floating hearts over a dance partner are solid 60-facet 3D crystal polyhedra (`HeartMesh`) shaded strictly by flat per-triangle directional lighting across a neutral white-to-charcoal-grey ramp (`#ffffff` down to `#333845`) with zero cartoon outlines (`screen_mask.gdshader` keeps the 3D polyhedra untinted by `strobe_pass` while idle). Landing a beat (`Space` / `Beat`) illuminates both polyhedra (`hit_glow`, `0.68s`) with the club background's active visual language: diagonal risograph chord slabs & scanline stripes projected across the 60 facets (`world_projection` palette `[paper, ink, grid, dancer, bleed, pop]`), sweeping `bleed`/`pop` spotlight beam wedges behind the HUD gem, left-`bleed`/right-`pop` chromatic misregistration ghosts, subtle horizontal row-slice glitch shear in Strobe Mode, and chord-lit 3D crystal shards.
- **Top-center hints:** contextual hints center beneath the top status bar and auto-clear on the dance floor unless an interaction prompt or transient feedback message is active.
- Press **H** at any time to toggle the entire HUD chrome (including the HTML audio bar) for a pure full-bleed viewport.

### Touch controls (`touch_controls.gd`, `touch_button.gd`)

- They appear on phones and tablets, or on the first touch of any screen. The mouse layout never shows them.
- One look for every control: `CLUB_BLACK` fill, a 1 px `ACCENT_MINT` outline and `ACCENT_CREAM` text. A pressed or active control turns solid mint.
- Joystick at the bottom left, buttons at the bottom right with the most used ones closest to the thumb. The center stays clear.
- Sizes are CSS pixels, so buttons (`72 × 52`) keep the same size on every phone.
- The sound and microphone buttons sit under the hint, away from both thumbs.
- Hints move to the top and name buttons instead of keys. Add new key names to `touch_hints.gd`.
- Portrait widens the view to `95°` vertically so the room still reads on a narrow screen.
