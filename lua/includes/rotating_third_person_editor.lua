local PANEL_WIDTH = 350
local PANEL_HEIGHT = 770
local PANEL_TITLE = "Third Person Rotating Camera"
local ELEMENTS_HEIGHT = 30

local Editor = {}

local function BoolToInt( bool )
    if bool then
        return 1
    else
        return 0
    end
end

local function getNewElementYOffset()
    local newOffset = Editor.newElementYOffset
    Editor.newElementYOffset = newOffset + ELEMENTS_HEIGHT
    return newOffset
end

local CustomTooltip = {}
function CustomTooltip:PositionTooltip()
    if not IsValid(self.TargetPanel) then
        self:Remove()
        return
    end
    self:PerformLayout()

    local x, y = gui.MousePos()
    local w, h = self:GetSize()

    x = x + 15
    y = y + 15

    if x + w > ScrW() then x = ScrW() - w end
    if y + h > ScrH() then y = ScrH() - h end
    if x < 0 then x = 0 end
    if y < 0 then y = 0 end

    self:SetPos( x, y )
end
vgui.Register( "rtp_custom_tooltip", CustomTooltip, "DTooltip" )

local function AddHelpIcon( parent, x, y, tooltipKey )
    if not tooltipKey then return end

    local icon = parent:Add( "DImage" )
    icon:SetPos( x, y )
    icon:SetSize( 16, 16 )
    icon:SetImage( "icon16/help.png" )
    icon:SetTooltip( language.GetPhrase( tooltipKey ) )
    icon:SetTooltipPanelOverride( "rtp_custom_tooltip" )
    icon:SetMouseInputEnabled( true ) -- Required so DImage can trigger tooltips

    return icon
end

local function DrawPanel( window )
    Editor.enableToggle = RTP_VARS.ENABLED:GetBool() or false
    Editor.newElementYOffset = 0

    if Editor.PANEL ~= nil then
        Editor.PANEL:Remove()
    end

    if window == nil then
        window = vgui.Create( "DFrame" )
        window:SetSize( PANEL_WIDTH, PANEL_HEIGHT )
        window:SetTitle( PANEL_TITLE )
        window:SetVisible( true )
        window:SetDraggable( true )
        window:ShowCloseButton( true )
        window:MakePopup()
    end

    Editor.PANEL = window
    Editor.PANEL:SetPos( ScrW() - PANEL_WIDTH - 10, 40 )
end

local function DrawSheet()
    Editor.PANEL.Sheet = Editor.PANEL:Add( "DPropertySheet" )
    Editor.PANEL.Sheet:Dock( LEFT )
    Editor.PANEL.Sheet:SetSize( PANEL_WIDTH - 10, 0 )
    Editor.PANEL.Sheet:SetPos( 5, 0 )

    Editor.PANEL.Settings = Editor.PANEL.Sheet:Add( "DPanelSelect" )
    Editor.PANEL.Sheet:AddSheet( "Settings", Editor.PANEL.Settings, "icon16/cog_edit.png" )

    Editor.PANEL.AimLook = Editor.PANEL.Sheet:Add( "DPanelSelect" )
    Editor.PANEL.Sheet:AddSheet(
        language.GetPhrase( "rtp_ui_tab_aim_look" ), Editor.PANEL.AimLook, "icon16/eye.png"
    )
end

-- Selects which sheet the Draw* helpers add their elements to, and restarts the row layout
local function SetTarget( panel )
    Editor.Target = panel
    Editor.newElementYOffset = 0
end

local function UpdateEnableButton()
    if Editor.enableToggle then
        Editor.PANEL.EnableThird:SetText( language.GetPhrase( "rtp_ui_disable_btn" ) )
        Editor.PANEL.EnableThird:SetTextColor( Color( 150, 0, 0) )
    else
        Editor.PANEL.EnableThird:SetText( language.GetPhrase( "rtp_ui_enable_btn" ) )
        Editor.PANEL.EnableThird:SetTextColor( Color( 0, 150 ,0 ) )
    end
end

