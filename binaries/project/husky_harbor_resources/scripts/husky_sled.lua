-- Husky Harbor — sled handling prototype (Phase 1 handling spike).
-- Loaded by the companion script with dofile(). Everything here is play-spawned and
-- removed automatically when play stops.
--
--   * grey-box PhysX sled driven by Lua forces, frictionless against the terrain so the
--     model below owns every bit of drag. No reverse.
--   * Two separate slowing tools, like real mushing:
--       S      = voice orders down a step: "Easy!" (one pace lower), "Whoa!" (Stand).
--                The dogs slow the sled themselves; nothing anchors until it has stopped.
--       Space  = the physical claw brake: drags the runners hard, holds on slopes, and
--                does NOT change the pace the dogs were called to. Brake into a corner,
--                release, and the team surges back to the last called pace.
--     Stopping either way (or holding the brake to a standstill) sets the snow hook:
--     the sled stands until Z / W calls "Hike!".
--   * Pace ladder (voice orders): the sled stands until called.
--       Z / W ("Hike!") steps the commanded pace up one level: Trot -> Fast trot -> Lope.
--       Q / A / D lean and carve; leaning while standing pivots in place ("Come gee/haw").
--   * 4 placeholder dogs on a gangline, speed-feel chase camera (closer, dynamic FOV),
--     fare timer/tip stub, R = reset to trail start
--   * two handling tunings to compare, toggled with T: Arcade / Sim
--
-- Controls (AZERTY and QWERTY both work):
--   Hike!        : W or Z (each press raises the pace one level)
--   Easy! / Whoa!: S (each press lowers the pace one level; at Trot -> Whoa = Stand)
--   claw brake   : Space (hold)
--   lean/steer   : A or Q (left), D (right)
--   T            : toggle Arcade / Sim tuning
--   V            : toggle third-person chase view / first-person musher view
--   R            : reset to trail start

local Sled = {}

local GRAVITY      = 9.81
local TOTAL_TIME   = 90.0 -- seconds for the fare stub
local REACH_RADIUS = 7.0
local MAP_LIMIT    = 480.0 -- leave this square and the sled is reset (terrain edge is at 511)
local MAX_PACE     = 3
local WHOA_TIME    = 0.35  -- seconds stopped before the snow hook sets

local PACE_NAMES = { [0] = "Stand", [1] = "Trot 1/3", [2] = "Fast trot 2/3", [3] = "Lope 3/3" }
local PACE_CALLS = { [1] = "Hike!", [2] = "Hike! Hike!", [3] = "Hike! Hike! Hike!" }

local CAM_DIST       = 5.6
local CAM_HEIGHT     = 2.25
local CAM_LOOK_AHEAD = 5.0
local CAM_LOOK_UP    = 1.0
local FOV_SPEED_KICK = 16.0 -- degrees added at top lope speed

-- Spawn on the snow just past the kennel pad, on trail_harbor_loop, heading along the loop.
local TRAIL_START = Vector3(-8.0, 0.0, 62.0)
local NEXT_POINT  = Vector3(-40.0, 0.0, 35.0)

-- Remap keys here; every action accepts several key codes.
local KEYS =
{
    hike  = { KeyCode.W, KeyCode.Z },
    slow  = { KeyCode.S },
    brake = { KeyCode.Space },
    left  = { KeyCode.A, KeyCode.Q },
    right = { KeyCode.D },
}

