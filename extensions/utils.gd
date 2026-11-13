extends "res://singletons/utils.gd"

enum GearType {
    ITEM,
    WEAPON,
}

const HASH_PRIME: int = 31

# ══════════════════════════════════════════ Stat ══════════════════════════════════════════ #

func ncl_get_true_stat_name(stat: String) -> String:
    var stat_name: String = stat.to_lower()

    match stat_name:
        "": stat_name = tr("EMPTY")
        "number_of_enemies": stat_name = tr("PCT_NUMBER_OF_ENEMIES")
        "different_item": stat_name = tr("ITEM")
        _:
            stat_name = tr(stat.to_upper())

    return stat_name

func ncl_quiet_add_stat(stat_hash: int, value: int, player_index: int) -> void:
    var effects: Dictionary = RunData.get_player_effects(player_index)
    effects[stat_hash] += value
    RunData._are_player_stats_dirty[player_index] = true
    Utils.reset_stat_cache(player_index)

func ncl_quiet_set_stat(stat_hash: int, value: int, player_index: int) -> void:
    var effects: Dictionary = RunData.get_player_effects(player_index)
    effects[stat_hash] = value
    RunData._are_player_stats_dirty[player_index] = true
    Utils.reset_stat_cache(player_index)

# ══════════════════════════════════════════ Curse ══════════════════════════════════════════ #

# Options:
# - modifier_scale: float = 1.0
# - step: float = 0.01
# - process_negative: bool = true
# - is_negative: bool = false
# - min_num: float = NAN
# - max_num: float = NAN
func ncl_curse_effect_value(value: float, modifier: float, options: Dictionary = {}) -> float:
    var modifier_scale: float = options.get("modifier_scale", 1.0)
    modifier *= modifier_scale
    var step: float = options.get("step", 0.01)
    var process_negative: bool = options.get("process_negative", true)
    var is_negative: bool = options.get("is_negative", false)
    var min_num: float = options.get("min_num", NAN)
    var max_num: float = options.get("max_num", NAN)

    match is_negative or (process_negative and value < 0.0):
        true:
            value = stepify(value / (1.0 + modifier), step)
        false:
            value = stepify(value * (1.0 + modifier), step)

    if !is_nan(min_num):
        value = max(value, min_num)
    if !is_nan(max_num):
        value = min(value, max_num)

    return value

func ncl_curse_item(
    item_data: ItemParentData,
    player_index: int,
    turn_randomization_off: bool = false,
    min_modifier: float = 0.0
) -> ItemParentData:
    if !ProgressData.is_dlc_available("abyssal_terrors"):
        return item_data
    var dlc_1: DLCData = ItemService.get_dlc_data_by_id("abyssal_terrors")
    if dlc_1 == null:
        return item_data
    return dlc_1.curse_item(item_data, player_index, turn_randomization_off, min_modifier)

func ncl_curse_enemy(enemy: Enemy) -> void:
    var curse: float = Utils.sum_all_player_stats(Keys.stat_curse_hash)
    var main: Main = get_scene_node()
    var effect_behaviors: Array = main._effect_behaviors.get_children()
    for effect_behavior in effect_behaviors:
        if !(effect_behavior.has_method("_curse_enemy")):
            continue

        effect_behavior._curse_enemy(enemy, curse)
        break

# ══════════════════════════════════════════ Signed Color ══════════════════════════════════════════ #

func ncl_get_signed_col(value: float, base_value: float, reverse: bool = false) -> String:
    var colors = {
        "pos": "#" + ProgressData.settings.color_positive,
        "neg": "#" + ProgressData.settings.color_negative,
        "neutral": "white"
    }

    var comparison = sign(value - base_value)
    if comparison == 0:
        return colors["neutral"]
    if !reverse:
        return colors["pos"] if comparison > 0 else colors["neg"]
    else:
        return colors["neg"] if comparison > 0 else colors["pos"]

# ══════════════════════════════════════════ Tracking ══════════════════════════════════════════ #

func ncl_create_tracking(key: String, value: float, show_inf: bool = false) -> String:
    var color: String = Utils.SECONDARY_FONT_COLOR_HTML
    var key_text: String = tr(key)
    var str_value: String = str(value) if !show_inf else \
        "∞" if value >= 999 else str(value)
    return "[color=%s]%s[/color]" % [color, key_text.format([str_value])]

# ══════════════════════════════════════════ Scaling Stats ══════════════════════════════════════════ #

