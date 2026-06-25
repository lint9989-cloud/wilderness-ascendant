class_name SettlementWorkOrder
extends RefCounted

const BUILD_CAMPFIRE: String = "build_campfire"
const BUILD_CACHE: String = "build_cache"

var order_id: String = ""
var order_type: String = BUILD_CAMPFIRE
var target_position: Vector2 = Vector2.ZERO
var required_work: float = 6.0
var progress: float = 0.0

## Configures a settlement work order.
func setup(
	new_order_id: String,
	new_order_type: String,
	new_target_position: Vector2,
	new_required_work: float = 6.0
) -> void:
	order_id = new_order_id
	order_type = new_order_type
	target_position = new_target_position
	required_work = maxf(new_required_work, 0.1)
	progress = 0.0

## Adds companion work and returns whether the order is now complete.
func add_work(amount: float) -> bool:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return is_complete()

	progress = minf(required_work, progress + amount)
	return is_complete()

## Returns true after enough companion work has been applied.
func is_complete() -> bool:
	return progress >= required_work

## Returns a copyable order snapshot for HUDs and tests.
func get_snapshot() -> Dictionary[String, Variant]:
	return {
		"order_id": order_id,
		"order_type": order_type,
		"target_position": target_position,
		"required_work": required_work,
		"progress": progress,
	}