-- Handling tunings: the whole arcade-vs-sim question in one table.
-- levels[n] = { vmax (m/s target), pull (dog accel m/s^2) } for pace levels 1..3.
-- dog_stop = how hard the dogs themselves hold back after "Whoa!"
-- brake    = claw brake deceleration (Space, stronger than the dogs).
-- grip = lateral damping (1/s, high = runners bite), slope/devers = how much the
-- terrain pushes the sled (1 = full gravity component).
local TUNINGS =
{
    arcade =
    {
        label       = "Arcade",
        levels      =
        {
            [1] = { vmax = 4.6, pull = 3.6 }, -- trot      ~14 km/h
            [2] = { vmax = 6.8, pull = 5.6 }, -- fast trot ~20 km/h
            [3] = { vmax = 9.2, pull = 7.4 }, -- lope      ~28 km/h
        },
        dog_stop    = 4.2,
        brake       = 7.5,
        roll        = 0.15,
        grip        = 9.0,
        turn_rate   = 95.0, -- deg/s at full lean
        slope       = 0.55,
        devers      = 0.25,
    },
    sim =
    {
        label       = "Sim",
        levels      =
        {
            [1] = { vmax = 4.2, pull = 2.0 }, -- trot      ~12.5 km/h
            [2] = { vmax = 6.0, pull = 3.6 }, -- fast trot ~18.5 km/h
            [3] = { vmax = 8.0, pull = 5.4 }, -- lope      ~25 km/h
        },
        dog_stop    = 2.0,
        brake       = 3.2,
        roll        = 0.10,
        grip        = 1.6,
        turn_rate   = 62.0,
        slope       = 1.0,
        devers      = 1.0,
    },
}

local function held_any(codes)
    for _, code in ipairs(codes) do
        if Input.GetKey(code) then
            return true
        end
    end
    return false
end

local function pressed_any(codes)
    for _, code in ipairs(codes) do
        if Input.GetKeyDown(code) then
            return true
        end
    end
    return false
end

local function ground_y(x, z, from_y)
    local hit = World.Raycast(Vector3(x, from_y + 30.0, z), Vector3(0.0, -1.0, 0.0), 150.0)
    if hit and hit.position then
        return hit.position.y
    end
    return nil
end

local function dist_xz(a, b)
    local dx, dz = a.x - b.x, a.z - b.z
    return math.sqrt(dx * dx + dz * dz)
end

function Sled:ResetToStart()
    self.phys:SetBodyTransform(self.start_pos, self.start_rot)
    self.phys:SetLinearVelocity(Vector3(0.0, 0.0, 0.0))
    self.phys:SetAngularVelocity(Vector3(0.0, 0.0, 0.0))
    self.pace_level = 0
    self.hook_timer = 0.0
    self.anchored = true
end

