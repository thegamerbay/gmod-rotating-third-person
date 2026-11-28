> 🌐 **Languages:** [English](https://github.com/thegamerbay/gmod-rotating-third-person/blob/master/README.md) | [Русский](https://github.com/thegamerbay/gmod-rotating-third-person/blob/master/assets/README.ru.md) | [ไทย](https://github.com/thegamerbay/gmod-rotating-third-person/blob/master/assets/README.th.md) | [简体中文](https://github.com/thegamerbay/gmod-rotating-third-person/blob/master/assets/README.zh.md) | [Español](https://github.com/thegamerbay/gmod-rotating-third-person/blob/master/assets/README.es.md) | [العربية](https://github.com/thegamerbay/gmod-rotating-third-person/blob/master/assets/README.ar.md)

<div align="center">
  <img src="https://raw.githubusercontent.com/thegamerbay/gmod-rotating-third-person/master/materials/icon/rotating_third_person.png" alt="Logo" width="256" height="256">
  <h1>Third Person Rotating Camera</h1>
  <p><b>A highly customizable over-the-shoulder camera for Garry's Mod, inspired by Haydee.</b></p>
  
  [![Steam Workshop](https://img.shields.io/badge/Steam-Workshop-171a21?style=for-the-badge&logo=steam&logoColor=white)](https://steamcommunity.com/sharedfiles/filedetails/?id=1620191091)
  <br/>
  [![Steam Views](https://img.shields.io/steam/views/1620191091?logo=steam&label=Unique%20Visitors)](https://steamcommunity.com/sharedfiles/filedetails/?id=1620191091)
  [![Steam Subscriptions](https://img.shields.io/steam/subscriptions/1620191091?logo=steam)](https://steamcommunity.com/sharedfiles/filedetails/?id=1620191091)
  [![Steam Favorites](https://img.shields.io/steam/favorites/1620191091?logo=steam)](https://steamcommunity.com/sharedfiles/filedetails/?id=1620191091)
  <br/>
  [![Tests](https://github.com/thegamerbay/gmod-rotating-third-person/actions/workflows/test.yml/badge.svg)](https://github.com/thegamerbay/gmod-rotating-third-person/actions/workflows/test.yml)
  [![Linting](https://github.com/thegamerbay/gmod-rotating-third-person/actions/workflows/lint.yml/badge.svg)](https://github.com/thegamerbay/gmod-rotating-third-person/actions/workflows/lint.yml)
  [![codecov](https://codecov.io/gh/thegamerbay/gmod-rotating-third-person/graph/badge.svg)](https://codecov.io/gh/thegamerbay/gmod-rotating-third-person)
  [![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
</div>

<br/>

## 📖 Overview

The **Third Person Rotating Camera** is a Garry's Mod addon that completely overhauls the game's default third-person perspective. Designed identically after the camera mechanics from the game *Haydee*, this mod aims to deliver a precise, responsive, and highly customizable over-the-shoulder camera system.

Whether you're engaging in sandbox play or exploring maps, this addon offers unparalleled control over your viewing angles to maximize your gameplay experience.

---

## ✨ Features

* **True Aim-to-Look Mechanics:** Your player model dynamically adjusts and looks exactly where you are aiming.
* **Aiming Rotation Smoothness:** Configure exactly how smoothly your character turns their body to meet the camera when aiming weapon mechanics.
* **Precise Multiplayer Prediction:** No more rubberbanding or "auto-walking"! The movement is perfectly synced and calculated relative to the camera's angle.
* **Hybrid Mode (Smart Scope):** Play alongside weapon bases like TFA or CW 2.0 without conflict. The camera seamlessly auto-transitions to first-person when you try to aim.
* **Classic Movement Mode:** Prefer standard Garry's Mod controls? Enable the Classic mode setting to lock your player model to the camera direction while retaining the over-the-shoulder view.
* **Over-the-Shoulder Aiming:** When you aim, the camera smoothly glides from its regular position to a tighter shoulder offset (distance, side and height are all configurable), and your shots converge on the point under the crosshair. Switching shoulders mirrors the aim offset automatically.
* **Classic Mode While Moving:** Optionally lock your character to the camera direction only while moving — when standing still the camera orbits freely around your character.
* **Head Look-At:** While moving, your character slightly turns their head towards where the camera is looking, or glances at nearby buttons, doors, NPCs, players and pickups within a configurable range.
* **Toggle Aim:** Prefer not to hold the aim button? Enable Toggle Aim in the settings for single-click aiming.
* **Invert Y-Axis Support:** Built-in axis inversion for players who prefer traditional flight-stick style pitch control.
* **Camera Sensitivity:** Tune your over-the-shoulder look speed with a dedicated multiplier setting to compensate for the third-person parallax effect.
* **Shoulder Switching:** Quickly swap your camera from the right shoulder to the left shoulder with a single command.
* **Dynamic Crosshair Tracing:** Enable the true trajectory crosshair to see exactly where your bullets will land in 3D space. Fully customizable with RGBA color and size settings!
* **Crouch Camera Drop:** Maintain complete control when crouching! Customize exactly how much the camera lowers to keep your view unobstructed in tight spaces.
* **Cinematic Camera Transition:** Enjoy a smooth, interpolated camera flight when switching between first-person and third-person views. Customize the transition speed!
* **Extensive Customization:** Manage your camera's X, Y, and Z offsets, FOV, and speeds seamlessly via the Garry's Mod Context Menu.
* **Full Localization Support (31 Languages):** Enjoy high-quality native UI translations and context-aware help tooltips for every setting.

---

## 🎮 How to Use

### In-Game Menu
Customize the camera in real-time without typing any commands!
1. Hold **`C`** to open the Garry's Mod Context Menu.
2. Click on the **Third Person Rotating Camera** icon (usually located on the top bar or under a dedicated tab).
3. Adjust the sliders for Camera Distance, Up/Down, Right/Left, and FOV.
4. Set your preferred Aiming button (default is Right Mouse Button).
5. Enable or disable new features like Toggle Aim, Hybrid Mode (Smart Scope), and Invert Y-Axis directly via checkboxes.

![Settings Menu](https://raw.githubusercontent.com/thegamerbay/gmod-rotating-third-person/master/assets/settings.jpg)

### Quick Keybinds
You can bind useful functions directly in the developer console (`~`):

```bash
# Toggle the third-person camera ON and OFF with a single key (e.g., 'X')
bind x "rtp_toggle"

# Quickly swap shoulders (moves camera from right to left, or vice versa)
bind v "rtp_switch_shoulder"
```

### Extending the Look-At Targets
Other addons can decide which entities the character glances at:

```lua
hook.Add("RTP_ShouldLookAt", "MyAddon.LookAt", function(ply, ent)
    if ent:GetClass() == "my_terminal" then return true end  -- always look at it
    if ent:GetClass() == "my_hidden_ent" then return false end -- never look at it
    -- return nothing to keep the default behaviour
end)
```

---

## ⚙️ ConVar Configuration

For server owners or power users, all variables can be configured via the console. 

| ConVar | Description | Default |
| :--- | :--- | :---: |
| `rtp_enabled` | Toggles the addon on (1) or off (0). | `1` |
| `rtp_camera_forward` | Controls the camera's distance from the player. | `50` |
| `rtp_camera_right` | Controls the camera's horizontal offset from the player. | `20` |
| `rtp_camera_up` | Controls the camera's vertical offset from the player. | `-10` |
| `rtp_camera_crouch_drop` | How much the camera lowers when the player is crouching. (0 = no drop) | `20` |
| `rtp_camera_fov` | Sets the target Field of View for the camera. | `75` |
| `rtp_camera_zoom_fov` | How much FOV to subtract when aiming. | `15` |
| `rtp_camera_sens_multiplier` | Multiplier for camera rotation speed (1.0 = normal, 0.5 = half speed). | `1.0` |
| `rtp_player_rotation_speed`| Controls how fast the player model turns to match movement. | `5` |
| `rtp_aim_rotation_speed` | Smoothness of character rotation while aiming (1 = slow, 20 = responsive). | `10` |
| `rtp_transition_speed` | Speed of the cinematic camera flight. Set to 0 for instant switching. | `4` |
| `rtp_player_aiming_button` | Mouse/Keyboard keycode for the aim button. | `108` |
| `rtp_toggle_aim` | If 1, clicking the aim button toggles the aiming state. | `0` |
| `rtp_smart_scope` | Automatically switches to first-person view while you are aiming (Hybrid mode). | `0` |
| `rtp_block_attack2_on_aim` | Prevents firing the weapon's secondary attack while aiming in third person. | `0` |
| `rtp_invert_y` | Inverts the vertical mouse pitch rotation. | `0` |
| `rtp_crosshair_hidden_if_not_aiming` | Hides the default crosshair while not aiming. | `0` |
| `rtp_classic_movement_mode` | Enables Classic movement mode: locks model rotation to camera direction. | `0` |
| `rtp_aim_shoulder_enabled` | Moves the camera to an over-the-shoulder offset while aiming. | `1` |
| `rtp_aim_camera_forward` | Camera distance from the player while aiming. | `30` |
| `rtp_aim_camera_right` | Shoulder (horizontal) offset while aiming. Mirrored by `rtp_switch_shoulder`. | `28` |
| `rtp_aim_camera_up` | Camera vertical offset while aiming. | `-4` |
| `rtp_aim_transition_speed` | Speed of the camera moving to/from the shoulder. 0 = instant. | `5` |
| `rtp_classic_mode_when_moving` | Classic movement only while moving; the camera orbits freely when idle. | `0` |
| `rtp_head_look_enabled` | While moving, the character turns their head towards where the camera looks. | `1` |
| `rtp_head_look_interactables` | While moving, glance at nearby buttons, doors, NPCs, players and pickups. | `1` |
| `rtp_head_look_range` | Max distance at which interactables attract the character's gaze. | `250` |
| `rtp_head_look_max_angle` | Max angle (degrees) the head may turn away from the body. | `40` |
| `rtp_head_look_speed` | How quickly the head turns towards its target. 0 = instant. | `6` |
| `rtp_crosshair_trace_position` | Draws a custom dynamic crosshair showing true bullet trajectory. | `0` |
| `rtp_crosshair_size` | Adjusts the size of the custom crosshair. | `3` |
| `rtp_crosshair_r`, `g`, `b`, `a` | Adjusts the color (RGBA) of the custom crosshair. | `255, 230, 0, 240` |

---

## 🧪 Developer Testing (Busted)

To ensure high-quality script stability without launching the game, this project has been fully instrumented with the **Busted** Lua testing framework. Garry's Mod APIs are safely mocked in `spec/helpers/gmod_mocks.lua`.

**Prerequisites:**
You will need [Lua](https://www.lua.org/) and [LuaRocks](https://luarocks.org/) installed on your machine.
```bash
# Install busted via luarocks
luarocks install busted
```

**Running Tests:**
Navigate to the addon's root directory and run:
```bash
busted
```

---

## 🛠️ Credits & Feedback

* **Inspiration:** Camera mechanics from *Haydee*.
* **Feedback:** If you find any issues, bugs, or have feature requests, please leave a comment on the [Steam Workshop Page](https://steamcommunity.com/sharedfiles/filedetails/?id=1620191091).

---

## 📄 License

This project is licensed under the [MIT License](LICENSE) - see the LICENSE file for details.