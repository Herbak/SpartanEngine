-- Husky Harbor — world companion script.
-- Loaded by the engine on every load of worlds/husky_harbor.world:
--   * top-level code runs before entity scripts and road generation
--   * Start() / Tick(dt) / Stop() run while playing
--
-- Phase 1: Arctic test pad.
--   * drives the engine Environment meteo channels: clouds, wind and the Husky
--     snowfall channel (`World.SetSnow`); rain stays untouched at 0 for future use
--   * drives the `snowfall_emitter` particle system (Snow preset) from the active preset
--   * keys 1-3 switch weather presets while playing; the HUD shows the active preset
-- The snow channel is the meteo input the C++ snow brick will read (wind -> drift,
-- temperature -> snowfall/melt, snow -> accumulation).

local scene = {}

-- Sled handling prototype (Phase 1 handling spike), lives in its own file.
local Sled = dofile("project/husky_harbor_resources/scripts/husky_sled.lua")

-- Preset applied when play starts (light snowfall so playtests always show snow).
scene.active = "light_snow"

-- Snowfall emitter emission rate at snow = 1.0 (the Snow particle preset lives on the
-- `snowfall_emitter` entity; ~20000 particles at 8 s lifetime saturate around this rate).
local SNOW_EMITTER_RATE = 2400.0

-- Sample meteo presets: clouds 0..1, wind m/s, snow 0..1, and the engine's mist
-- (r.atmosphere.mist_density / mist_height / ground_mist) for visibility.
local PRESETS =
{
    clear =
    {
        label        = "Clear & cold",
        clouds       = 0.30,
        wind         = Vector3(3.0, 0.0, -1.0),
        snow         = 0.0,
        mist         = 0.80,
        mist_height  = 300.0,
        ground_mist  = 1.0,
    },
    light_snow =
    {
        label        = "Light snow",
        clouds       = 0.70,
        wind         = Vector3(5.0, 0.0, -2.0),
        snow         = 0.35,
        mist         = 1.60,
        mist_height  = 180.0,
        ground_mist  = 1.2,
    },
    blizzard =
    {
        label        = "Blizzard",
        clouds       = 1.0,
        wind         = Vector3(14.0, 0.0, -6.0),
        snow         = 1.0,
        mist         = 6.0,
        mist_height  = 40.0,
        ground_mist  = 2.0,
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
    World.SetSnow(preset.snow)
    World.SetRain(0.0)       -- rain stays a separate channel, unused for snow weather
    World.SetPuddliness(0.0)

    -- Visibility: blizzards close the horizon down with the engine's mist controls.
    Console.Set("r.atmosphere.mist_density", string.format("%.2f", preset.mist))
    Console.Set("r.atmosphere.mist_height", string.format("%.1f", preset.mist_height))
    Console.Set("r.atmosphere.ground_mist", string.format("%.2f", preset.ground_mist))

    if self.fx then
        self.fx:SetEmissionRate(SNOW_EMITTER_RATE * preset.snow)
        self.fx:SetWindInfluence(0.4 + 1.6 * preset.snow)
    end

    print(string.format("Husky Harbor: weather preset -> %s (clouds %.2f, wind %.1f m/s, snow %.2f)",
        name, preset.clouds, preset.wind:Length(), preset.snow))
end

function scene:Start()
    self.elapsed = 0.0
    self.emitter = World.GetEntityByName("snowfall_emitter")
    self.fx = self.emitter and self.emitter:GetComponent(ComponentType.ParticleSystem) or nil
    if not self.fx then
        print("Husky Harbor: warning - snowfall_emitter particle system not found")
    end

    -- Snapshot the authored edit-mode look. On stop the engine restores entity poses,
    -- terrain and the Environment, but not component properties or console variables,
    -- so Stop() puts those back itself.
    self.edit_emission       = self.fx and self.fx:GetEmissionRate() or nil
    self.edit_wind_influence = self.fx and self.fx:GetWindInfluence() or nil
    self.edit_mist =
    {
        density = Console.Get("r.atmosphere.mist_density"),
        height  = Console.Get("r.atmosphere.mist_height"),
        ground  = Console.Get("r.atmosphere.ground_mist"),
    }

    self:ApplyPreset(self.active or "light_snow")
    Sled:Start()
    print("Husky Harbor: companion script started")
end

function scene:Tick(dt)
    self.elapsed = self.elapsed + dt

    -- Keys 1-3 switch weather presets while playing (quickstart + feel tests).
    if Input.GetKeyDown(KeyCode.Alpha1) then self:ApplyPreset("clear") end
    if Input.GetKeyDown(KeyCode.Alpha2) then self:ApplyPreset("light_snow") end
    if Input.GetKeyDown(KeyCode.Alpha3) then self:ApplyPreset("blizzard") end

    -- Keep the snowfall volume centred a few metres above the active camera.
    if self.emitter then
        local camera = World.GetCameraEntity()
        if camera then
            local p = camera:GetPosition()
            self.emitter:SetPosition(Vector3(p.x, p.y + 8.0, p.z))
        end
    end

    -- Sled prototype: physics, dogs, chase camera, fare stub, its own HUD lines.
    Sled:Tick(dt)

    -- Immediate-mode HUD.
    local preset = PRESETS[self.active] or PRESETS.clear
    Hud.Text("Husky Harbor - test pad", 24, 20, 22, Vector4(0.95, 0.97, 1.0, 1.0), "regular", 0)
    Hud.Text(string.format("Weather: %s   Air: %.1f C   Snow: %.0f%%",
        preset.label, World.GetAirTemperature(), World.GetSnow() * 100.0), 24, 50, 18, Vector4(0.85, 0.92, 1.0, 0.9), "regular", 0)
    Hud.Text(string.format("%.1f s   [1] clear  [2] light snow  [3] blizzard", self.elapsed), 24, 78, 16, Vector4(0.95, 0.97, 1.0, 0.75), "regular", 0)
end

function scene:Stop()
    Sled:Stop()

    -- Put the authored edit-mode look back (the engine restores the Environment itself).
    if self.fx then
        if self.edit_emission then self.fx:SetEmissionRate(self.edit_emission) end
        if self.edit_wind_influence then self.fx:SetWindInfluence(self.edit_wind_influence) end
    end
    if self.edit_mist then
        if self.edit_mist.density then Console.Set("r.atmosphere.mist_density", self.edit_mist.density) end
        if self.edit_mist.height then Console.Set("r.atmosphere.mist_height", self.edit_mist.height) end
        if self.edit_mist.ground then Console.Set("r.atmosphere.ground_mist", self.edit_mist.ground) end
    end
    print(string.format("Husky Harbor: companion script stopped (%.1f s of play)", self.elapsed or 0.0))
end

return scene
