-- Husky Harbor — sled handling prototype (Phase 1 handling spike).
-- Loaded by the companion script with dofile(). Everything here is play-spawned and
-- removed automatically when play stops.
--
--   * grey-box PhysX sled driven by Lua forces (urge, claw brake, steering, lateral
--     grip, slope gravity along and across the trail)
--   * 4 placeholder dogs on a gangline, chase camera, fare timer/tip stub
--   * two handling tunings to compare, toggled with T: Arcade / Sim
--
-- Controls (AZERTY and QWERTY both work):
--   urge  : W or Z          brake : S
--   steer : A or Q (left), D (right)
--   T     : toggle Arcade / Sim tuning

local Sled = {}

local GRAVITY      = 9.81
local TOTAL_TIME   = 90.0 -- seconds for the fare stub
local REACH_RADIUS = 7.0

-- Spawn on the snow just past the kennel pad, on trail_harbor_loop, heading along the loop.
local TRAIL_START = Vector3(-8.0, 0.0, 62.0)
local NEXT_POINT  = Vector3(-40.0, 0.0, 35.0)

-- Remap keys here; every action accepts several key codes.
local KEYS =
{
    urge  = { KeyCode.W, KeyCode.Z },
    brake = { KeyCode.S },
    left  = { KeyCode.A, KeyCode.Q },
    right = { KeyCode.D },
}

