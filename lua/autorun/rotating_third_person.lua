if SERVER then
    AddCSLuaFile("includes/rotating_third_person_config.lua")
    AddCSLuaFile("includes/rotating_third_person_editor.lua")
    return -- Server doesn't need to do anything else
end

include("includes/rotating_third_person_config.lua")
include("includes/rotating_third_person_editor.lua")

-- State encapsulation
RTP = RTP or {}
RTP.State = RTP.State or {
    CameraOrigin = Vector(0,0,0),
    CameraAngles = Angle(0,0,0),
    PlayerAngles = Angle(0,0,0),
    CameraFOV = 75,
    IsAiming = false,
    AimToggleState = false,
    AimLastPressed = false,
    Initialized = false,
    TransitionProgress = 1,
    AimBlend = 0,            -- 0 = regular camera offset, 1 = over-the-shoulder aim offset
    IsMoving = false,
    HeadLookYaw = 0,         -- Smoothed head yaw relative to the body (degrees)
    HeadLookPitch = 0,       -- Smoothed eye pitch used while moving (degrees)
    LookEntity = nil,        -- Interactable the character is currently glancing at
    NextLookScan = 0,
    HeadManipActive = false
}

-- Smoothstep easing used for the shoulder transition so it starts and ends softly
function RTP.EaseInOut(t)
    t = math.Clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

-- Converts a camera-relative movement input into the player's local movement axes.
-- moveDir is (forward, left, 0) relative to the camera, bodyYaw is the yaw we send in the usercmd.
function RTP.ApplyCameraRelativeMove(cmd, moveDir, camYaw, bodyYaw)
    local targetYaw = math.NormalizeAngle(camYaw + moveDir:Angle().yaw)
    local speed = moveDir:Length2D()
    local diffYaw = math.rad(targetYaw - bodyYaw)

    cmd:SetForwardMove(math.cos(diffYaw) * speed)
    cmd:SetSideMove(-math.sin(diffYaw) * speed)

    return targetYaw
end

local function InitState(ply)
    if not IsValid(ply) then return end
    RTP.State.CameraOrigin = ply:EyePos()
    RTP.State.CameraAngles = ply:EyeAngles()
    RTP.State.PlayerAngles = ply:EyeAngles()
    RTP.State.CameraFOV = RTP_VARS.CAM_FOV:GetInt()
    RTP.State.Initialized = true
end

local function IsAddonActive(ply)
    if not RTP_VARS.ENABLED:GetBool() then return false end
    if not IsValid(ply) or not ply:Alive() or ply:InVehicle() then return false end

    -- Hybrid Mode: Switch to first person while aiming
    if RTP_VARS.SMART_SCOPE:GetBool() and RTP.State.IsAiming then return false end

    return true
end

local function UpdateAimState()
    local btn = RTP_VARS.AIM_BUTTON:GetInt()
    local isDown = input.IsButtonDown(btn)

    if RTP_VARS.TOGGLE_AIM:GetBool() then
        if isDown and not RTP.State.AimLastPressed then
            RTP.State.AimToggleState = not RTP.State.AimToggleState
        end
        RTP.State.AimLastPressed = isDown
        RTP.State.IsAiming = RTP.State.AimToggleState
    else
        RTP.State.IsAiming = isDown
    end
end

-- Cache ConVars (retrieving yaw and pitch, but excluding sens)
local cv_yaw = GetConVar("m_yaw")
local cv_pitch = GetConVar("m_pitch")
local cv_fov_desired = GetConVar("fov_desired")