func ncl_get_scaling_stats_num(scaling_stats: Array, player_index: int) -> float:
    var dmg: float = 0.0
    for stat in scaling_stats:
        dmg += stat[1] * Utils.get_stat(stat[0], player_index)

    return dmg

func ncl_get_dmg_with_scaling_stats(
    base_damage: int,
    p_scaling_stats: Array,
    player_index: int,
    min_dmg: int = 1
) -> int:
    var scaling_stats_dmg: float = ncl_get_scaling_stats_num(p_scaling_stats, player_index)
    var dmg: float = base_damage + scaling_stats_dmg
    var final_dmg: int = int(dmg * (1.0 + Utils.get_stat(Keys.stat_percent_damage_hash, player_index) / 100.0))
    final_dmg = int(max(min_dmg, final_dmg))

    return final_dmg

func ncl_get_int_num_with_scaling_stats(
    base_num: int,
    p_scaling_stats: Array,
    player_index: int,
    min_num: int = 1
) -> int:
    var scaling_stats_num: float = ncl_get_scaling_stats_num(p_scaling_stats, player_index)
    var num: float = base_num + scaling_stats_num
    var final_num: int = int(max(min_num, num))

    return final_num

func ncl_get_float_num_with_scaling_stats(
    base_num: float,
    p_scaling_stats: Array,
    player_index: int,
    min_num: float = 1.0,
    step: float = 0.1
) -> float:
    var scaling_stats_num: float = ncl_get_scaling_stats_num(p_scaling_stats, player_index)
    var num: float = base_num + scaling_stats_num
    var final_num: float = stepify(max(min_num, num), step)

    return final_num

func ncl_get_range_with_detection(
    base_range: int,
    range_rate: float = 0.0,
    player_index: int = -1,
    detection: int = 200
) -> float:
    if range_rate == 0.0 or player_index == -1:
        return float(detection + base_range)
    return detection + base_range + Utils.get_stat(Keys.stat_range_hash, player_index) * range_rate

# Get dmg affected by % percent damage
# Options:
# - nb: int = 1
# - player_index: int = -1
# - show_initial: bool = true
func ncl_get_dmg_text_with_scaling_stats(
    base_damage: int,
    p_scaling_stats: Array,
    options: Dictionary = {}
) -> String:
    var nb: int = options.get("nb", 1)
    var player_index: int = options.get("player_index", -1)
    var show_initial: bool = options.get("show_initial", true)
    var damage: int = ncl_get_dmg_with_scaling_stats(base_damage, p_scaling_stats, player_index)

    var color: String = ncl_get_signed_col(damage, base_damage)
    var dmg_text: String = "[color=%s]%s[/color]" % [color, str(damage)]

    var text = dmg_text if nb == 1 else "%sx%s" % [dmg_text, str(nb)]

    if damage != base_damage and show_initial:
        var initial_dmg_text = str(base_damage) if nb == 1 else str(base_damage) + "x" + str(nb)
        text += " [color=%s]|%s[/color]" % [Utils.GRAY_COLOR_STR, initial_dmg_text]

    text += " (" + WeaponService.get_scaling_stats_icon_text(p_scaling_stats) + ")"

    return text

# Get int num not affected by % percent damage
# Options:
# - nb: int = 1
# - player_index: int = -1
# - show_initial: bool = true
# - min_num = 1
func ncl_get_int_num_text_with_scaling_stats(
    base_num: int,
    p_scaling_stats: Array,
    options: Dictionary = {}
) -> String:
    var nb: int = options.get("nb", 1)
    var player_index: int = options.get("player_index", -1)
    var show_initial: bool = options.get("show_initial", true)
    var min_num: int = options.get("min_num", 1)
    var num: int = ncl_get_int_num_with_scaling_stats(
        base_num,
        p_scaling_stats,
        player_index,
        min_num
    )

    var color: String = ncl_get_signed_col(num, base_num)
    var num_text: String = "[color=%s]%s[/color]" % [color, str(num)]

    var text = num_text if nb == 1 else "%sx%s" % [num_text, str(nb)]

    if num != base_num and show_initial:
        var initial_num_text = str(base_num) if nb == 1 else str(base_num) + "x" + str(nb)
        text += " [color=%s]|%s[/color]" % [Utils.GRAY_COLOR_STR, initial_num_text]

    text += " (" + WeaponService.get_scaling_stats_icon_text(p_scaling_stats) + ")"

    return text

