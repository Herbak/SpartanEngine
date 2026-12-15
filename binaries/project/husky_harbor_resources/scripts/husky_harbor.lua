-- Husky Harbor — world companion script.
-- Loaded by the engine on every load of worlds/husky_harbor.world:
--   * top-level code runs before entity scripts and road generation
--   * Start() / Tick(dt) / Stop() run while playing
--
-- Phase 1: Arctic test pad. The weather layer below drives the engine Environment
-- (clouds, wind, precipitation placeholder) and will become the meteo input of the
-- C++ snow brick (wind -> drift, clouds/temperature -> snowfall and melt).

local scene = {}

-- Preset applied when play starts.
scene.active = "clear"

-- Sample meteo presets. `rain` is the engine's precipitation channel for now; it is a
-- stand-in until snow particles and the snow brick own real snowfall.
local PRESETS =
{
    clear =
    {
        label  = "Clear & cold",
        clouds = 0.30,
        wind   = Vector3(3.0, 0.0, -1.0),
        rain   = 0.0,
    },
    light_snow =
    {
        label  = "Light snow",
        clouds = 0.80,
        wind   = Vector3(5.0, 0.0, -2.0),
        rain   = 0.15,
    },
    blizzard =
    {
        label  = "Blizzard",
        clouds = 1.0,
        wind   = Vector3(14.0, 0.0, -6.0),
        rain   = 0.50,
    },
}

function scene:ApplyPreset(name)
    local preset = PRESETS[name]
    if not preset then
        print("Husky Harbor: unknown weather preset '" .. tostring(name) .. "'")
        return
    end

    self.active = name
    World.SetCloudCoverage(preset.clouds)
    World.SetWind(preset.wind)
    World.SetRain(preset.rain)
    World.SetPuddliness(0.0)

    print(string.format("Husky Harbor: weather preset -> %s (clouds %.2f, wind %.1f m/s, precip %.2f)",
        name, preset.clouds, preset.wind:Length(), preset.rain))
end

function scene:Start()
    self.elapsed = 0.0
    self:ApplyPreset(self.active or "clear")
    print("Husky Harbor: companion script started")
end

function scene:Tick(dt)
    self.elapsed = self.elapsed + dt

    -- Keys 1-3 switch weather presets while playing (quickstart + feel tests).
    if Input.GetKeyDown(KeyCode.Alpha1) then self:ApplyPreset("clear") end
    if Input.GetKeyDown(KeyCode.Alpha2) then self:ApplyPreset("light_snow") end
    if Input.GetKeyDown(KeyCode.Alpha3) then self:ApplyPreset("blizzard") end

    -- Immediate-mode HUD.
    local preset = PRESETS[self.active] or PRESETS.clear
    Hud.Text("Husky Harbor - test pad", 24, 20, 22, Vector4(0.95, 0.97, 1.0, 1.0), "regular", 0)
    Hud.Text(string.format("Weather: %s   Air: %.1f C", preset.label, World.GetAirTemperature()), 24, 50, 18, Vector4(0.85, 0.92, 1.0, 0.9), "regular", 0)
    Hud.Text(string.format("%.1f s", self.elapsed), 24, 78, 16, Vector4(0.95, 0.97, 1.0, 0.75), "regular", 0)
end

function scene:Stop()
    print(string.format("Husky Harbor: companion script stopped (%.1f s of play)", self.elapsed or 0.0))
end

return scene
