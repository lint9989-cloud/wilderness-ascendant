class_name ResourceNodeDefinition
extends RefCounted

var id: String = ""
var material_id: String = ""
var biome_id: int = BiomeType.Id.MORTAL_VALLEY
var gather_amount: int = 1
var placement_radius: float = 36.0
var weight: float = 1.0

## Configures one ecology-spawned gatherable resource node.
func setup(
	new_id: String,
	new_material_id: String,
	new_biome_id: int,
	new_gather_amount: int,
	new_placement_radius: float,
	new_weight: float
) -> void:
	id = new_id
	material_id = new_material_id
	biome_id = new_biome_id
	gather_amount = maxi(new_gather_amount, 1)
	placement_radius = maxf(new_placement_radius, 1.0)
	weight = maxf(new_weight, 0.0)