# Get float num not affected by % percent damage
# Options:
# - nb: int = 1
# - player_index: int = -1
# - show_initial: bool = true
# - min_num = 1.0
# - step = 0.1
func ncl_get_float_num_text_with_scaling_stats(
    base_num: float,
    p_scaling_stats: Array,
    options: Dictionary = {}
) -> String:
    var nb: int = options.get("nb", 1)
    var player_index: int = options.get("player_index", -1)
    var show_initial: bool = options.get("show_initial", true)
    var min_num: float = options.get("min_num", 1.0)
    var step: float = options.get("step", 0.1)
    var num: float = ncl_get_float_num_with_scaling_stats(
        base_num,
        p_scaling_stats,
        player_index,
        min_num,
        step
    )

    var color: String = ncl_get_signed_col(num, base_num)
    var num_text: String = "[color=%s]%s[/color]" % [color, str(num)]

    var text = num_text if nb == 1 else "%sx%s" % [num_text, str(nb)]

    if num != base_num and show_initial:
        var initial_num_text = str(base_num) if nb == 1 else str(base_num) + "x" + str(nb)
        text += " [color=%s]|%s[/color]" % [Utils.GRAY_COLOR_STR, initial_num_text]

    text += " (" + WeaponService.get_scaling_stats_icon_text(p_scaling_stats) + ")"

    return text

func ncl_get_range_text_with_scaling(
    base_range: int,
    range_rate: float,
    player_index: int
) -> String:
    var total_range: int = int(Utils.get_stat(Keys.stat_range_hash, player_index) * range_rate + base_range)
    var range_scaling_text: String = Utils.get_scaling_stat_icon_text(
        Keys.stat_range_hash,
        range_rate
    )
    return "[color=%s]%s[/color] (%s)" % [ncl_get_signed_col(
        total_range,
        base_range
    ), total_range, range_scaling_text]

# ══════════════════════════════════════════ Weapon ══════════════════════════════════════════ #

func ncl_queue_free_weapon(weapon: Node2D):
    weapon._current_cooldown = Utils.LARGE_NUMBER
    weapon.disable_hitbox()
    weapon.disable_target_tracking()
    weapon.visible = false
    disable_node(weapon)
    for connection in weapon.get_incoming_connections():
        var source = connection.source
        if source != weapon and (!(source is Node) or !weapon.is_a_parent_of(source)):
            return
    weapon.queue_free()

func ncl_get_latest_weapon_data(weapon: WeaponData) -> WeaponData:
    while weapon.has_meta("ncl_replacement"):
        weapon = weapon.get_meta("ncl_replacement")
    return weapon

func _ncl_forward_weapon_tracking(value: int, weapon: WeaponData, set_value: bool) -> void:
    var latest: WeaponData = ncl_get_latest_weapon_data(weapon)
    if !RunData.get_player_weapons_ref(weapon.get_meta("ncl_player_index")).has(latest):
        return
    if set_value:
        latest.on_tracked_value_set(value)
    else:
        latest.on_tracked_value_updated(value)

func _ncl_retire_replaced_weapon(instance: Weapon, old_data: WeaponData, new_data: WeaponData, player_index: int) -> void:
    old_data.set_meta("ncl_replacement", new_data)
    old_data.set_meta("ncl_player_index", player_index)
    instance.set_meta("ncl_retired_weapon_data", old_data)
    instance.disconnect("tracked_value_updated", old_data, "on_tracked_value_updated")
    instance.disconnect("tracked_value_set", old_data, "on_tracked_value_set")
    instance.connect("tracked_value_updated", instance, "_ncl_on_retired_tracked_value_updated")
    instance.connect("tracked_value_set", instance, "_ncl_on_retired_tracked_value_set")
    ncl_queue_free_weapon(instance)

func ncl_get_replacement_weapon(weapon: WeaponData, target_weapon: WeaponData, player_index: int) -> WeaponData:
    var upgrade_source: WeaponData = weapon.duplicate()
    upgrade_source.upgrades_into = target_weapon
    return ItemService.get_combined_weapon(upgrade_source, null, player_index)

func ncl_change_weapon_within_run(
    weapon_position: int,
    new_weapon_id: int,
    player_index: int
) -> void:
    var player: Player = get_scene_node()._players[player_index]
    var old_weapon: Weapon = player.current_weapons[weapon_position]
    if old_weapon.has_meta("ncl_replacement_pending"):
        return
    old_weapon.set_meta("ncl_replacement_pending", true)
    call_deferred("_ncl_replace_weapon_within_run", player, old_weapon, new_weapon_id, player_index)