function Sled:Start()
    self.tuning_name  = "arcade"
    self.elapsed      = 0.0
    self.speed_kmh    = 0.0
    self.fares        = 0
    self.phase        = "pickup"
    self.timer        = 0.0
    self.pace_level   = 0  -- standing at the start line until the first "Hike!"
    self.anchored     = true -- snow hook down / sled held in place
    self.hook_timer   = 0.0
    self.was_pivoting = false
    self.first_person = false -- V toggles between chase view and the musher's eye view

    local dir = NEXT_POINT - TRAIL_START
    dir.y = 0.0
    dir = dir:Normalized()
    local yaw = math.deg(math.atan(dir.x, dir.z))
    local gy = ground_y(TRAIL_START.x, TRAIL_START.z, TRAIL_START.y + 5.0) or 0.5
    local start_pos = Vector3(TRAIL_START.x, gy + 0.35, TRAIL_START.z)
    self.start_pos = start_pos
    self.start_rot = Quaternion.FromEulerAngles(0.0, yaw, 0.0)

    -- The sled: a low box driven by forces, its rotation constrained to yaw.
    local sled = World.CreateEntity()
    sled:SetName("sled_runtime")
    sled:SetPosition(start_pos)
    sled:SetRotation(self.start_rot)
    sled:SetScale(Vector3(0.8, 0.35, 2.2))
    local render = sled:AddComponent(ComponentType.Render)
    render:SetMesh(MeshType.Cube)
    render:SetDefaultMaterial()
    local phys = sled:AddComponent(ComponentType.Physics)
    phys:SetStatic(false)
    phys:SetBodyType(BodyType.Box)
    phys:SetRotationLock(true, false, true) -- yaw free, pitch/roll locked: the sled cannot tip yet
    phys:SetMass(120.0)
    -- Frictionless against the terrain: the Lua model owns drag and grip. PhysX averages
    -- friction with the terrain material by default, so switch the combine mode to minimum.
    phys:SetFriction(0.0)
    phys:SetFrictionRolling(0.0)
    phys:SetFrictionCombineMin(true)
    phys:SetRestitution(0.0)
    phys:SetLinearVelocity(Vector3(0.0, 0.0, 0.0))
    phys:SetAngularVelocity(Vector3(0.0, 0.0, 0.0))
    self.sled = sled
    self.phys = phys

    -- Four placeholder dogs on the gangline: two pairs ahead of the sled (metres ahead, side).
    self.dogs = {}
    self.dog_offsets = { { 2.6, -0.55 }, { 2.6, 0.55 }, { 4.4, -0.55 }, { 4.4, 0.55 } }
    for i = 1, #self.dog_offsets do
        local dog = World.CreateEntity()
        dog:SetName("dog_placeholder_" .. tostring(i))
        dog:SetScale(Vector3(0.42, 0.5, 1.4))
        local dog_render = dog:AddComponent(ComponentType.Render)
        dog_render:SetMesh(MeshType.Cube)
        dog_render:SetDefaultMaterial()
        self.dogs[i] = dog
    end

    -- Chase camera (takes over while playing).
    local camera = World.CreateEntity()
    camera:SetName("sled_camera_runtime")
    camera:AddComponent(ComponentType.Camera)
    local cam_pos = start_pos - dir * CAM_DIST + Vector3(0.0, CAM_HEIGHT, 0.0)
    local cam_look = start_pos + dir * CAM_LOOK_AHEAD + Vector3(0.0, CAM_LOOK_UP, 0.0)
    camera:SetPosition(cam_pos)
    camera:SetRotation(Quaternion.FromLookRotation(cam_look - cam_pos, Vector3(0.0, 1.0, 0.0)))
    self.camera = camera
    self.cam_component = camera:GetComponent(ComponentType.Camera)
    self.base_fov = self.cam_component and self.cam_component:GetFovHorizontalDeg() or 80.0
    self.fov = self.base_fov
    World.SetActiveCamera(camera)

    -- Fare stub markers.
    local pickup = World.GetEntityByName("marker_pickup_point")
    local dropoff = World.GetEntityByName("marker_dropoff_point")
    self.pickup = pickup and pickup:GetPosition() or nil
    self.dropoff = dropoff and dropoff:GetPosition() or nil

    print("Husky Sled: ready (tuning: arcade, pace: Stand)")
end