local function DrawEnableButton()
    Editor.PANEL.EnableThird = Editor.Target:Add( "DButton" )
    Editor.PANEL.EnableThird:SizeToContents()
    Editor.PANEL.EnableThird:SetPos( 10, getNewElementYOffset() + 3 )
    Editor.PANEL.EnableThird:SetSize( 300, 20 )

    UpdateEnableButton()
    Editor.PANEL.EnableThird.DoClick = function()
        Editor.enableToggle = not Editor.enableToggle
        RunConsoleCommand( "rtp_enabled", BoolToInt( Editor.enableToggle ) )
        UpdateEnableButton()
    end
end

local function addScratchLabel( text, offset )
    local label = Editor.Target:Add( "DLabel" )
    label:SetPos( 10, offset + 5 )
    label:SetText( text )
    label:SizeToContents()
    return label
end

local function addScratchTextEntry( value, offset )
    local textEntry = Editor.Target:Add( "DTextEntry" )
    textEntry:SetPos( 160 , offset )
    textEntry:SetValue( value )
    textEntry:SetSize( 40, 20 )
    textEntry:SetNumeric( true )
    textEntry:SetUpdateOnType( true )
    return textEntry
end

local function addNumberScratch( min, max, value, offset )
    local numberScratch = Editor.Target:Add( "DNumberScratch" )
    numberScratch:SetPos( 205, offset + 2 )
    numberScratch:SetValue( value )
    numberScratch:SetMin( min )
    numberScratch:SetMax( max )
    numberScratch:SetDecimals( 0 )
    return numberScratch
end

local function DrawCheckBox( labelKey, variable, tooltipKey )
    local yOffset = getNewElementYOffset()

    local checkBox = Editor.Target:Add( "DCheckBoxLabel" )
    checkBox:SetPos( 8, yOffset + 6 )
    checkBox:SetText( language.GetPhrase( labelKey ) )
    checkBox:SetConVar( variable )
    checkBox:SetValue( GetConVar( variable ):GetBool() )

    if tooltipKey then
        AddHelpIcon( Editor.Target, 305, yOffset + 6, tooltipKey )
        checkBox:SetTooltip( language.GetPhrase( tooltipKey ) )
        checkBox:SetTooltipPanelOverride( "rtp_custom_tooltip" )
    end

    return checkBox
end

local function DrawScratchBlock( labelKey, min, max, variable, tooltipKey )
    local yOffset = getNewElementYOffset()
    local value = GetConVar( variable ):GetInt()

    local label = addScratchLabel( language.GetPhrase( labelKey ), yOffset )
    local textEntry = addScratchTextEntry( value, yOffset )
    local numberScratch = addNumberScratch( min, max, value, yOffset )

    AddHelpIcon( Editor.Target, 305, yOffset + 4, tooltipKey )

    textEntry.OnTextChanged = function()
        local newValue = textEntry:GetValue()
        numberScratch:SetValue( newValue )
        RunConsoleCommand( variable, newValue )
    end

    numberScratch.OnValueChanged = function()
        local newValue = numberScratch:GetTextValue()
        textEntry:SetValue( newValue )
        RunConsoleCommand( variable, newValue )
    end

    return {
        label = label,
        textEntry = textEntry,
        numberScratch = numberScratch
    }
end

local function DrawDistanceSettings()
    Editor.PANEL.CamDistance = DrawScratchBlock(
        "rtp_ui_cam_distance", 0, 1000, "rtp_camera_forward", "rtp_tip_cam_distance"
    )
end

local function DrawUpSettings()
    Editor.PANEL.CamUp = DrawScratchBlock( "rtp_ui_cam_up", -50, 50, "rtp_camera_up", "rtp_tip_cam_up" )
end

local function DrawCrouchSettings()
    Editor.PANEL.CrouchDrop = DrawScratchBlock(
        "rtp_ui_crouch_drop", 0, 50, "rtp_camera_crouch_drop", "rtp_tip_crouch_drop"
    )
end