-- Handle mouse movement input
hook.Add("InputMouseApply", "RTP.InputMouseApply", function(cmd, x, y, ang)
    local ply = LocalPlayer()
    if not RTP.State.Initialized then InitState(ply) return true end

    -- Always update aiming state, even if we are temporarily in first person
    if RTP_VARS.ENABLED:GetBool() and IsValid(ply) and ply:Alive() and not ply:InVehicle() then
        UpdateAimState()
    end

    if not IsAddonActive(ply) then return end

    local multiplier = RTP_VARS.SENS_MULTIPLIER:GetFloat()
    local invert = RTP_VARS.INVERT_Y:GetBool() and -1 or 1

    -- Adjust sensitivity based on zoom level (FOV)
    local defaultFOV = cv_fov_desired and cv_fov_desired:GetFloat() or 90
    local fovScale = RTP.State.CameraFOV / defaultFOV

    -- Extract base engine multipliers for mouse
    local m_yaw = cv_yaw and cv_yaw:GetFloat() or 0.022
    local m_pitch = cv_pitch and cv_pitch:GetFloat() or 0.022

    -- WARNING: 'x' and 'y' variables are ALREADY multiplied by the player's 'sensitivity' by the engine!
    -- Therefore, we only multiply them by m_yaw/m_pitch, FOV scale, and our custom multiplier
    local deltaX = x * m_yaw * fovScale * multiplier
    local deltaY = y * m_pitch * fovScale * multiplier * invert

    -- Apply rotation (subtract deltaX to invert horizontal to match engine direction)
    RTP.State.CameraAngles.yaw = math.NormalizeAngle(RTP.State.CameraAngles.yaw - deltaX)
    RTP.State.CameraAngles.pitch = math.Clamp(RTP.State.CameraAngles.pitch + deltaY, -89, 89)

    cmd:SetViewAngles(RTP.State.PlayerAngles)
    return true
end)