function Sled:Tick(dt)
    if not self.sled then
        return
    end
    dt = math.min(dt, 0.05)
    self.elapsed = self.elapsed + dt

    -- Input (AZERTY + QWERTY).
    local brake = held_any(KEYS.brake) -- Space: physical claw brake
    local steer = 0.0
    if held_any(KEYS.right) then steer = steer + 1.0 end
    if held_any(KEYS.left)  then steer = steer - 1.0 end
    if Input.GetKeyDown(KeyCode.T) then
        self.tuning_name = (self.tuning_name == "arcade") and "sim" or "arcade"
        print("Husky Sled: tuning -> " .. self.tuning_name)
    end
    if Input.GetKeyDown(KeyCode.R) then
        self:ResetToStart()
        print("Husky Sled: reset to trail start (pace: Stand)")
    end
    if Input.GetKeyDown(KeyCode.V) then
        self.first_person = not self.first_person
        print("Husky Sled: view -> " .. (self.first_person and "first person (musher)" or "third person (chase)"))
    end
    local T = TUNINGS[self.tuning_name]

    -- "Hike!": each press raises the commanded pace one level (Stand -> Trot -> Fast trot -> Lope).
    if pressed_any(KEYS.hike) then
        if self.pace_level < MAX_PACE then
            local was_standing = self.anchored or (self.pace_level == 0)
            self.pace_level = self.pace_level + 1
            self.anchored = false
            self.hook_timer = 0.0
            print("Husky Sled: " .. PACE_CALLS[self.pace_level] ..
                (was_standing and " - hook up, pace: " or " - pace: ") .. PACE_NAMES[self.pace_level])
        end
    end

    -- "Easy! / Whoa!": each press lowers the commanded pace one level. At Trot, one press is
    -- "Whoa!" (Stand): the dogs hold the sled back themselves; the hook sets once stopped.
    if pressed_any(KEYS.slow) then
        if self.pace_level > 0 then
            self.pace_level = self.pace_level - 1
            local call = (self.pace_level == 0) and "Whoa!" or "Easy!"
            print("Husky Sled: " .. call .. " - pace: " .. PACE_NAMES[self.pace_level])
        end
    end

    -- Zero impulse: ApplyForce wakes the body, so a resting sled still reacts to the
    -- velocity we write below (PhysX puts resting bodies to sleep).
    self.phys:ApplyForce(Vector3(0.0, 0.0, 0.0), PhysicsForce.Impulse)

    local pos = self.sled:GetPosition()
    if pos.y < -25.0 or math.abs(pos.x) > MAP_LIMIT or math.abs(pos.z) > MAP_LIMIT then
        self:ResetToStart()
        pos = self.sled:GetPosition()
    end

    local fwd = self.sled:GetForward()
    fwd.y = 0.0
    fwd = fwd:Normalized()
    local right = Vector3(fwd.z, 0.0, -fwd.x)

    local v  = self.phys:GetLinearVelocity()
    local s  = v.x * fwd.x + v.z * fwd.z     -- forward speed m/s (+ forward)
    local sl = v.x * right.x + v.z * right.z -- lateral speed m/s (+ right)

    local abs_s = 0.0
    if self.anchored then
        -- Snow hook down: the sled holds its ground. Leaning pivots in place
        -- ("Come gee / Come haw"); Hike! is the only way to move again.
        self.phys:SetLinearVelocity(Vector3(0.0, v.y, 0.0))
        if steer ~= 0.0 then
            self.phys:SetAngularVelocity(Vector3(0.0, math.rad(steer * T.turn_rate * 0.35), 0.0))
            if not self.was_pivoting then
                print(steer < 0.0 and "Husky Sled: Come haw!" or "Husky Sled: Come gee!")
            end
            self.was_pivoting = true
        else
            self.phys:SetAngularVelocity(Vector3(0.0, 0.0, 0.0))
            self.was_pivoting = false
        end
        self.hook_timer = 0.0
    else
        self.was_pivoting = false

        -- Terrain shape around the sled: one sample ahead/behind and one left/right.
        local hb = ground_y(pos.x - fwd.x * 2.4, pos.z - fwd.z * 2.4, pos.y) or pos.y
        local ha = ground_y(pos.x + fwd.x * 2.4, pos.z + fwd.z * 2.4, pos.y) or pos.y
        local hl = ground_y(pos.x - right.x * 1.6, pos.z - right.z * 1.6, pos.y) or pos.y
        local hr = ground_y(pos.x + right.x * 1.6, pos.z + right.z * 1.6, pos.y) or pos.y
        local slope_ahead = (hb - ha) / 4.8 -- positive = downhill ahead
        local cross_right = (hr - hl) / 3.2 -- positive = rising to the right

        -- Longitudinal: dog pull toward the called pace, or the dogs holding back after
        -- "Whoa!" (pace 0), or the claw brake (Space, stronger, independent of pace).
        local accel_f
        if brake then
            accel_f = -T.brake
        elseif self.pace_level == 0 then
            accel_f = -T.dog_stop
        else
            local lvl = T.levels[self.pace_level]
            accel_f = lvl.pull * math.max(0.0, 1.0 - s / lvl.vmax)
        end
        accel_f = accel_f - T.roll * s + GRAVITY * slope_ahead * T.slope

        local s_new = s + accel_f * dt
        if brake or self.pace_level == 0 then
            s_new = math.max(0.0, s_new) -- the sled never backs up
        end

        -- Lateral: cross-slope gravity pushes sideways, runner grip damps the slide.
        local sl_new = sl - GRAVITY * cross_right * T.devers * dt
        sl_new = sl_new * math.exp(-T.grip * dt)

        -- Snow hook: once the sled is stopped (after "Whoa!" or on the claw brake) for a
        -- beat, the hook anchors it, the dogs settle and the pace resets to Stand.
        local holding = (self.pace_level == 0) or brake
        if holding and math.abs(s_new) < 0.2 and math.abs(sl_new) < 0.3 then
            self.hook_timer = self.hook_timer + dt
            if self.hook_timer > WHOA_TIME then
                self.anchored = true
                self.pace_level = 0
                s_new = 0.0
                sl_new = 0.0
                print("Husky Sled: Whoa! - snow hook set (standing)")
            end
        else
            self.hook_timer = 0.0
        end

        -- Lean/carve steering: yaw rate scales with speed, eases off at top speed, and keeps
        -- a low-speed floor so the dogs can still pivot the sled when it is nearly stopped.
        abs_s = math.abs(s_new)
        local vmax_top = T.levels[MAX_PACE].vmax
        local speed_factor = 0.35 + 0.65 * math.min(abs_s / 1.8, 1.0)
        local high_speed = 1.0 - 0.4 * math.min(abs_s / vmax_top, 1.0)
        local yaw_rate = math.rad(steer * T.turn_rate * speed_factor * high_speed)
        self.phys:SetAngularVelocity(Vector3(0.0, yaw_rate, 0.0))

        -- Write back the horizontal velocity, keep PhysX's vertical velocity (gravity/ground).
        local vhx = fwd.x * s_new + right.x * sl_new
        local vhz = fwd.z * s_new + right.z * sl_new
        self.phys:SetLinearVelocity(Vector3(vhx, v.y, vhz))
    end
    self.speed_kmh = abs_s * 3.6

    -- Dog placeholders follow the gangline with a light trot bob.
    local yaw_deg = math.deg(math.atan(fwd.x, fwd.z))
    local dog_rot = Quaternion.FromEulerAngles(0.0, yaw_deg, 0.0)
    for i, dog in ipairs(self.dogs) do
        local off = self.dog_offsets[i]
        local dx = pos.x + fwd.x * off[1] + right.x * off[2]
        local dz = pos.z + fwd.z * off[1] + right.z * off[2]
        local gy = ground_y(dx, dz, pos.y) or pos.y
        local bob = 0.06 * math.sin(self.elapsed * 11.0 + i * 1.7) * math.min(abs_s / 2.0, 1.0)
        dog:SetPosition(Vector3(dx, gy + 0.32 + bob, dz))
        dog:SetRotation(dog_rot)
    end

    -- Camera: V toggles between the third-person chase view and the musher's eye view.
    -- FOV widens with speed in both views.
    if self.camera then
        local vmax_top = T.levels[MAX_PACE].vmax
        if self.first_person then
            -- First person: eyes above the rear of the sled, rigid with it, looking over the dogs.
            local eye = pos - fwd * 0.95 + Vector3(0.0, 1.5, 0.0)
            local egy = ground_y(eye.x, eye.z, eye.y + 10.0)
            if egy and eye.y < egy + 1.2 then eye.y = egy + 1.2 end
            self.camera:SetPosition(eye)
            local look = pos + fwd * 9.0 + Vector3(0.0, 0.35, 0.0)
            self.camera:SetRotation(Quaternion.FromLookRotation(look - eye, Vector3(0.0, 1.0, 0.0)))
        else
            -- Third person: close and low behind the sled, eases back a little at speed.
            local cam_pos = self.camera:GetPosition()
            local back = CAM_DIST + 0.5 * math.min(abs_s / vmax_top, 1.0)
            local desired = pos - fwd * back + Vector3(0.0, CAM_HEIGHT, 0.0)
            local k = 1.0 - math.exp(-6.0 * dt)
            local new_pos = Vector3(
                cam_pos.x + (desired.x - cam_pos.x) * k,
                cam_pos.y + (desired.y - cam_pos.y) * k,
                cam_pos.z + (desired.z - cam_pos.z) * k)
            local cgy = ground_y(new_pos.x, new_pos.z, new_pos.y + 10.0)
            if cgy and new_pos.y < cgy + 0.7 then new_pos.y = cgy + 0.7 end
            self.camera:SetPosition(new_pos)
            local look = pos + fwd * CAM_LOOK_AHEAD + Vector3(0.0, CAM_LOOK_UP, 0.0)
            self.camera:SetRotation(Quaternion.FromLookRotation(look - new_pos, Vector3(0.0, 1.0, 0.0)))
        end

        if self.cam_component then
            local target_fov = self.base_fov + FOV_SPEED_KICK * math.min(abs_s / vmax_top, 1.0)
            self.fov = self.fov + (target_fov - self.fov) * (1.0 - math.exp(-4.0 * dt))
            self.cam_component:SetFovHorizontalDeg(self.fov)
        end
    end

    -- Fare stub: pickup -> 90 s timer -> drop-off -> tip = time left.
    if self.phase == "pickup" and self.pickup then
        if dist_xz(pos, self.pickup) < REACH_RADIUS then
            self.phase = "dropoff"
            self.timer = TOTAL_TIME
            print("Husky Sled: fare started - deliver to the drop-off point")
        end
    elseif self.phase == "dropoff" and self.dropoff then
        self.timer = self.timer - dt
        if dist_xz(pos, self.dropoff) < REACH_RADIUS then
            local tip = math.max(0.0, math.min(1.0, self.timer / TOTAL_TIME))
            self.fares = self.fares + 1
            print(string.format("Husky Sled: fare %d complete - %.1f s left, tip %.0f%%", self.fares, math.max(self.timer, 0.0), tip * 100.0))
            self.phase = "pickup"
            self.timer = 0.0
        elseif self.timer <= 0.0 then
            print("Husky Sled: fare failed - time ran out")
            self.phase = "pickup"
            self.timer = 0.0
        end
    end

    -- HUD.
    local standing = self.anchored and "  [STANDING - snow hook down]" or ""
    local braking  = (brake and not self.anchored) and "  [CLAW BRAKE]" or ""
    Hud.Text(string.format("Sled %2.0f km/h   Pace: %s%s%s   Tuning: %s (T)   Z Hike, S Easy/Whoa, Space brake, A/Q-D lean, V view, R reset",
        self.speed_kmh, PACE_NAMES[self.pace_level], standing, braking, T.label), 24, 106, 18, Vector4(1.0, 0.9, 0.6, 0.95), "regular", 0)
    local fare_text
    if self.phase == "pickup" then
        fare_text = string.format("Fare: reach the pickup point   Completed: %d", self.fares)
    else
        fare_text = string.format("Fare: %.0f s left to drop-off   Completed: %d", math.max(self.timer, 0.0), self.fares)
    end
    Hud.Text(fare_text, 24, 134, 18, Vector4(0.85, 0.92, 1.0, 0.9), "regular", 0)
end

function Sled:Stop()
    World.SetActiveCamera(nil)
    print(string.format("Husky Sled: stopped after %.1f s (fares completed: %d)", self.elapsed or 0.0, self.fares or 0))
end

return Sled
