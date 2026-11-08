extends "res://singletons/progress_data_loader_v3.gd"

func _init(save_dir: String = "", current_profile_id: int = 0).(save_dir, current_profile_id) -> void:
    pass

func deserialize_run_state(state: Dictionary) -> Dictionary:
    if !ProgressData.ncl_check_content_valid_for_run_state(state):
        var invalid_state: Dictionary = state.duplicate()
        invalid_state.has_run_state = false
        return invalid_state
    return.deserialize_run_state(state)