-- Create correct movement vectors for multiplayer
hook.Add("CreateMove", "RTP.CreateMove", function(cmd)
    local ply = LocalPlayer()

    if CLIENT and RTP.State.Initialized then
        -- Get the key name from our mod's settings (e.g. "MOUSE2" or "X")
        local aimBtn = RTP_VARS.AIM_BUTTON:GetInt()
        local aimKeyName = input.GetKeyName(aimBtn)

        -- Get the key bound to secondary attack (+attack2) in GMod (e.g. "mouse2")
        local attack2Bind = input.LookupBinding("+attack2")

        -- Compare them. string.lower is needed because functions might return different cases
        local isSameKey = false
        if aimKeyName and attack2Bind then
            isSameKey = (string.lower(aimKeyName) == string.lower(attack2Bind))
        end

        -- If it's the same key and the player is physically pressing the zoom button right now - block IN_ATTACK2
        -- We check input.IsButtonDown instead of RTP.State.IsAiming
        -- to correctly block toggle-off clicks in Toggle Aim mode
        if RTP_VARS.BLOCK_ATTACK2:GetBool() and isSameKey and
           input.IsButtonDown(aimBtn) and cmd:KeyDown(IN_ATTACK2) then
            cmd:RemoveKey(IN_ATTACK2)
        end
    end

    if not IsAddonActive(ply) or not RTP.State.Initialized then return end

    -- Important: Invert SideMove. In GMod +SideMove is right,
    -- but for the Angle() method a positive Y is left.
    local moveDir = Vector(cmd:GetForwardMove(), -cmd:GetSideMove(), 0)
    local isMoving = moveDir:Length2D() > 0
    RTP.State.IsMoving = isMoving

    if RTP.State.IsAiming then
        local aimRotSpeed = RTP_VARS.AIM_ROT_SPEED:GetInt()

        -- Smooth rotation if setting is enabled.
        -- aimRotSpeed (1 to 20) acts as tracking speed. Multiply by 0.75 to ensure 20 isn't too sharp.
        -- When the camera sits on the shoulder, aim at the point under the screen center (AimTargetAngles)
        -- instead of parallel to the camera, so shots converge on the crosshair.
        local fraction = math.Clamp(FrameTime() * aimRotSpeed * 0.75, 0.01, 0.99)
        local aimAngles = RTP.State.AimTargetAngles or RTP.State.CameraAngles
        RTP.State.PlayerAngles = LerpAngle(fraction, RTP.State.PlayerAngles, aimAngles)
        -- Keep the head look pitch in sync so it eases out from the aim pitch afterwards
        RTP.State.HeadLookPitch = math.NormalizeAngle(RTP.State.PlayerAngles.pitch)

        cmd:SetViewAngles(RTP.State.PlayerAngles)
        return
    end

    -- Classic Mode Override: When classic movement is enabled, the player model
    -- should always aim exactly where the camera is looking.
    -- "Classic while moving" applies the same lock only while movement keys are held,
    -- leaving the camera free to orbit around an idle character.
    local classicAlways = RTP_VARS.DISABLE_ROT_WHEN_MOVE:GetBool()
    local classicMoving = RTP_VARS.CLASSIC_WHEN_MOVING:GetBool() and isMoving

    if classicAlways or classicMoving then
        local rotSpeed = RTP_VARS.ROT_SPEED:GetInt()
        RTP.State.PlayerAngles.yaw = math.ApproachAngle(
            RTP.State.PlayerAngles.yaw, RTP.State.CameraAngles.yaw, rotSpeed
        )
        RTP.State.PlayerAngles.pitch = RTP.State.CameraAngles.pitch
        RTP.State.HeadLookPitch = math.NormalizeAngle(RTP.State.CameraAngles.pitch)

        if classicMoving and not classicAlways then
            -- The body may still be turning towards the camera after standing idle,
            -- so keep movement camera-relative until it catches up.
            cmd:SetViewAngles(RTP.State.PlayerAngles)
            RTP.ApplyCameraRelativeMove(cmd, moveDir, RTP.State.CameraAngles.yaw, RTP.State.PlayerAngles.yaw)
        end

        -- Movement works normally without manual overrides in classic mode
        return
    end

    -- Eye pitch follows the head look-at target (fades back to level when idle)
    if RTP_VARS.HEAD_LOOK:GetBool() then
        RTP.State.PlayerAngles.pitch = RTP.State.HeadLookPitch
    end

    if isMoving then
        -- Calculate target movement angle relative to the camera
        local moveAng = moveDir:Angle()
        local targetYaw = math.NormalizeAngle(RTP.State.CameraAngles.yaw + moveAng.yaw)

        -- Smoothly rotate the player model
        local rotSpeed = RTP_VARS.ROT_SPEED:GetInt()
        RTP.State.PlayerAngles.yaw = math.ApproachAngle(RTP.State.PlayerAngles.yaw, targetYaw, rotSpeed)

        -- Convert desired movement from world coordinates
        -- to local coordinates of the current model rotation.
        cmd:SetViewAngles(RTP.State.PlayerAngles)
        RTP.ApplyCameraRelativeMove(cmd, moveDir, RTP.State.CameraAngles.yaw, RTP.State.PlayerAngles.yaw)
    end
end)

