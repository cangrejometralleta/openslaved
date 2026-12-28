class_name Palette

# Authentic Slave of God risograph chords and fixture colors.

const BACKGROUND := Color("#12100c")
const FOG := Color("#16130e")
const FLOOR_DARK := Color("#17130c")
const FLOOR_LIGHT := Color("#faf1c8")
const FLOOR_RESTROOM := Color("#233329")
const CEILING := Color("#12100c")
const WALL_LEFT := Color("#1c1712")
const WALL_RIGHT := Color("#1a1712")
const WALL_REAR := Color("#181510")
const WALL_RESTROOM := Color("#26292e")
const WALL_ENTRANCE := Color("#1c1814")
const WALL_SMOKING := Color("#14181c")

const BAR_BODY := Color("#1e1614")
const BAR_TOP := Color("#faf1c8")
const BAR_SHELF := Color("#2c221c")
const STOOL_BASE := Color("#181410")
const STOOL_SEAT := Color("#f5ea96")
const GLASS_TINT := Color(0.78, 1.0, 0.92, 0.55)
const DRINK_LIQUID := Color("#ffb52e")

const BOOTH_BODY := Color("#181410")
const BOOTH_TOP := Color("#f5ea96")
const SPEAKER_CABINET := Color("#12100c")
const SPEAKER_CONE := Color("#2e2820")
const DECK_BODY := Color("#0e0c0a")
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

# Five-role chords sampled directly from Slave of God gameplay frames:
# [paper, ink, grid_line, dancer, bleed, pop]
const RISO_CHORDS := [
	# Frame 144: Warm cream paper + espresso black grid/rays + aqua-mint crowd + crimson bleed + acid yellow/lime
	[Color("#faf1c8"), Color("#16120b"), Color("#16120b"), Color("#20f8c4"), Color("#ff1d38"), Color("#f5ee16")],
	# Frame 156: Ivory paper + charcoal ink + ivory/cobalt crowd + ultraviolet cobalt bleed + acid lime/yellow
	[Color("#fbf2d4"), Color("#15110e"), Color("#2b1ee0"), Color("#fff6da"), Color("#f21bb8"), Color("#52ff18")],
	# Frame 154: Electric turquoise floor + umber ink + vermilion grid + fiery tangerine crowd + crimson bleed + lime
	[Color("#24f2dc"), Color("#18110c"), Color("#e82e1a"), Color("#ff6a18"), Color("#ff1a58"), Color("#b6ff18")],
	# Frame 138: Espresso dark + hot-pink/crimson slabs + cream grid + hot-magenta crowd + neon-lime bleed + cream pop
	[Color("#19150f"), Color("#0f0c08"), Color("#faf1c8"), Color("#ff1a6c"), Color("#46ff1a"), Color("#faf1c8")],
]

const GENTLE_CHORD := [
	Color("#201d1a"), Color("#100e0c"), Color("#54685e"), Color("#28d8b0"), Color("#c83858"), Color("#e8dc9e")
]
