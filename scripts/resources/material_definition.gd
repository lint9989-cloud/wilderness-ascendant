class_name MaterialDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var category: String = ""
var max_stack: int = 99

## Configures one material definition used by inventory, recipes, and resource nodes.
func setup(new_id: String, new_display_name: String, new_category: String, new_max_stack: int = 99) -> void:
	id = new_id
	display_name = new_display_name
	category = new_category
	max_stack = maxi(new_max_stack, 1)