-- Calculate camera position
hook.Add("CalcView", "RTP.CalcView", function(ply, origin, angles, fov)
    if not RTP.State.Initialized then InitState(ply) end

    -- 1. Determine target state (1 = third person, 0 = first person)
    local isActive = IsAddonActive(ply)
    local targetProgress = isActive and 1 or 0
    local transSpeed = RTP_VARS.TRANSITION_SPEED:GetFloat()
    local doSmooth = transSpeed > 0

    if not isActive and RTP.State.TransitionProgress == 0 then
        RTP.State.CameraAngles = Angle(angles.pitch, angles.yaw, angles.roll)
        RTP.State.PlayerAngles = Angle(angles.pitch, angles.yaw, angles.roll)
    end

    -- 2. Calculate transition progress
    if doSmooth then
        RTP.State.TransitionProgress = math.Approach(
            RTP.State.TransitionProgress, targetProgress, FrameTime() * transSpeed
        )
    else
        RTP.State.TransitionProgress = targetProgress
    end

    -- 3. If we are completely in first person, yield control to engine
    if RTP.State.TransitionProgress == 0 then
        return
    end

    -- Over-the-shoulder aim blend (0 = regular offset, 1 = aim offset)
    local aimTarget = (RTP.State.IsAiming and RTP_VARS.AIM_SHOULDER:GetBool()) and 1 or 0
    local aimSpeed = RTP_VARS.AIM_TRANSITION_SPEED:GetFloat()
    if aimSpeed > 0 then
        RTP.State.AimBlend = math.Approach(RTP.State.AimBlend or 0, aimTarget, FrameTime() * aimSpeed)
    else
        RTP.State.AimBlend = aimTarget
    end
    local aimBlend = RTP.EaseInOut(RTP.State.AimBlend)

    local baseRight = RTP_VARS.CAM_RIGHT:GetInt()

    -- Shoulder side (+1 right, -1 left). Smoothed so rtp_switch_shoulder glides instead of snapping.
    local targetSide = baseRight < 0 and -1 or 1
    RTP.State.ShoulderSide = RTP.State.ShoulderSide or targetSide
    RTP.State.ShoulderSide = math.Approach(RTP.State.ShoulderSide, targetSide, FrameTime() * 6)
    local side = RTP.State.ShoulderSide

    local camFwd = Lerp(aimBlend, RTP_VARS.CAM_FORWARD:GetInt(), RTP_VARS.AIM_CAM_FORWARD:GetInt())
    local camRight = Lerp(aimBlend, math.abs(baseRight), RTP_VARS.AIM_CAM_RIGHT:GetInt()) * side

    local targetCamUp = RTP_VARS.CAM_UP:GetInt()
    if ply:Crouching() then
        -- Subtract the positive drop value so the camera moves down relative to standing
        targetCamUp = targetCamUp - RTP_VARS.CROUCH_DROP:GetInt()
    end

    RTP.State.CurrentCamUp = RTP.State.CurrentCamUp or targetCamUp
    RTP.State.CurrentCamUp = Lerp(FrameTime() * 10, RTP.State.CurrentCamUp, targetCamUp)
    local camUp = RTP.State.CurrentCamUp + aimBlend * (RTP_VARS.AIM_CAM_UP:GetInt() - RTP_VARS.CAM_UP:GetInt())

    -- Calculate base origin for the camera endpos, holding it at standing height.
    -- This counteracts the built-in engine crouch drop, moving all vertical drop logic
    -- strictly into our camUp lerping system.
    local viewZDiff = ply:GetViewOffset().z - ply:GetCurrentViewOffset().z
    local cameraBaseOrigin = origin + Vector(0, 0, viewZDiff)

    -- Trace from true player eyes (origin) to the desired camera spot
    -- to prevent starting the trace inside a ceiling on low ceiling maps.
    local tr = util.TraceHull({
        start = origin,
        endpos = cameraBaseOrigin - (RTP.State.CameraAngles:Forward() * camFwd)
            + (RTP.State.CameraAngles:Right() * camRight)
            + (RTP.State.CameraAngles:Up() * camUp),
        filter = ply,
        mins = Vector(-4, -4, -4),
        maxs = Vector(4, 4, 4),
        mask = MASK_SOLID_BRUSHONLY -- Ignore entities and weapons
    })

    RTP.State.CameraOrigin = tr.HitPos

    -- Aim convergence: find what the screen center is pointing at, so the character
    -- aims from its own shoulder at that spot rather than parallel to the offset camera.
    if RTP.State.IsAiming then
        local camFwdDir = RTP.State.CameraAngles:Forward()
        local aimTr = util.TraceLine({
            start = RTP.State.CameraOrigin,
            endpos = RTP.State.CameraOrigin + camFwdDir * 16384,
            filter = ply,
            mask = MASK_SHOT
        })
        local shootPos = ply:GetShootPos()
        local toTarget = aimTr.HitPos - shootPos

        -- Ignore targets that are too close or behind the shoulder; fall back to the camera angles
        if toTarget:Length() > 48 and toTarget:Dot(camFwdDir) > 0 then
            RTP.State.AimTargetAngles = toTarget:Angle()
        else
            RTP.State.AimTargetAngles = Angle(RTP.State.CameraAngles)
        end
    else
        RTP.State.AimTargetAngles = nil
    end

    -- 4. POSITION INTERPOLATION (Smooth camera flight)
    -- origin is the first-person eye position
    local finalOrigin = LerpVector(RTP.State.TransitionProgress, origin, RTP.State.CameraOrigin)

    -- Dynamic FOV
    local targetFOV = RTP_VARS.CAM_FOV:GetInt() - (RTP.State.IsAiming and RTP_VARS.ZOOM_FOV:GetInt() or 0)
    RTP.State.CameraFOV = Lerp(FrameTime() * RTP_VARS.FOV_SPEED:GetInt() * 5, RTP.State.CameraFOV, targetFOV)

    -- Smoothly return FOV to standard when transitioning to first person
    local defaultFOV = ply:GetFOV() or 90
    local finalFOV = Lerp(RTP.State.TransitionProgress, defaultFOV, RTP.State.CameraFOV)

    local finalAngles = RTP.State.CameraAngles
    if not isActive then
        finalAngles = LerpAngle(RTP.State.TransitionProgress, angles, RTP.State.CameraAngles)
    end

    return {
        origin = finalOrigin,
        angles = finalAngles,
        fov = finalFOV,
        drawviewer = true
    }
end)