func _ncl_replace_weapon_within_run(player: Player, old_weapon: Weapon, new_weapon_id: int, player_index: int) -> void:
    if !is_instance_valid(player) or !player.is_inside_tree() or player.cleaning_up:
        return
    if !is_instance_valid(old_weapon) or old_weapon.is_queued_for_deletion():
        return
    var current_weapons: Array = player.current_weapons
    var weapon_position: int = current_weapons.find(old_weapon)
    if weapon_position == -1:
        return

    var owned_weapons: Array = RunData.get_player_weapons_ref(player_index)
    var target_weapon: WeaponData = ItemService.ncl_get_weapon_from_id(new_weapon_id)
    if !RunData.ncl_can_replace_weapon(owned_weapons[weapon_position], target_weapon, player_index):
        old_weapon.remove_meta("ncl_replacement_pending")
        return
    var old_weapon_data: WeaponData = owned_weapons[weapon_position]
    var new_weapon_data: WeaponData = ncl_get_replacement_weapon(old_weapon_data, target_weapon, player_index)
    RunData.remove_weapon_by_index(weapon_position, player_index)
    current_weapons.remove(weapon_position)

    var new_weapon: WeaponData = RunData.add_weapon(new_weapon_data, player_index)
    new_weapon.tracked_value = old_weapon_data.tracked_value
    new_weapon.tracked_value_added_this_wave = old_weapon_data.tracked_value_added_this_wave
    new_weapon.dmg_dealt_last_wave = old_weapon_data.dmg_dealt_last_wave
    owned_weapons.erase(new_weapon)
    owned_weapons.insert(weapon_position, new_weapon)
    _ncl_retire_replaced_weapon(old_weapon, old_weapon_data, new_weapon, player_index)
    player.add_weapon(new_weapon, weapon_position)
    var new_instance: Weapon = current_weapons.pop_back()
    current_weapons.insert(weapon_position, new_instance)
    player._weapons_container.update_weapons_positions(current_weapons)

func ncl_change_weapon_within_shop(
    weapon: WeaponData,
    new_weapon_id: int,
    player_index: int,
    shop: BaseShop
) -> void:
    var weapons_container_elements: Inventory = (
        shop._get_gear_container(player_index).weapons_container._elements
    )
    var weapon_position: int = RunData.get_player_weapons_ref(player_index).find(weapon)
    assert(weapon_position != -1)
    var target_weapon: WeaponData = ItemService.ncl_get_weapon_from_id(new_weapon_id)
    if !RunData.ncl_can_replace_weapon(weapon, target_weapon, player_index):
        return
    var new_weapon_data: WeaponData = ncl_get_replacement_weapon(weapon, target_weapon, player_index)
    RunData.remove_weapon_by_index(weapon_position, player_index)
    weapons_container_elements.remove_element(weapon, 1, true)

    var new_weapon: WeaponData = RunData.add_weapon(new_weapon_data, player_index)
    new_weapon.tracked_value = weapon.tracked_value
    new_weapon.tracked_value_added_this_wave = weapon.tracked_value_added_this_wave
    new_weapon.dmg_dealt_last_wave = weapon.dmg_dealt_last_wave

    shop._update_stats(player_index)
    shop._get_shop_items_container(player_index).reload_shop_items()
    weapons_container_elements.add_element(new_weapon)

    if Input.get_mouse_mode() == Input.MOUSE_MODE_HIDDEN:
        weapons_container_elements.focus_element(new_weapon)

    SoundManager.play(Utils.get_rand_element(shop.combine_sounds), 0, 0.1, true)

# ══════════════════════════════════════════ Gear ══════════════════════════════════════════ #

func ncl_judge_item_type_from_my_id(my_id: int) -> int:
    if ItemService.is_item_id(my_id):
        return GearType.ITEM
    elif ItemService.ncl_is_weapon_id(my_id):
        return GearType.WEAPON
    return -1

func ncl_get_nb_gear(gear_id: int, player_index: int) -> int:
    var gear_type: int = ncl_judge_item_type_from_my_id(gear_id)
    if gear_type == GearType.ITEM:
        return RunData.get_nb_item(gear_id, player_index)
    elif gear_type == GearType.WEAPON:
        return RunData.ncl_get_nb_weapon(gear_id, player_index)
    return 0

