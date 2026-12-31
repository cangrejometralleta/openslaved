class_name TouchHints

# Rewrites keyboard hints with the names of the on-screen touch controls.

const WHOLE_HINTS := {
	"WASD: walk · Space: beat · B: dance · E / click: interact · Q: sip · X: stool · M: music · L: lights · H: HUD":
	"Joystick: walk, push further to run · drag: look around",
	"WASD: move · Space: beat · B: dance · E: interact · Q: drink · X: bar stool · L: lights":
	"Joystick: walk, push further to run · drag: look around",
}
# Longest first, so partial matches never leave a stray key behind.
const KEY_NAMES := [
	["mouse or J/R to look", "drag to look"],
	["Press L to switch", "Tap Lights to switch"],
	["L to disable", "Lights to disable"],
	["E / click / B:", "Interact / Dance:"],
	["E / click", "Interact"],
	["E / stand still", "Interact / stand still"],
	["Space ·", "Beat ·"],
	["Space:", "Beat:"],
	["Q:", "Drink:"],
	["X:", "Sit:"],
	["B:", "Dance:"],
]


static func translate_hint(message: String) -> String:
	if WHOLE_HINTS.has(message):
		return WHOLE_HINTS[message]
	for pair: Array in KEY_NAMES:
		message = message.replace(pair[0], pair[1])
	return message