-- ============================================================================
-- Head look-at
-- While moving, the character glances towards where the camera is looking, or at a
-- nearby interactable (buttons, doors, NPCs, players, pickups) inside the camera's view.
-- Yaw is applied as a client-side head bone rotation, pitch through the eye angles.
-- ============================================================================

local HEAD_BONE = "ValveBiped.Bip01_Head1"
local LOOK_SCAN_INTERVAL = 0.15 -- Seconds between interactable scans
local LOOK_CONE_DOT = 0.5       -- Interactables must be within ~60 degrees of the camera direction
local LOOK_BACK_LIMIT = 120     -- Don't twist the head towards targets further behind than this
local LOOK_PITCH_SCALE = 0.5    -- Only partially follow vertical look direction ("slight" look)

-- Classes considered interactable (in addition to NPCs, NextBots, players and dropped weapons)
RTP.LookClasses = RTP.LookClasses or {
    func_button = true,
    func_rot_button = true,
    momentary_rot_button = true,
    gmod_button = true,
    gmod_wire_button = true,
    func_door = true,
    func_door_rotating = true,
    prop_door_rotating = true,
    item_healthcharger = true,
    item_suitcharger = true
}

-- Returns true if the entity is something the character should glance at.
-- Other addons can override the decision with: hook.Add("RTP_ShouldLookAt", id, function(ply, ent) ... end)
function RTP.IsLookInteractable(ply, ent)
    if not IsValid(ent) or ent == ply then return false end

    local override = hook.Run("RTP_ShouldLookAt", ply, ent)
    if override ~= nil then return override end

    if ent:GetNoDraw() then return false end
    if ent:IsPlayer() then return ent:Alive() end
    if ent:IsNPC() or ent:IsNextBot() then return true end
    if ent:IsWeapon() then return not IsValid(ent:GetOwner()) end

    local class = ent:GetClass()
    if RTP.LookClasses[class] then return true end

    -- Pickups such as item_healthkit, item_battery, item_ammo_*
    return string.sub(class, 1, 5) == "item_"
end

function RTP.GetLookPos(ent)
    if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
        return ent:EyePos()
    end
    return ent:WorldSpaceCenter()
end

