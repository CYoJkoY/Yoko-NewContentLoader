extends "res://ui/menus/run/item_set_bar.gd"

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #
func set_required_item_sets(required_by: Dictionary, required_by_dlc_stat: Dictionary = {}) -> void:
    .set_required_item_sets(newcl_required_item_sets(required_by), required_by_dlc_stat)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func newcl_required_item_sets(required_by: Dictionary) -> Dictionary:
    var requirements: Dictionary = required_by.duplicate(true)
    for player_index in RunData.get_player_count():
        var character: CharacterData = RunData.get_player_character(player_index)
        if character == null:
            continue
        for item_set_id in ProgressData.ncl_get_required_item_sets(character):
            if !requirements.has(item_set_id):
                requirements[item_set_id] = []
            var character_name: String = tr(character.name)
            if !requirements[item_set_id].has(character_name):
                requirements[item_set_id].append(character_name)
    return requirements
