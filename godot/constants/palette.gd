class_name Palette

# Authentic Slave of God risograph chords and fixture colors.

# House black: the violet near-black of the idle eye, shared by the rooms, fixtures and strobe ink.
# Kept a step away from SCREEN_INK so the strobe pass never mistakes the room for the eye.
const CLUB_BLACK := Color("#120722")
const BACKGROUND := CLUB_BLACK
const FOG := Color("#170a28")
const FLOOR_DARK := Color("#160a26")
const FLOOR_LIGHT := Color("#faf1c8")
const FLOOR_RESTROOM := Color("#233329")
const CEILING := CLUB_BLACK
const WALL_LEFT := Color("#1c0f2e")
const WALL_RIGHT := Color("#1b0e2c")
const WALL_REAR := Color("#190d2a")
const WALL_RESTROOM := Color("#26292e")
const WALL_ENTRANCE := Color("#1f0c40") # Extra violet: the warm lights gray it out.
const WALL_SMOKING := Color("#14181c")

const BAR_BODY := Color("#1c0f2e")
const BAR_TOP := Color("#faf1c8")
const BAR_SHELF := Color("#2a1a3c")
const STOOL_BASE := Color("#180c29")
const STOOL_SEAT := Color("#f5ea96")
const GLASS_TINT := Color(0.78, 1.0, 0.92, 0.55)
const DRINK_LIQUID := Color("#ffb52e")

const BOOTH_BODY := Color("#180c29")
const BOOTH_TOP := Color("#f5ea96")
const SPEAKER_CABINET := CLUB_BLACK
const SPEAKER_CONE := Color("#2c1c3e")
const DECK_BODY := Color("#0f051b")
const SCREEN_FRAME := Color("#d8a022")
# Reserved black: the strobe pass finds the idle eye by this color. Do not reuse it elsewhere.
const SCREEN_INK := Color("#0c0018")
# What SCREEN_INK measures on screen: the renderer shifts near-blacks. Measure again if SCREEN_INK changes.
const SCREEN_INK_DISPLAYED := Color("#060015")

const SINK_COUNTER := Color("#8fb0a0")
const SINK_BASIN := Color("#dff2e6")
const TROUGH_WATER := Color("#3a7e8c")
const MIRROR_METAL := Color("#668b91")
const ASHTRAY_METAL := Color("#5d6570")

const ACCENT_AMBER := Color("#ffb824")
const ACCENT_COPPER := Color("#ec481e")
const ACCENT_BLUE := Color("#2b1ee0")
const ACCENT_MINT := Color("#20f8c4")
const ACCENT_PINK := Color("#ff1b78")
const ACCENT_CREAM := Color("#faf1c8")
const LAMP_SMOKING := Color("#a3bda9")

const BOTTLE_COLORS := [
	Color("#faf1c8"),
	Color("#ff1d38"),
	Color("#20f8c4"),
	Color("#f5ee16"),
	Color("#2b1ee0"),
]

const GUEST_HEAD := Color("#20f8c4")
const GUEST_COLORS := [
	Color("#20f8c4"),
	Color("#faf1c8"),
	Color("#ff5e1a"),
	Color("#2b1ee0"),
]
const GUEST_AURAS := [
	Color("#ff1d38"),
	Color("#ff18a8"),
	Color("#4cff1a"),
	Color("#2b1ee0"),
]
const CIGARETTE_PAPER := Color("#faf3dc")
const CIGARETTE_EMBER := Color("#ff5a14")

const CHORD_PHRASE := [0, 0, 1, 0, 2, 3, 1, 2]

# Five-role chords sampled from Slave of God gameplay frames, with their espresso blacks replaced by CLUB_BLACK:
# [paper, ink, grid_line, dancer, bleed, pop]
const RISO_CHORDS := [
	# Frame 144: Warm cream paper + espresso black grid/rays + aqua-mint crowd + crimson bleed + acid yellow/lime
	[Color("#faf1c8"), CLUB_BLACK, CLUB_BLACK, Color("#20f8c4"), Color("#ff1d38"), Color("#f5ee16")],
	# Frame 156: Ivory paper + charcoal ink + ivory/cobalt crowd + ultraviolet cobalt bleed + acid lime/yellow
	[Color("#fbf2d4"), CLUB_BLACK, Color("#2b1ee0"), Color("#fff6da"), Color("#f21bb8"), Color("#52ff18")],
	# Frame 154: Electric turquoise floor + umber ink + vermilion grid + fiery tangerine crowd + crimson bleed + lime
	[Color("#24f2dc"), CLUB_BLACK, Color("#e82e1a"), Color("#ff6a18"), Color("#ff1a58"), Color("#b6ff18")],
	# Frame 138: Espresso dark + hot-pink/crimson slabs + cream grid + hot-magenta crowd + neon-lime bleed + cream pop
	[CLUB_BLACK, CLUB_BLACK, Color("#faf1c8"), Color("#ff1a6c"), Color("#46ff1a"), Color("#faf1c8")],
]

const GENTLE_CHORD := [
	Color("#1f1433"), CLUB_BLACK, Color("#54685e"), Color("#28d8b0"), Color("#c83858"), Color("#e8dc9e")
]