local function DrawRightSettings()
    Editor.PANEL.CamRight = DrawScratchBlock( "rtp_ui_cam_right", -100, 100, "rtp_camera_right", "rtp_tip_cam_right" )
end

local function DrawFovSettings()
    Editor.PANEL.CamFov = DrawScratchBlock( "rtp_ui_cam_fov", 30, 110, "rtp_camera_fov", "rtp_tip_cam_fov" )
end

local function DrawZoomFovSettings()
    Editor.PANEL.ZoomFov = DrawScratchBlock( "rtp_ui_zoom_fov", 0, 90, "rtp_camera_zoom_fov", "rtp_tip_zoom_fov" )
end

local function DrawSensSettings()
    Editor.PANEL.SensMult = DrawScratchBlock(
        "rtp_ui_sens_mult", 0.1, 2.0, "rtp_camera_sens_multiplier", "rtp_tip_sens_mult"
    )

    -- Override for float logic
    local currentVal = GetConVar("rtp_camera_sens_multiplier"):GetFloat()
    Editor.PANEL.SensMult.numberScratch:SetDecimals( 2 )
    Editor.PANEL.SensMult.numberScratch:SetValue( currentVal )
    Editor.PANEL.SensMult.textEntry:SetValue( currentVal )
end

local function DrawAimRotSpeedSettings()
    Editor.PANEL.AimRotSpeed = DrawScratchBlock(
        "rtp_ui_aim_rot_speed", 1, 20, "rtp_aim_rotation_speed", "rtp_tip_aim_rot_speed"
    )
end

local function DrawTransitionSpeedSettings()
    Editor.PANEL.TransitionSpeed = DrawScratchBlock(
        "rtp_ui_transition_speed", 0, 10, "rtp_transition_speed", "rtp_tip_transition_speed"
    )
end

local function DrawAimingBinder()
    local offset = getNewElementYOffset()

    local label = Editor.Target:Add( "DLabel" )
    label:SetPos( 10, offset + 5 )
    label:SetText( language.GetPhrase( "rtp_ui_aiming_btn" ) )
    label:SizeToContents()

    Editor.PANEL.AimingBinder = Editor.Target:Add( "DBinder" )
    Editor.PANEL.AimingBinder:SetPos( 160, offset + 3 )
    Editor.PANEL.AimingBinder:SetSize( 140, 20 )
    Editor.PANEL.AimingBinder:SetConVar( "rtp_player_aiming_button" )
    Editor.PANEL.AimingBinder:SetValue( GetConVar( "rtp_player_aiming_button" ):GetInt() )

    AddHelpIcon( Editor.Target, 305, offset + 5, "rtp_tip_aiming_btn" )
end


local function DrawCrosshairColorSettings()
    local yOffset = getNewElementYOffset()

    local label = Editor.Target:Add("DLabel")
    label:SetPos(10, yOffset + 5)
    label:SetText(language.GetPhrase("rtp_ui_crosshair_color"))
    label:SizeToContents()

    local colorMixer = Editor.Target:Add("DColorMixer")
    colorMixer:SetPos(160, yOffset)
    colorMixer:SetSize(140, 100)
    colorMixer:SetPalette(false)
    colorMixer:SetAlphaBar(true)
    colorMixer:SetWangs(true)

    local initR = GetConVar("rtp_crosshair_r"):GetInt()
    local initG = GetConVar("rtp_crosshair_g"):GetInt()
    local initB = GetConVar("rtp_crosshair_b"):GetInt()
    local initA = GetConVar("rtp_crosshair_a"):GetInt()
    colorMixer:SetColor(Color(initR, initG, initB, initA))

    colorMixer.ValueChanged = function(self, color)
        RunConsoleCommand("rtp_crosshair_r", tostring(color.r))
        RunConsoleCommand("rtp_crosshair_g", tostring(color.g))
        RunConsoleCommand("rtp_crosshair_b", tostring(color.b))
        RunConsoleCommand("rtp_crosshair_a", tostring(color.a))
    end

    AddHelpIcon( Editor.Target, 305, yOffset + 5, "rtp_tip_crosshair_color")

    Editor.PANEL.CrosshairColor = colorMixer
    Editor.newElementYOffset = Editor.newElementYOffset + 70
