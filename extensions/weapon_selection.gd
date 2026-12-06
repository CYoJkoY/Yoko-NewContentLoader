extends "res://ui/menus/run/weapon_selection.gd"

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #
func _get_unlocked_elements(player_index: int) -> Array:
    return newcl_get_unlocked_elements(player_index, ._get_unlocked_elements(player_index))

func _get_all_possible_elements(player_index: int) -> Array:
    return newcl_get_all_possible_elements(player_index, ._get_all_possible_elements(player_index))

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func newcl_get_unlocked_elements(player_index: int, elements: Array) -> Array:
    var character: CharacterData = RunData.get_player_character(player_index)
    for weapon in ItemService.ncl_get_extra_starting_weapons(character):
        if ProgressData.weapons_unlocked.has(weapon.weapon_id_hash):
            elements.append(weapon.my_id_hash)
    return elements

func newcl_get_all_possible_elements(player_index: int, elements: Array) -> Array:
    var character: CharacterData = RunData.get_player_character(player_index)
    var starting_weapons: Array = []
    var other_elements: Array = []
    for element in elements:
        if element is WeaponData:
            starting_weapons.append(element)
        else:
            other_elements.append(element)
    starting_weapons.append_array(ItemService.ncl_get_extra_starting_weapons(character))
    elements = ItemService.get_ordered_starting_weapons(starting_weapons)
    elements.append_array(other_elements)
    return elements
