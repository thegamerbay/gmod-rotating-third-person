require("busted.runner")()
local spy = require("luassert.spy")

describe("Rotating Third Person Configs", function()

    before_each(function()
        -- Reset global mock spies
        require("spec.helpers.gmod_mocks")
    end)

    it("should register all RTP_VARS", function()
        -- Load file
        dofile("lua/includes/rotating_third_person_config.lua")

        -- Check existence and defaults
        assert.is_not_nil(RTP_VARS)
        assert.is_true(RTP_VARS.ENABLED:GetBool())
        assert.are.equal(50, RTP_VARS.CAM_FORWARD:GetInt())
        assert.are.equal(20, RTP_VARS.CAM_RIGHT:GetInt())
        assert.are.equal(-10, RTP_VARS.CAM_UP:GetInt())
        assert.are.equal(75, RTP_VARS.CAM_FOV:GetInt())
        assert.are.equal(1.0, RTP_VARS.SENS_MULTIPLIER:GetFloat())
        assert.is_false(RTP_VARS.SMART_SCOPE:GetBool())
        assert.are.equal(15, RTP_VARS.ZOOM_FOV:GetInt())
        assert.is_false(RTP_VARS.DISABLE_ROT_WHEN_MOVE:GetBool())
        assert.is_true(RTP_VARS.TRACE_CROSSHAIR:GetBool())
        assert.are.equal(255, RTP_VARS.CROSSHAIR_R:GetInt())
        assert.are.equal(230, RTP_VARS.CROSSHAIR_G:GetInt())
        assert.are.equal(0, RTP_VARS.CROSSHAIR_B:GetInt())
        assert.are.equal(240, RTP_VARS.CROSSHAIR_A:GetInt())
        assert.are.equal(3, RTP_VARS.CROSSHAIR_SIZE:GetInt())
        assert.is_true(RTP_VARS.AIM_SHOULDER:GetBool())
        assert.are.equal(30, RTP_VARS.AIM_CAM_FORWARD:GetInt())
        assert.are.equal(28, RTP_VARS.AIM_CAM_RIGHT:GetInt())
        assert.are.equal(-4, RTP_VARS.AIM_CAM_UP:GetInt())
        assert.are.equal(5, RTP_VARS.AIM_TRANSITION_SPEED:GetFloat())
        assert.is_false(RTP_VARS.CLASSIC_WHEN_MOVING:GetBool())
        assert.is_true(RTP_VARS.HEAD_LOOK:GetBool())
        assert.is_true(RTP_VARS.HEAD_LOOK_INTERACT:GetBool())
        assert.are.equal(250, RTP_VARS.HEAD_LOOK_RANGE:GetInt())
        assert.are.equal(40, RTP_VARS.HEAD_LOOK_MAX_ANGLE:GetInt())
    end)

    it("should register rtp_toggle command", function()
        dofile("lua/includes/rotating_third_person_config.lua")
        assert.is_not_nil(concommand["rtp_toggle"])

        -- Default enabled to disabled
        concommand.rtp_toggle()
        assert.spy(_G.RunConsoleCommand).was.called_with("rtp_enabled", "0")
        assert.spy(_G.surface.PlaySound).was.called()

        -- Disabled to enabled
        _G.RunConsoleCommand:clear()
        RTP_VARS.ENABLED.value = "0"
        concommand.rtp_toggle()
        assert.spy(_G.RunConsoleCommand).was.called_with("rtp_enabled", "1")
    end)

    it("should register rtp_switch_shoulder command", function()
        dofile("lua/includes/rotating_third_person_config.lua")
        assert.is_not_nil(concommand["rtp_switch_shoulder"])

        -- Switch to left
        RTP_VARS.CAM_RIGHT.value = "20"
        concommand.rtp_switch_shoulder()
        assert.spy(_G.RunConsoleCommand).was.called_with("rtp_camera_right", "-20")

        -- Switch to right
        _G.RunConsoleCommand:clear()
        RTP_VARS.CAM_RIGHT.value = "-20"
        concommand.rtp_switch_shoulder()
        assert.spy(_G.RunConsoleCommand).was.called_with("rtp_camera_right", "20")
    end)
end)
