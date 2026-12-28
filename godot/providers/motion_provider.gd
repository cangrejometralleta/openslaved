class_name MotionProvider
extends RefCounted

# Isolates the browser's touch and orientation APIs. Godot has no gyroscope input on the Web.

var _bridge_ready := false


func connect_motion_bridge() -> void:
	if OS.has_feature("web"):
		_bridge_ready = bool(JavaScriptBridge.eval("typeof window.openSlavedMotion === 'object'", true))


# Phones and tablets. Touch laptops start with mouse controls and switch on their first touch.
func is_touch_primary() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))
	return OS.has_feature("mobile")


func has_motion_sensor() -> bool:
	return _bridge_ready and bool(JavaScriptBridge.eval("window.openSlavedMotion.supported()", true))


func start_motion() -> void:
	if _bridge_ready:
		JavaScriptBridge.eval("window.openSlavedMotion.start()", true)


func stop_motion() -> void:
	if _bridge_ready:
		JavaScriptBridge.eval("window.openSlavedMotion.stop()", true)


# [alpha, beta, gamma] in degrees, or empty while there is no reading.
func read_orientation() -> PackedFloat64Array:
	if not _bridge_ready:
		return PackedFloat64Array()
	return str(JavaScriptBridge.eval("window.openSlavedMotion.read()", true)).split_floats(",", false)


func was_denied() -> bool:
	return _bridge_ready and bool(JavaScriptBridge.eval("window.openSlavedMotion.denied()", true))
