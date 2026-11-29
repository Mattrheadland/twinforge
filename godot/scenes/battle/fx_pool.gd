# Keeps finished particle bursts alive between fights so the next hit reuses
# them instead of building new ones (new particle systems, textures and
# materials cost a phone tens of milliseconds right at the moment of impact).
# It hangs off the scene tree root, so it survives the web preview reloading
# the fight scene for the next loop.
class_name FxPool
extends Node3D

var free := {}

func take(key: String) -> GPUParticles3D:
	var list: Array = free.get(key, [])
	while not list.is_empty():
		var p = list.pop_back()
		if is_instance_valid(p):
			return p
	return null

func release(key: String, p: GPUParticles3D) -> void:
	if not is_instance_valid(p):
		return
	p.emitting = false
	p.visible = false
	if not free.has(key):
		free[key] = []
	free[key].append(p)