end

local function DrawCrosshairSizeSettings()
    Editor.PANEL.CrosshairSize = DrawScratchBlock(
        "rtp_ui_crosshair_size", 1, 20, "rtp_crosshair_size", "rtp_tip_crosshair_size"
    )
end

local function DrawAimLookSettings()
    SetTarget( Editor.PANEL.AimLook )

    Editor.PANEL.IsAimShoulder = DrawCheckBox(
        "rtp_ui_aim_shoulder", "rtp_aim_shoulder_enabled", "rtp_tip_aim_shoulder"
    )
    Editor.PANEL.AimCamDistance = DrawScratchBlock(
        "rtp_ui_aim_cam_distance", 0, 200, "rtp_aim_camera_forward", "rtp_tip_aim_cam_distance"
    )
    Editor.PANEL.AimCamRight = DrawScratchBlock(
        "rtp_ui_aim_cam_right", -100, 100, "rtp_aim_camera_right", "rtp_tip_aim_cam_right"
    )
    Editor.PANEL.AimCamUp = DrawScratchBlock(
        "rtp_ui_aim_cam_up", -50, 50, "rtp_aim_camera_up", "rtp_tip_aim_cam_up"
    )
    Editor.PANEL.AimTransitionSpeed = DrawScratchBlock(
        "rtp_ui_aim_transition_speed", 0, 20, "rtp_aim_transition_speed", "rtp_tip_aim_transition_speed"
    )

    Editor.PANEL.IsClassicWhenMoving = DrawCheckBox(
        "rtp_ui_classic_when_moving", "rtp_classic_mode_when_moving", "rtp_tip_classic_when_moving"
    )

    Editor.PANEL.IsHeadLook = DrawCheckBox(
        "rtp_ui_head_look", "rtp_head_look_enabled", "rtp_tip_head_look"
    )
    Editor.PANEL.IsHeadLookInteract = DrawCheckBox(
        "rtp_ui_head_look_interact", "rtp_head_look_interactables", "rtp_tip_head_look_interact"
    )
    Editor.PANEL.HeadLookRange = DrawScratchBlock(
        "rtp_ui_head_look_range", 0, 1000, "rtp_head_look_range", "rtp_tip_head_look_range"
    )
    Editor.PANEL.HeadLookMaxAngle = DrawScratchBlock(
        "rtp_ui_head_look_max_angle", 0, 90, "rtp_head_look_max_angle", "rtp_tip_head_look_max_angle"
    )
    Editor.PANEL.HeadLookSpeed = DrawScratchBlock(
        "rtp_ui_head_look_speed", 0, 20, "rtp_head_look_speed", "rtp_tip_head_look_speed"
    )
end

local function ResetScratch( block, variable, value )
    RunConsoleCommand( variable, tostring( value ) )
    if block then
        block.textEntry:SetValue( value )
        block.textEntry.OnTextChanged()
    end
end

local function ResetCheckBox( checkBox, variable, value )
    RunConsoleCommand( variable, value and "1" or "0" )
    if checkBox then
        checkBox:SetValue( value )
    end
end

local function ResetAimLookSettings()
    ResetCheckBox( Editor.PANEL.IsAimShoulder, "rtp_aim_shoulder_enabled", true )
    ResetScratch( Editor.PANEL.AimCamDistance, "rtp_aim_camera_forward", 30 )
    ResetScratch( Editor.PANEL.AimCamRight, "rtp_aim_camera_right", 28 )
    ResetScratch( Editor.PANEL.AimCamUp, "rtp_aim_camera_up", -4 )
    ResetScratch( Editor.PANEL.AimTransitionSpeed, "rtp_aim_transition_speed", 5 )

    ResetCheckBox( Editor.PANEL.IsClassicWhenMoving, "rtp_classic_mode_when_moving", false )

    ResetCheckBox( Editor.PANEL.IsHeadLook, "rtp_head_look_enabled", true )
    ResetCheckBox( Editor.PANEL.IsHeadLookInteract, "rtp_head_look_interactables", true )
    ResetScratch( Editor.PANEL.HeadLookRange, "rtp_head_look_range", 250 )
    ResetScratch( Editor.PANEL.HeadLookMaxAngle, "rtp_head_look_max_angle", 40 )
    ResetScratch( Editor.PANEL.HeadLookSpeed, "rtp_head_look_speed", 6 )
