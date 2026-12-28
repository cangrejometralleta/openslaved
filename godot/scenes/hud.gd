class_name ClubHud
extends CanvasLayer

# Entry warning overlay and live club HUD status.

signal entry_chosen(gentle_mode: bool)

@onready var _intro: Control = $IntroOverlay
@onready var _top_bar: Control = $TopBar
@onready var _chapter: Label = $TopBar/ChapterLabel
@onready var _timer: Label = $TopBar/TimerLabel
@onready var _hint: Label = $HintLabel

var hud_visible := true


func _ready() -> void:
	$IntroOverlay/Card/Buttons/StrobeButton.pressed.connect(func() -> void: choose_entry(false))
	$IntroOverlay/Card/Buttons/GentleButton.pressed.connect(func() -> void: choose_entry(true))


func toggle_hud_chrome() -> bool:
	hud_visible = not hud_visible
	_top_bar.visible = hud_visible
	_hint.visible = hud_visible
	return hud_visible


func choose_entry(gentle_mode: bool) -> void:
	_intro.visible = false
	entry_chosen.emit(gentle_mode)


func show_status(zone: String, gentle_mode: bool, multiplier: int, glasses: int, sips_left: int, elapsed: float) -> void:
	var mode_text := "gentle lights" if gentle_mode else "strobe"
	var drink_text := " · %d glass · %d/%d sips" % [glasses, sips_left, PlayerRules.SIPS_PER_GLASS] if glasses > 0 else ""
	_chapter.text = "%s · %s · x%d%s" % [zone, mode_text, multiplier, drink_text]

	var minutes := int(elapsed) / 60
	var seconds := int(elapsed) % 60
	_timer.text = "%02d:%02d" % [minutes, seconds]


func show_hint(message: String) -> void:
	_hint.text = message