-- Picks the best visible interactable around the player, favouring close
-- targets near the center of the camera view.
function RTP.FindLookTarget(ply, eyePos, camFwd, bodyYaw, range, maxAngle)
    local best, bestScore = nil, math.huge

    for _, ent in ipairs(ents.FindInSphere(eyePos, range)) do
        if RTP.IsLookInteractable(ply, ent) then
            local toEnt = RTP.GetLookPos(ent) - eyePos
            local dist = toEnt:Length()

            if dist > 1 then
                local dir = toEnt * (1 / dist)
                local camDot = dir:Dot(camFwd)
                local relYaw = math.abs(math.AngleDifference(toEnt:Angle().yaw, bodyYaw))

                if camDot >= LOOK_CONE_DOT and relYaw <= math.min(maxAngle * 2, LOOK_BACK_LIMIT) then
                    local score = dist / range + (1 - camDot)
                    if score < bestScore then
                        local tr = util.TraceLine({
                            start = eyePos,
                            endpos = eyePos + toEnt,
                            filter = { ply, ent },
                            mask = MASK_VISIBLE
                        })
                        if not tr.Hit then
                            best, bestScore = ent, score
                        end
                    end
                end
            end
        end
    end

    return best
end

-- Finds which local axis of the head bone points (most) upwards, so rotating around
-- it turns the head left/right regardless of how the model's skeleton is oriented.
-- Angle components rotate around: pitch = local Y, yaw = local Z, roll = local X.
function RTP.GetHeadTurnAxis(ply, bone)
    local matrix = ply:GetBoneMatrix(bone)
    if not matrix then return nil end

    local ang = matrix:GetAngles()
    local up = Vector(0, 0, 1)
    local candidates = {
        { key = "roll", dot = ang:Forward():Dot(up) },
        { key = "pitch", dot = -ang:Right():Dot(up) },
        { key = "yaw", dot = ang:Up():Dot(up) }
    }

    local best = candidates[1]
    for i = 2, #candidates do
        if math.abs(candidates[i].dot) > math.abs(best.dot) then best = candidates[i] end
    end

    return best.key, best.dot >= 0 and 1 or -1
end

function RTP.ApplyHeadBone(ply, yaw)
    if not ply.LookupBone then return end
    local bone = ply:LookupBone(HEAD_BONE)
    if not bone then return end

    if math.abs(yaw) < 0.05 then
        if RTP.State.HeadManipActive then
            ply:ManipulateBoneAngles(bone, Angle(0, 0, 0))
            RTP.State.HeadManipActive = false
        end
        return
    end

    local key, sign = RTP.GetHeadTurnAxis(ply, bone)
    if not key then return end

    local manip = Angle(0, 0, 0)
    manip[key] = yaw * sign
    ply:ManipulateBoneAngles(bone, manip)
    RTP.State.HeadManipActive = true
end

function RTP.UpdateHeadLook(ply, dt)
    if not IsValid(ply) then return end

    local active = RTP_VARS.HEAD_LOOK:GetBool()
        and RTP.State.Initialized
        and IsAddonActive(ply)
        and RTP.State.TransitionProgress > 0.15
        and RTP.State.IsMoving
        and not RTP.State.IsAiming

    local targetYaw, targetPitch = 0, 0

    if active then
        local eyePos = ply:EyePos()
        local bodyYaw = RTP.State.PlayerAngles.yaw
        local maxAngle = math.Clamp(RTP_VARS.HEAD_LOOK_MAX_ANGLE:GetFloat(), 0, 90)
        local lookAng = RTP.State.CameraAngles

        if RTP_VARS.HEAD_LOOK_INTERACT:GetBool() then
            local now = RealTime()
            if now >= (RTP.State.NextLookScan or 0) then
                RTP.State.NextLookScan = now + LOOK_SCAN_INTERVAL
                RTP.State.LookEntity = RTP.FindLookTarget(
                    ply, eyePos, RTP.State.CameraAngles:Forward(), bodyYaw,
                    math.max(RTP_VARS.HEAD_LOOK_RANGE:GetFloat(), 0), maxAngle
                )
            end

            if IsValid(RTP.State.LookEntity) then
                lookAng = (RTP.GetLookPos(RTP.State.LookEntity) - eyePos):Angle()
            end
        else
            RTP.State.LookEntity = nil
        end

        local relYaw = math.AngleDifference(lookAng.yaw, bodyYaw)
        if math.abs(relYaw) <= LOOK_BACK_LIMIT then
            targetYaw = math.Clamp(relYaw, -maxAngle, maxAngle)
        end
        targetPitch = math.Clamp(math.NormalizeAngle(lookAng.pitch) * LOOK_PITCH_SCALE, -maxAngle, maxAngle)
    else
        RTP.State.LookEntity = nil
    end

    local speed = RTP_VARS.HEAD_LOOK_SPEED:GetFloat()
    local frac = speed > 0 and math.Clamp(dt * speed, 0, 1) or 1
    RTP.State.HeadLookYaw = Lerp(frac, RTP.State.HeadLookYaw or 0, targetYaw)
    RTP.State.HeadLookPitch = Lerp(frac, RTP.State.HeadLookPitch or 0, targetPitch)

    RTP.ApplyHeadBone(ply, RTP.State.HeadLookYaw)
