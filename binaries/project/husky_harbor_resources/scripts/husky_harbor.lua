-- Husky Harbor — world companion script.
-- Loaded by the engine on every load of worlds/husky_harbor.world:
--   * top-level code runs before entity scripts and road generation
--   * Start() / Tick(dt) / Stop() run while playing
-- Phase 0 scaffold: proves the script hook; gameplay systems live here next.

local scene = {}

function scene:Start()
    self.elapsed = 0.0
    print("Husky Harbor: companion script started")
end

function scene:Tick(dt)
    self.elapsed = self.elapsed + dt
end

function scene:Stop()
    print(string.format("Husky Harbor: companion script stopped (%.1f s of play)", self.elapsed or 0.0))
end

return scene
