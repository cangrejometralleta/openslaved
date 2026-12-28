# OpenSlaved — Visual & Art Direction

## 1. Core Pillar: Overprinted Risograph Strobe

OpenSlaved uses flat, high-contrast color blocking inspired by *Slave of God* (2012):

- **4-ink risograph overprint** (`ink`, `midtone`, `accent`, `paper`) snapping on musical beats in Strobe mode.
- **Graphic silhouettes over surface detail** — faceted low-poly bodies, bold floor grid lines, and sweeping geometric beams.
- **Gentle Mode (`L`)** — disables full-screen risograph inversions, glitch tears, radial wedges, and fiery aura flickers while keeping the stylized room legible.

## 2. Characters & Choreography (`guest_mesh.gd`, `club_guests.gd`)

- **Faceted V-taper torsos** (`5` radial segments) with bright core highlight blocks.
- **Small angular triangular heads** (`PrismMesh`) with zero facial features and spiky aura crowns.
- **Chunky flared rectangular forearms and boots** (`BoxMesh`) with blunt flat cuffs and color-bleed fringes.
- **Saturated color-bleed aura echoes** behind dancers that expand and shift on `pulse`.
- **Snappy wide-stanced poses** (`snap_window = 0.13` in Strobe mode) across four archetypes: *Diagonal Slash*, *Ecstatic Reach*, *Feral Hunch*, and *Vogue Twist*.

## 3. World & Post-Process Shaders (`godot/shaders/`)

- `floor_ripples.gdshader` — bold square floor tile grid (`ink` / crimson lines over cream, acid-yellow, and electric-cyan tiles).
- `ceiling_dots.gdshader` — perforated circular dot-matrix light banks across the ceiling.
- `wall_rings.gdshader` — diagonal multi-color scanlines and geometric strobe wedges on the side walls.
- `club_screen.gdshader` — giant amber-framed back-wall projection screen (`11.2m × 4.1m`) displaying swirling liquid op-art ribbons.
- `strobe_pass.gdshader` — full-screen 4-ink risograph quantizer, horizontal RGB chromatic separation (`8–24px`), row-slice scanline glitch jitter, radial sunburst wedges, and tipsiness blur.

## 4. HUD Immersion (`hud.gd`, `club.gd`)

- Bottom hints auto-clear once on the dance floor unless a transient action message is active.
- Press **H** at any time to toggle the entire HUD chrome for a pure full-bleed viewport.
