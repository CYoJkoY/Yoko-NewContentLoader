extends "res://singletons/item_service.gd"

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #
func get_stat(stat_hash: int) -> StatData:
    var stat: StatData =.get_stat(stat_hash)
    if stat != null:
        return stat
    for content in ProgressData.ncl_get_registered_contents():
        for content_stat in content.stats:
            if content_stat.stat_hash == stat_hash:
                return content_stat

    return null

func get_consumable_to_drop(unit: Unit, item_chance: float) -> ConsumableData:
    var consumable: ConsumableData =.get_consumable_to_drop(unit, item_chance)
    for content in ProgressData.ncl_get_registered_contents():
        consumable = content.ncl_update_consumable_to_get(consumable)

    return consumable

func init_unlocked_pool() -> void:
    .init_unlocked_pool()
    newcl_init_unlocked_pool()

func update_pools(pool: Array, backup_pool: Array, player_index: int, item_tier: int, type: int) -> void:
    .update_pools(pool, backup_pool, player_index, item_tier, type)
    if type == TierData.ITEMS and ProgressData.is_evolution_active():
        newcl_update_pools(pool, backup_pool, player_index, item_tier)

func get_disabled_required_update(character: CharacterData) -> UpdateData:
    var disabled_update: UpdateData =.get_disabled_required_update(character)
    if disabled_update != null:
        return disabled_update
    return newcl_get_disabled_required_update(character)

func get_ordered_starting_weapons(starting_weapons: Array) -> Array:
    return ncl_filter_active_content_resources(.get_ordered_starting_weapons(starting_weapons))

func get_ordered_starting_items(starting_items: Array) -> Array:
    return ncl_filter_active_content_resources(.get_ordered_starting_items(starting_items))

func invalidate_items_cache() -> void:
    .invalidate_items_cache()
    _item_id_lookup = {}

func invalidate_weapons_cache() -> void:
    .invalidate_weapons_cache()
    _weapon_id_lookup = {}
    _base_weapon_lookup = {}

func get_update_data_from_item(item_data: ItemParentData) -> UpdateData:
    var update: UpdateData =.get_update_data_from_item(item_data)
    return update if update != null else ncl_get_evolution_item_update(item_data, false)

func get_update_data_by_item_id(item_data: ItemParentData) -> UpdateData:
    var update: UpdateData =.get_update_data_by_item_id(item_data)
    return update if update != null else ncl_get_evolution_item_update(item_data, true)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func newcl_init_unlocked_pool() -> void:
    for tier_data in _tiers_data:
        for pool in [TierData.ALL_ITEMS, TierData.ITEMS, TierData.WEAPONS, TierData.CONSUMABLES, TierData.UPGRADES]:
            tier_data[pool] = ncl_filter_active_content_resources(tier_data[pool])

func newcl_update_pools(pool: Array, backup_pool: Array, player_index: int, item_tier: int) -> void:
    var evolution: float = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
    if abs(evolution) <= EVOLUTION_CAMP_LOCK_THRESHOLD:
        return
    var dual: bool = RunData.is_dual_evolution(player_index)
    for content in ProgressData.ncl_get_registered_contents():
        if !ProgressData.has_item_set(content.my_id):
            continue
        var item_set = get_item_set_from_id(content.my_id)
        if !(item_set is PrimalDreadItemSetData):
            continue
        var items: Array = []
        if evolution > EVOLUTION_CAMP_LOCK_THRESHOLD:
            items.append_array(item_set.meca_items)
        if evolution < -EVOLUTION_CAMP_LOCK_THRESHOLD or (dual and evolution > EVOLUTION_CAMP_LOCK_THRESHOLD):
            items.append_array(item_set.mutant_items)
        items.append_array(item_set.evolution_items)
        for item in items:
            if item.tier == item_tier and ProgressData.items_unlocked.has(item.my_id_hash):
                pool.append(item.duplicate())
                backup_pool.append(item.duplicate())

func newcl_get_disabled_required_update(character: CharacterData) -> UpdateData:
    var disabled_id: String = ProgressData.ncl_get_disabled_item_set(character)
    if disabled_id != "":
        for update_data in update_data_list:
            if update_data != null and update_data.id == disabled_id:
                return update_data
    return null

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #
func ncl_get_evolution_item_update(item_data: ItemParentData, by_id: bool) -> UpdateData:
    if !(item_data is ItemData):
        return null
    for update in update_data_list:
        if update == null:
            continue
        var item_set = update.item_set
        if !(item_set is PrimalDreadItemSetData):
            continue
        for item in item_set.meca_items + item_set.mutant_items + item_set.evolution_items:
            if (!by_id and item == item_data) or (by_id and item.my_id_hash == item_data.my_id_hash):
                return update
    return null

func ncl_get_extra_starting_weapons(character: CharacterData) -> Array:
    var extra_weapons: Array = []
    if character == null:
        return extra_weapons
    var seen_ids: Dictionary = {}
    for weapon in character.starting_weapons:
        seen_ids[weapon.my_id] = true
    for content in ProgressData.ncl_get_registered_contents():
        if !ProgressData.has_item_set(content.my_id):
            continue
        var weapon_ids = content.extra_starting_weapons.get(character.my_id, [])
        if !(weapon_ids is Array):
            continue
        for weapon_id in weapon_ids:
            if !(weapon_id is String) or seen_ids.has(weapon_id):
                continue
            if weapon_id == "":
                continue
            var weapon: WeaponData = get_element_safe(get_weapons(), weapon_id) as WeaponData
            if weapon == null:
                continue
            seen_ids[weapon_id] = true
            extra_weapons.append(weapon)
    return get_ordered_starting_weapons(extra_weapons)

func ncl_filter_active_content_resources(resources: Array) -> Array:
    var active_resources: Array = []
    for resource in resources:
        if ProgressData.ncl_get_disabled_item_set(resource) == "":
            active_resources.append(resource)
    return active_resources

func ncl_is_weapon_id(weapon_my_id: int) -> bool:
    return get_base_weapon(weapon_my_id) != null

func ncl_get_weapon_from_id(weapon_my_id: int) -> WeaponData:
    var weapon: WeaponData = get_base_weapon(weapon_my_id)
    assert(weapon != null, "weapon_my_id not found in weapons")
    return weapon

func ncl_rebuild_weapon_my_id_lookup() -> void:
    _base_weapon_lookup = {}