end

local function ResetSettings()
    RunConsoleCommand( "rtp_enabled", "1" )

    RunConsoleCommand( "rtp_camera_forward", "50" )
    Editor.PANEL.CamDistance.textEntry:SetValue( 50 )
    Editor.PANEL.CamDistance.textEntry.OnTextChanged()

    RunConsoleCommand( "rtp_camera_right", "20" )
    Editor.PANEL.CamRight.textEntry:SetValue( 20 )
    Editor.PANEL.CamRight.textEntry.OnTextChanged()

    RunConsoleCommand( "rtp_camera_up", "-10" )
    Editor.PANEL.CamUp.textEntry:SetValue( -10 )
    Editor.PANEL.CamUp.textEntry.OnTextChanged()

    RunConsoleCommand("rtp_camera_crouch_drop", "20")
    if Editor.PANEL.CrouchDrop then
        Editor.PANEL.CrouchDrop.textEntry:SetValue(20)
        Editor.PANEL.CrouchDrop.textEntry.OnTextChanged()
    end

    RunConsoleCommand( "rtp_camera_fov", "75" )
    Editor.PANEL.CamFov.textEntry:SetValue( 75 )
    Editor.PANEL.CamFov.textEntry.OnTextChanged()

    RunConsoleCommand( "rtp_camera_zoom_fov", "15" )
    if Editor.PANEL.ZoomFov then
        Editor.PANEL.ZoomFov.textEntry:SetValue( 15 )
        Editor.PANEL.ZoomFov.textEntry.OnTextChanged()
    end

    RunConsoleCommand( "rtp_camera_sens_multiplier", "1" )
    if Editor.PANEL.SensMult then
        Editor.PANEL.SensMult.textEntry:SetValue( 1 )
        Editor.PANEL.SensMult.numberScratch:SetValue( 1 )
    end

    RunConsoleCommand( "rtp_camera_fov_change_speed", "2" )
    RunConsoleCommand( "rtp_player_rotation_speed", "5" )

    RunConsoleCommand( "rtp_aim_rotation_speed", "10" )
    if Editor.PANEL.AimRotSpeed then
        Editor.PANEL.AimRotSpeed.textEntry:SetValue( 10 )
        Editor.PANEL.AimRotSpeed.textEntry.OnTextChanged()
    end

    RunConsoleCommand( "rtp_transition_speed", "4" )
    if Editor.PANEL.TransitionSpeed then
        Editor.PANEL.TransitionSpeed.textEntry:SetValue( 4 )
        Editor.PANEL.TransitionSpeed.textEntry.OnTextChanged()
    end

    RunConsoleCommand( "rtp_player_aiming_button", "108" )
    Editor.PANEL.AimingBinder:SetValue( 108 )

    RunConsoleCommand( "rtp_crosshair_hidden_if_not_aiming", "0" )
    Editor.PANEL.IsCrosshairHiddenIfNotAiming:SetValue( false )

    RunConsoleCommand( "rtp_crosshair_trace_position", "1" )
    if Editor.PANEL.IsTraceCrosshairPosition then
        Editor.PANEL.IsTraceCrosshairPosition:SetValue( true )
    end

    RunConsoleCommand("rtp_crosshair_r", "255")
    RunConsoleCommand("rtp_crosshair_g", "230")
    RunConsoleCommand("rtp_crosshair_b", "0")
    RunConsoleCommand("rtp_crosshair_a", "240")
    if Editor.PANEL.CrosshairColor then
        Editor.PANEL.CrosshairColor:SetColor(Color(255, 230, 0, 240))
    end

    RunConsoleCommand("rtp_crosshair_size", "3")
    if Editor.PANEL.CrosshairSize then
        Editor.PANEL.CrosshairSize.textEntry:SetValue(3)
        Editor.PANEL.CrosshairSize.textEntry.OnTextChanged()
    end

    -- New variables
    RunConsoleCommand( "rtp_toggle_aim", "0" )
    Editor.PANEL.IsToggleAim:SetValue( false )

    RunConsoleCommand( "rtp_smart_scope", "0" )
    Editor.PANEL.IsSmartScope:SetValue( false )

    RunConsoleCommand( "rtp_block_attack2_on_aim", "0" )
    Editor.PANEL.IsBlockAttack2:SetValue( false )

    RunConsoleCommand( "rtp_invert_y", "0" )
    Editor.PANEL.IsInvertY:SetValue( false )

    RunConsoleCommand( "rtp_classic_movement_mode", "0" )
    if Editor.PANEL.IsDisableRotWhenMove then
        Editor.PANEL.IsDisableRotWhenMove:SetValue( false )
    end

    ResetAimLookSettings()