end

hook.Add("Think", "RTP.HeadLook", function()
    RTP.UpdateHeadLook(LocalPlayer(), FrameTime())
end)

-- Rendering
hook.Add("ShouldDrawLocalPlayer", "RTP.DrawPlayer", function(ply)
    -- Draw the player model only if transition progress is above 15%.
    -- If the camera is too close to the eyes (transition completes), hide the model.
    if RTP.State.TransitionProgress > 0.15 then
        return true
    end
end)

-- Function to draw custom crosshair
local function DrawTraceCrossHair()
    local ply = LocalPlayer()

    local traceData = {
        start = ply:GetShootPos(),
        endpos = ply:GetShootPos() + ply:GetAimVector() * 9000,
        filter = ply
    }

    local trace = util.TraceLine(traceData)
    local pos = trace.HitPos:ToScreen()

    local r = RTP_VARS.CROSSHAIR_R:GetInt()
    local g = RTP_VARS.CROSSHAIR_G:GetInt()
    local b = RTP_VARS.CROSSHAIR_B:GetInt()
    local a = RTP_VARS.CROSSHAIR_A:GetInt()
    local size = RTP_VARS.CROSSHAIR_SIZE:GetInt()

    surface.SetDrawColor(r, g, b, a)

    surface.DrawLine(pos.x - 5, pos.y, pos.x - (5 + size), pos.y)
    surface.DrawLine(pos.x + 5, pos.y, pos.x + (5 + size), pos.y)

    surface.DrawLine(pos.x, pos.y - 5, pos.x, pos.y - (5 + size))
    surface.DrawLine(pos.x, pos.y + 5, pos.x, pos.y + (5 + size))
end

-- Hook to disable standard crosshair
hook.Add("HUDShouldDraw", "RTP.HideCrosshair", function(name)
    if name == "CHudCrosshair" and IsAddonActive(LocalPlayer()) then
        -- Hide standard crosshair if custom trace is enabled
        if RTP_VARS.TRACE_CROSSHAIR:GetBool() then
            return false
        end
        -- Or if the setting to hide crosshair outside aiming is enabled
        if RTP_VARS.HIDE_CROSSHAIR:GetBool() and not RTP.State.IsAiming then
            return false
        end
    end
end)

-- Hook to draw our custom crosshair
hook.Add("HUDPaint", "RTP.DrawCustomCrosshair", function()
    if IsAddonActive(LocalPlayer()) and RTP_VARS.TRACE_CROSSHAIR:GetBool() then
        -- Check if crosshair should be hidden outside aiming mode
        local isHideCrosshair = RTP_VARS.HIDE_CROSSHAIR:GetBool()

        if not isHideCrosshair or RTP.State.IsAiming then
            DrawTraceCrossHair()
        end
    end
end)
