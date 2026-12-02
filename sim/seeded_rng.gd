## Seeded RNG so runs and bugs can be replayed.
class_name SeededRng
extends RefCounted

var _rng := RandomNumberGenerator.new()
var seed_value: int


func _init(seed_in: int = -1) -> void:
	if seed_in < 0:
		_rng.randomize()
		seed_value = _rng.randi()
	else:
		seed_value = seed_in
	_rng.seed = seed_value


func next() -> float:
	return _rng.randf()


func range_f(a: float, b: float) -> float:
	return a + _rng.randf() * (b - a)


func int_n(n: int) -> int:
	return 0 if n <= 0 else _rng.randi() % n


func pick(arr: Array):
	return arr[int_n(arr.size())]