-- Handling tunings: the whole arcade-vs-sim question in one table.
-- pull = baseline dog pull (m/s^2), brake = claw-brake decel (m/s^2),
-- grip = lateral damping (1/s, high = runners bite), slope/devers = how much the
-- terrain pushes the sled (1 = full gravity component).
local TUNINGS =
{
    arcade =
    {
        label      = "Arcade",
        pull       = 3.2,
        pull_urge  = 5.6,
        vmax       = 6.2,   -- ~22 km/h trot
        vmax_urge  = 8.3,   -- ~30 km/h urged
        brake      = 6.5,
        roll       = 0.25,
        grip       = 9.0,
        turn_rate  = 95.0,  -- deg/s at full steer
        slope      = 0.55,
        devers     = 0.25,
    },
    sim =
    {
        label      = "Sim",
        pull       = 2.2,
        pull_urge  = 4.0,
        vmax       = 5.6,
        vmax_urge  = 7.2,
        brake      = 3.2,
        roll       = 0.18,
        grip       = 1.6,
        turn_rate  = 62.0,
        slope      = 1.0,
        devers     = 1.0,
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

function Sled:Start()
    self.tuning_name = "arcade"
    self.elapsed     = 0.0
    self.speed_kmh   = 0.0
    self.fares       = 0
    self.phase       = "pickup"
    self.timer       = 0.0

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
    sled:SetRotation(Quaternion.FromEulerAngles(0.0, yaw, 0.0))
    sled:SetScale(Vector3(0.8, 0.35, 2.2))
    local render = sled:AddComponent(ComponentType.Render)
    render:SetMesh(MeshType.Cube)
    render:SetDefaultMaterial()
    local phys = sled:AddComponent(ComponentType.Physics)
    phys:SetStatic(false)
    phys:SetBodyType(BodyType.Box)
    phys:SetRotationLock(true, false, true) -- yaw free, pitch/roll locked: the sled cannot tip yet
    phys:SetMass(120.0)
    phys:SetFriction(0.05)
    phys:SetFrictionRolling(0.02)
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
    local cam_pos = start_pos - dir * 7.5 + Vector3(0.0, 3.2, 0.0)
    local cam_look = start_pos + dir * 4.0 + Vector3(0.0, 1.1, 0.0)
    camera:SetPosition(cam_pos)
    camera:SetRotation(Quaternion.FromLookRotation(cam_look - cam_pos, Vector3(0.0, 1.0, 0.0)))
    self.camera = camera
    World.SetActiveCamera(camera)

    -- Fare stub markers.
    local pickup = World.GetEntityByName("marker_pickup_point")
    local dropoff = World.GetEntityByName("marker_dropoff_point")
    self.pickup = pickup and pickup:GetPosition() or nil
    self.dropoff = dropoff and dropoff:GetPosition() or nil

    print("Husky Sled: ready (tuning: arcade)")
end

function Sled:Tick(dt)
    if not self.sled then
        return
    end
    dt = math.min(dt, 0.05)
    self.elapsed = self.elapsed + dt

    -- Input (AZERTY + QWERTY).
    local urge  = held_any(KEYS.urge)
    local brake = held_any(KEYS.brake)
    local steer = 0.0
    if held_any(KEYS.right) then steer = steer + 1.0 end
    if held_any(KEYS.left)  then steer = steer - 1.0 end
    if Input.GetKeyDown(KeyCode.T) then
        self.tuning_name = (self.tuning_name == "arcade") and "sim" or "arcade"
        print("Husky Sled: tuning -> " .. self.tuning_name)
    end
    local T = TUNINGS[self.tuning_name]

    -- Zero impulse: ApplyForce wakes the body, so a resting sled still reacts to the
    -- velocity we write below (PhysX puts resting bodies to sleep).
    self.phys:ApplyForce(Vector3(0.0, 0.0, 0.0), PhysicsForce.Impulse)

    local pos  = self.sled:GetPosition()
    local fwd  = self.sled:GetForward()
    fwd.y = 0.0
    fwd = fwd:Normalized()
    local right = Vector3(fwd.z, 0.0, -fwd.x)

    local v  = self.phys:GetLinearVelocity()
    local s  = v.x * fwd.x + v.z * fwd.z     -- forward speed m/s (+ forward)
    local sl = v.x * right.x + v.z * right.z -- lateral speed m/s (+ right)

    -- Terrain shape around the sled: one sample ahead/behind and one left/right.
    local hb = ground_y(pos.x - fwd.x * 2.4, pos.z - fwd.z * 2.4, pos.y) or pos.y
    local ha = ground_y(pos.x + fwd.x * 2.4, pos.z + fwd.z * 2.4, pos.y) or pos.y
    local hl = ground_y(pos.x - right.x * 1.6, pos.z - right.z * 1.6, pos.y) or pos.y
    local hr = ground_y(pos.x + right.x * 1.6, pos.z + right.z * 1.6, pos.y) or pos.y
    local slope_ahead = (hb - ha) / 4.8 -- positive = downhill ahead
    local cross_right = (hr - hl) / 3.2 -- positive = rising to the right

    -- Longitudinal: dog pull, claw brake, rolling drag, slope gravity.
    local vmax = urge and T.vmax_urge or T.vmax
    local pull = urge and T.pull_urge or T.pull
    local accel_f = 0.0
    if brake then
        if s > 0.05 then accel_f = -T.brake
        elseif s < -0.05 then accel_f = T.brake end
    else
        accel_f = pull * math.max(0.0, 1.0 - s / vmax)
    end
    accel_f = accel_f - T.roll * s + GRAVITY * slope_ahead * T.slope

    local s_new = s + accel_f * dt
    if brake then
        if s > 0.0 and s_new < 0.0 then s_new = 0.0 end
        if s < 0.0 and s_new > 0.0 then s_new = 0.0 end
    end

    -- Lateral: cross-slope gravity pushes sideways, runner grip damps the slide.
    local sl_new = sl - GRAVITY * cross_right * T.devers * dt
    sl_new = sl_new * math.exp(-T.grip * dt)

    -- Steering: yaw rate scales with speed and eases off at top speed.
    local abs_s = math.abs(s_new)
    local speed_factor = math.min(abs_s / 1.8, 1.0)
    local high_speed = 1.0 - 0.4 * math.min(abs_s / T.vmax_urge, 1.0)
    local yaw_rate = math.rad(steer * T.turn_rate * speed_factor * high_speed)
    self.phys:SetAngularVelocity(Vector3(0.0, yaw_rate, 0.0))

    -- Write back the horizontal velocity, keep PhysX's vertical velocity (gravity/ground).
    local vhx = fwd.x * s_new + right.x * sl_new
    local vhz = fwd.z * s_new + right.z * sl_new
    self.phys:SetLinearVelocity(Vector3(vhx, v.y, vhz))
    self.speed_kmh = abs_s * 3.6

    -- Safety: if the sled ever leaves the world, put it back at the spawn.
    if pos.y < -25.0 then
        self.phys:SetBodyTransform(self.start_pos, self.start_rot)
        self.phys:SetLinearVelocity(Vector3(0.0, 0.0, 0.0))
        self.phys:SetAngularVelocity(Vector3(0.0, 0.0, 0.0))
        pos = self.sled:GetPosition()
    end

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

    -- Chase camera: smooth follow behind the sled, kept above the ground.
    if self.camera then
        local cam_pos = self.camera:GetPosition()
        local desired = pos - fwd * 7.5 + Vector3(0.0, 3.2, 0.0)
        local k = 1.0 - math.exp(-6.0 * dt)
        local new_pos = Vector3(
            cam_pos.x + (desired.x - cam_pos.x) * k,
            cam_pos.y + (desired.y - cam_pos.y) * k,
            cam_pos.z + (desired.z - cam_pos.z) * k)
        local cgy = ground_y(new_pos.x, new_pos.z, new_pos.y + 10.0)
        if cgy and new_pos.y < cgy + 0.8 then new_pos.y = cgy + 0.8 end
        self.camera:SetPosition(new_pos)
        local look = pos + fwd * 4.0 + Vector3(0.0, 1.1, 0.0)
        self.camera:SetRotation(Quaternion.FromLookRotation(look - new_pos, Vector3(0.0, 1.0, 0.0)))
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
    Hud.Text(string.format("Sled %2.0f km/h   Tuning: %s (T to toggle)   W/Z urge, S brake, A/Q-D steer",
        self.speed_kmh, T.label), 24, 106, 18, Vector4(1.0, 0.9, 0.6, 0.95), "regular", 0)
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
