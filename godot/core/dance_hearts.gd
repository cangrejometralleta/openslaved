class_name DanceHearts
extends RefCounted

# Schedules the pool of floating hearts emitted while dancing near a guest.

const POOL_SIZE := 6
const LIFETIME := 2.4
const SPAWN_INTERVAL := 1.85
const UNBORN := -100.0

var _born: Array[float] = []
var _origins: Array[Vector3] = []
var _partner_index := -1
var _next_spawn_at := 0.0


func _init() -> void:
	reset_hearts()


func reset_hearts() -> void:
	_born.resize(POOL_SIZE)
	_origins.resize(POOL_SIZE)
	for idx in range(POOL_SIZE):
		_born[idx] = UNBORN
		_origins[idx] = Vector3.ZERO
	_partner_index = -1
	_next_spawn_at = 0.0


func step_hearts(elapsed: float, partner_index: int, partner_origin: Vector3) -> void:
	if partner_index != _partner_index:
		_partner_index = partner_index
		_next_spawn_at = elapsed
	if _partner_index < 0 or elapsed < _next_spawn_at:
		return

	var slot := find_oldest_slot()
	_born[slot] = elapsed
	_origins[slot] = partner_origin
	_next_spawn_at = elapsed + SPAWN_INTERVAL


func find_oldest_slot() -> int:
	var best := 0
	for idx in range(1, POOL_SIZE):
		if _born[idx] < _born[best]:
			best = idx
	return best


func read_age(slot: int, elapsed: float) -> float:
	return (elapsed - _born[slot]) / LIFETIME


func is_alive(slot: int, elapsed: float) -> bool:
	var age := read_age(slot, elapsed)
	return age >= 0.0 and age < 1.0


func read_origin(slot: int) -> Vector3:
	return _origins[slot]
