extends Node

const MYMODNAME_MOD_DIR := "Yoko-NewContentLoader/"

var dir: String = ""
var ext_dir: String = ""
var _editor_main_script: Script

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #
func _init():
    if OS.has_feature("editor"):
        # Retain Main so extension loading can reuse its parsed dependencies.
        _editor_main_script = load("res://main.gd")
    dir = ModLoaderMod.get_unpacked_dir() + MYMODNAME_MOD_DIR
    ext_dir = dir + "extensions/"

    # Add extensions
    newcl_install_script_extensions()

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func newcl_install_script_extensions() -> void:
    var extensions: Array = [

        "progress_data.gd",
        "progress_data_loader_v3.gd",
        "run_data.gd",
        "utils.gd",
        "weapon.gd",
        "main.gd",
        "weapon_service.gd", # Temporary workaround, will remove once the official fix is in place.
        "floating_text_manager.gd",
        "item_service.gd",
        "item_set_bar.gd",
        "music_manager.gd",
        "wave_manager.gd",
        "zone_service.gd",
        "character_selection.gd",
        "character_selection_inventory.gd",
        "weapon_selection.gd",
        "synergy_container.gd",

    ]

    for path in extensions:
        var extension_path = ext_dir.plus_file(path)
        ModLoaderMod.install_script_extension(extension_path)
