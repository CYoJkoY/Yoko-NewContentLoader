extends "res://weapons/weapon.gd"

func _ncl_on_retired_tracked_value_updated(value: int = 1) -> void:
    Utils._ncl_forward_weapon_tracking(value, get_meta("ncl_retired_weapon_data"), false)

func _ncl_on_retired_tracked_value_set(value: int = 1) -> void:
    Utils._ncl_forward_weapon_tracking(value, get_meta("ncl_retired_weapon_data"), true)

func on_weapon_hit_something(thing_hit: Node, damage_dealt: int, hitbox: Hitbox) -> void:
    if has_meta("ncl_retired_weapon_data"):
        var data: WeaponData = Utils.ncl_get_latest_weapon_data(get_meta("ncl_retired_weapon_data"))
        weapon_pos = RunData.get_player_weapons_ref(player_index).find(data)
    .on_weapon_hit_something(thing_hit, damage_dealt, hitbox)