func ncl_add_gear_by_id(gear_id: int, player_index: int, num: int = 1) -> void:
    var gear_type: int = ncl_judge_item_type_from_my_id(gear_id)
    if gear_type == GearType.ITEM:
        var base_item_data: ItemData = ItemService.get_item_from_id(gear_id)
        for _i in range(num):
            var item_data: ItemData = ItemService.apply_item_effect_modifications(
                base_item_data,
                player_index
            )
            RunData.add_item(item_data, player_index)

    elif gear_type == GearType.WEAPON:
        var base_weapon_data: WeaponData = ItemService.ncl_get_weapon_from_id(gear_id)
        for _i in range(num):
            var weapon_data: WeaponData = ItemService.apply_item_effect_modifications(
                base_weapon_data,
                player_index
            )
            RunData.add_weapon(weapon_data, player_index)

func ncl_remove_gear_by_id(gear_id: int, player_index: int, num: int = 1) -> void:
    var gear_type: int = ncl_judge_item_type_from_my_id(gear_id)
    if gear_type == GearType.ITEM:
        var item_data: ItemData = ItemService.get_item_from_id(gear_id)
        for _i in range(num):
            RunData.remove_item(item_data, player_index, true)

    elif gear_type == GearType.WEAPON:
        var weapon_data: WeaponData = ItemService.ncl_get_weapon_from_id(gear_id)
        for _i in range(num):
            RunData.ncl_remove_weapon_by_id(weapon_data, player_index)

func ncl_get_gear_name_from_id(gear_id: int, num: int = 1) -> String:
    var gear_type: int = ncl_judge_item_type_from_my_id(gear_id)

    if gear_type == GearType.ITEM:
        var item_data: ItemData = ItemService.get_item_from_id(gear_id)
        var tier_color: String = ItemService.get_color_from_tier(item_data.tier).to_html()
        if num > 1:
            return "[color=#%s]%s x%d[/color] " % [tier_color, item_data.get_name_text(), num]
        return "[color=#%s]%s[/color]" % [tier_color, item_data.get_name_text()]

    elif gear_type == GearType.WEAPON:
        var weapon_data: WeaponData = ItemService.ncl_get_weapon_from_id(gear_id)
        var tier_color: String = ItemService.get_color_from_tier(weapon_data.tier).to_html()
        if num > 1:
            return "[color=#%s]%s x%d[/color] " % [tier_color, weapon_data.get_name_text(), num]
        return "[color=#%s]%s[/color]" % [tier_color, weapon_data.get_name_text()]

    return ""

# ══════════════════════════════════════════ Node Name ══════════════════════════════════════════ #

func ncl_get_validate_node_name(name: String) -> String:
    var result: String = name
    var first_index = result.find("@")
    var second_index = result.find("@", 1)
    if second_index == -1:
        result = result.substr(0, first_index)
    else:
        result = result.substr(1, second_index - 1)

    return result

# ══════════════════════════════════════════ Damage Args ══════════════════════════════════════════ #

func ncl_create_custom_damage_args(
    player_index: int,
    color: Color = Color.white,
    icon_hash: int = Keys.empty_hash
) -> TakeDamageArgs:
    var args: TakeDamageArgs = TakeDamageArgs.new(player_index)
    args.set_meta("custom_color", color)
    if icon_hash != Keys.empty_hash:
        args.set_meta("custom_icon", icon_hash)

    return args

# ══════════════════════════════════════════ Consumable ══════════════════════════════════════════ #

func ncl_spawn_consumable(consumable_id: int, num: int, pos: Vector2, spread: int) -> void:
    var main: Main = get_scene_node()
    for _i in range(num):
        var consumable_to_spawn: ConsumableData = ItemService.get_element(
            ItemService.consumables,
            consumable_id
        )
        var consumable: Consumable = main.get_node_from_pool(
            main._consumable_pool_id,
            main._consumables_container
        )
        if consumable == null:
            consumable = main.consumable_scene.instance()
            main._consumables_container.call_deferred("add_child", consumable)
            var _error = consumable.connect("picked_up", main, "on_consumable_picked_up")
            yield(consumable, "ready")

        consumable.already_picked_up = false
        consumable.consumable_data = consumable_to_spawn
        consumable.set_texture(consumable_to_spawn.icon)
        var dist = rand_range(50, 100 + spread)
        var push_back_destination = ZoneService.get_rand_pos_in_area(pos, dist, 0)
        consumable.drop(pos, 0, push_back_destination)
        main._consumables.push_back(consumable)

# ══════════════════════════════════════════ Hash ══════════════════════════════════════════ #

func ncl_generate_composite_hash(values: Array) -> int:
    var result: int = 1
    for value in values:
        result = result * HASH_PRIME + value

    return result
