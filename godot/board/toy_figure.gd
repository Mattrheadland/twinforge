## A game toy (the fight's rigged model, paint and idle) standing on the board, facing +Z.
## Figures.hero makes these; the board scales the holder, this node keeps the toy breathing.
extends Node3D

var fighter: Fighter

func _ready() -> void:
	_pose(0.0)

func _process(dt: float) -> void:
	_pose(dt)

func _pose(dt: float) -> void:
	if fighter == null:
		return
	fighter.pose(dt)
	fighter.rotation.y = -PI * 0.5 # the fight's toys face +X; the board wants them facing +Z
