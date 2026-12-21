extends RigidBody2D

var controller: TiltingContainer = null


func _ready() -> void:
	controller = get_parent() as TiltingContainer


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if controller != null:
		controller.apply_bucket_forces(state)
