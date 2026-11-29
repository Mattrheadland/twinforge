## Spins the evolution gear's sparks and ring.
extends Node3D
func _process(dt: float) -> void:
	var o := get_node_or_null("Orbit")
	if o:
		o.rotation.y += dt * 1.8
	var r := get_node_or_null("Ring")
	if r:
		r.scale = Vector3.ONE * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.004))
