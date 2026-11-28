RTP_VARS = {
    ENABLED = CreateClientConVar("rtp_enabled", "1", true, false),
    SENS_MULTIPLIER = CreateClientConVar("rtp_camera_sens_multiplier", "1.0", true, false),
    CAM_FORWARD = CreateClientConVar("rtp_camera_forward", "50", true, false),
    CAM_RIGHT = CreateClientConVar("rtp_camera_right", "20", true, false),
    CAM_UP = CreateClientConVar("rtp_camera_up", "-10", true, false),
    CROUCH_DROP = CreateClientConVar("rtp_camera_crouch_drop", "20", true, false),
    CAM_FOV = CreateClientConVar("rtp_camera_fov", "75", true, false),
    FOV_SPEED = CreateClientConVar("rtp_camera_fov_change_speed", "2", true, false),
    ROT_SPEED = CreateClientConVar("rtp_player_rotation_speed", "5", true, false),
    AIM_ROT_SPEED = CreateClientConVar("rtp_aim_rotation_speed", "10", true, false),
    AIM_BUTTON = CreateClientConVar("rtp_player_aiming_button", "108", true, false),
    HIDE_CROSSHAIR = CreateClientConVar("rtp_crosshair_hidden_if_not_aiming", "0", true, false),
    INVERT_Y = CreateClientConVar("rtp_invert_y", "0", true, false),
    TOGGLE_AIM = CreateClientConVar("rtp_toggle_aim", "0", true, false),
    SMART_SCOPE = CreateClientConVar("rtp_smart_scope", "0", true, false, "Auto-disable in sniper scopes"),
    BLOCK_ATTACK2 = CreateClientConVar("rtp_block_attack2_on_aim", "0", true, false),
    TRANSITION_SPEED = CreateClientConVar(
        "rtp_transition_speed", "4", true, false, "0 to disable transition, >0 to set speed"
    ),
    ZOOM_FOV = CreateClientConVar("rtp_camera_zoom_fov", "15", true, false),
    DISABLE_ROT_WHEN_MOVE = CreateClientConVar("rtp_classic_movement_mode", "0", true, false),
    TRACE_CROSSHAIR = CreateClientConVar("rtp_crosshair_trace_position", "1", true, false),
    CROSSHAIR_R = CreateClientConVar("rtp_crosshair_r", "255", true, false),
    CROSSHAIR_G = CreateClientConVar("rtp_crosshair_g", "230", true, false),
    CROSSHAIR_B = CreateClientConVar("rtp_crosshair_b", "0", true, false),
    CROSSHAIR_A = CreateClientConVar("rtp_crosshair_a", "240", true, false),
    CROSSHAIR_SIZE = CreateClientConVar("rtp_crosshair_size", "3", true, false),

    -- Over-the-shoulder aiming camera
    AIM_SHOULDER = CreateClientConVar(
        "rtp_aim_shoulder_enabled", "1", true, false, "Move the camera to an over-the-shoulder offset while aiming"
    ),
    AIM_CAM_FORWARD = CreateClientConVar("rtp_aim_camera_forward", "30", true, false),
    AIM_CAM_RIGHT = CreateClientConVar(
        "rtp_aim_camera_right", "28", true, false, "Shoulder offset while aiming (mirrored by rtp_switch_shoulder)"
    ),
    AIM_CAM_UP = CreateClientConVar("rtp_aim_camera_up", "-4", true, false),
    AIM_TRANSITION_SPEED = CreateClientConVar(
        "rtp_aim_transition_speed", "5", true, false, "0 for instant shoulder switch, >0 to set speed"
    ),

    -- Classic (camera-locked) movement only while the player is moving
    CLASSIC_WHEN_MOVING = CreateClientConVar("rtp_classic_mode_when_moving", "0", true, false),

    -- Head look-at (camera direction / nearby interactables)
    HEAD_LOOK = CreateClientConVar("rtp_head_look_enabled", "1", true, false),
    HEAD_LOOK_INTERACT = CreateClientConVar("rtp_head_look_interactables", "1", true, false),
    HEAD_LOOK_RANGE = CreateClientConVar("rtp_head_look_range", "250", true, false),
    HEAD_LOOK_MAX_ANGLE = CreateClientConVar("rtp_head_look_max_angle", "40", true, false),
    HEAD_LOOK_SPEED = CreateClientConVar("rtp_head_look_speed", "6", true, false)
}

-- Convenient command for binding (bind x rtp_toggle)
concommand.Add("rtp_toggle", function()
    local current = RTP_VARS.ENABLED:GetBool()
    RunConsoleCommand("rtp_enabled", current and "0" or "1")
    surface.PlaySound("garrysmod/ui_click.wav")
end)

-- Command to switch shoulder
concommand.Add("rtp_switch_shoulder", function()
    local current = RTP_VARS.CAM_RIGHT:GetInt()
    RunConsoleCommand("rtp_camera_right", tostring(-current))
end)