end

local function DrawResetButton()
    local resetButton = Editor.Target:Add( "DButton" )
    resetButton:SizeToContents()

    resetButton:SetPos( 10, getNewElementYOffset() + 3 )
    resetButton:SetSize( 300, 20 )

    resetButton:SetText( language.GetPhrase( "rtp_ui_reset_btn" ) )
    resetButton:SetTextColor( Color( 150, 0, 0) )

    resetButton.DoClick = function()
        ResetSettings()
    end
end


local function DrawCheckboxes()
    Editor.PANEL.IsCrosshairHiddenIfNotAiming = DrawCheckBox(
        "rtp_ui_hide_crosshair", "rtp_crosshair_hidden_if_not_aiming", "rtp_tip_hide_crosshair"
    )
    Editor.PANEL.IsTraceCrosshairPosition = DrawCheckBox(
        "rtp_ui_trace_crosshair", "rtp_crosshair_trace_position", "rtp_tip_trace_crosshair"
    )
    Editor.PANEL.IsToggleAim = DrawCheckBox(
        "rtp_ui_toggle_aim", "rtp_toggle_aim", "rtp_tip_toggle_aim"
    )
    Editor.PANEL.IsSmartScope = DrawCheckBox(
        "rtp_ui_smart_scope", "rtp_smart_scope", "rtp_tip_smart_scope"
    )
    Editor.PANEL.IsBlockAttack2 = DrawCheckBox(
        "rtp_ui_block_attack2", "rtp_block_attack2_on_aim", "rtp_tip_block_attack2"
    )
    Editor.PANEL.IsInvertY = DrawCheckBox(
        "rtp_ui_invert_y", "rtp_invert_y", "rtp_tip_invert_y"
    )
    Editor.PANEL.IsDisableRotWhenMove = DrawCheckBox(
        "rtp_ui_classic_mode", "rtp_classic_movement_mode", "rtp_tip_classic_mode"
    )
end

local function DrawEditor( window )
    DrawPanel( window )
    DrawSheet()
    SetTarget( Editor.PANEL.Settings )

    DrawEnableButton()
    DrawDistanceSettings()
    DrawUpSettings()
    DrawCrouchSettings()
    DrawRightSettings()
    DrawFovSettings()
    DrawZoomFovSettings()
    DrawSensSettings()
    DrawAimRotSpeedSettings()
    DrawTransitionSpeedSettings()
    DrawAimingBinder()
    DrawCrosshairSizeSettings()
    DrawCrosshairColorSettings()
    DrawCheckboxes()
    DrawResetButton()

    DrawAimLookSettings()
    DrawResetButton()
end

list.Set( "DesktopWindows", "RotatingThirdPerson", {
    title = PANEL_TITLE,
    icon = "icon64/rotating_third_person.png",
    width = PANEL_WIDTH,
    height = PANEL_HEIGHT,
    onewindow = true,
    init = function( icon, window )
        DrawEditor( window )
    end
} )
