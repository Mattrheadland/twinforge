## Spins the evolution gear's sparks and ring.
extends Node3D

var _orbit: Node3D
var _ring: Node3D

func _process(dt: float) -> void:
	# the parts are added after this node enters the tree, so find them once, lazily
	if _orbit == null:
		_orbit = get_node_or_null("Orbit") as Node3D
	if _ring == null:
		_ring = get_node_or_null("Ring") as Node3D
	if _orbit:
		_orbit.rotation.y += dt * 1.8
	if _ring:
		_ring.scale = Vector3.ONE * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.004))
