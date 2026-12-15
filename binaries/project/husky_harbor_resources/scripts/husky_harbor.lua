-- Husky Harbor — world companion script.
-- Loaded by the engine on every load of worlds/husky_harbor.world:
--   * top-level code runs before entity scripts and road generation
--   * Start() / Tick(dt) / Stop() run while playing
-- Phase 0/1 scaffold: proves the script hook and Lua-drawn HUD; gameplay systems live here next.

local scene = {}

function scene:Start()
    self.elapsed = 0.0
    print("Husky Harbor: companion script started")
end

function scene:Tick(dt)
    self.elapsed = self.elapsed + dt

    -- Minimal HUD (immediate-mode drawing, play mode only).
    local screen_w, screen_h = Hud.GetSize()
    Hud.Text("Husky Harbor - test pad", 24, 20, 22, Vector4(0.95, 0.97, 1.0, 1.0), "regular", 0)
    Hud.Text(string.format("%.1f s", self.elapsed), 24, 50, 18, Vector4(0.95, 0.97, 1.0, 0.8), "regular", 0)
end

function scene:Stop()
    print(string.format("Husky Harbor: companion script stopped (%.1f s of play)", self.elapsed or 0.0))
end

return scene
