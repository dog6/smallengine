-- chaos_sandbox.lua
-- A physics toy that pushes the engine hard with only the documented Lua bindings.
--
-- What is in the world
--   * A plinko board of static pegs.
--   * Two counter-rotating wheels (rings of static circles that the script moves).
--   * A sweeper bar that slides left and right near the floor.
--   * Rainbow circles and boxes (dynamic bodies), up to MAX_BODIES.
--
-- Controls
--   Hold left mouse ...... pour bodies at the cursor
--   Hold right mouse ..... black hole (pulls bodies in a spiral)
--   Hold middle mouse .... plow (a big ghost ball that follows the cursor and shoves bodies)
--   Space ................ shockwave from the cursor
--   Hold T ............... tornado (spins bodies up and around the cursor)
--   1 / 2 / 3 ............ shape: circles / boxes / mixed
--
-- If you do nothing for AUTO_IDLE_SECONDS, an autopilot plays a 24-second show
-- (rain, black hole, shockwave, plow, tornado) and repeats it. Any input stops it.
--
-- How the forces work: the bindings have no velocity or impulse functions, so the
-- "forces" move bodies directly with SetPosition. The engine still handles all
-- collisions. Load only ONE script at a time that defines update(dt).

local CONFIG = {
    UNITS             = "meters", -- "meters" or "pixels" (what the entity factory receives)
    MAX_BODIES        = 1500,     -- when the limit is reached, the oldest bodies are reused
    SPAWN_RATE        = 90,       -- bodies per second while you pour
    BODY_SCALE        = 1.0,      -- multiply all body sizes (make it larger if bodies look tiny)
    AUTO_DEMO         = true,
    AUTO_IDLE_SECONDS = 5,
}

-- ---------------------------------------------------------------
-- Unit helpers. All logic below uses pixels.
-- ---------------------------------------------------------------
local USE_METERS = (CONFIG.UNITS == "meters")
local PPM        = smath.PIXELS_PER_METER

local function Len(pixels)
    if USE_METERS then return pixels / PPM end
    return pixels
end

local function Vec(x, y)
    local v = vec2f(x, y)
    if USE_METERS then return v:pixelsToMeters() end
    return v
end

local function Circle(name, x, y, radius, color, isStatic)
    local e = Entman.AddCircle(name, world_id, Vec(x, y), Len(radius), color, isStatic, USE_METERS)
    assert(e, "Could not create entity " .. name)
    return e
end

local function Rect(name, x, y, w, h, color, isStatic)
    local e = Entman.AddRect(name, world_id, Vec(x, y), Vec(w, h), color, isStatic, USE_METERS)
    assert(e, "Could not create entity " .. name)
    return e
end

local function Rainbow(h)
    local tau = 6.2832
    return ColorRGB(
        math.floor(127.5 + 127.5 * math.sin(h * tau)),
        math.floor(127.5 + 127.5 * math.sin(h * tau + 2.0944)),
        math.floor(127.5 + 127.5 * math.sin(h * tau + 4.1888)))
end

-- ---------------------------------------------------------------
-- The static world
-- ---------------------------------------------------------------
local W    = math.floor(game_window.resolution.x)
local H    = math.floor(game_window.resolution.y)
local WALL = 32

local white = ColorRGB(255, 255, 255)
Rect("Floor",   W / 2,        H - WALL / 2, W,    WALL, white, true)
Rect("Ceiling", W / 2,        -WALL / 2,    W,    WALL, white, true)
Rect("WallL",   WALL / 2,     H / 2,        WALL, H,    white, true)
Rect("WallR",   W - WALL / 2, H / 2,        WALL, H,    white, true)

-- Plinko pegs
do
    local spacing = 56
    local top     = H * 0.12
    local color   = ColorRGB(110, 130, 170)
    for row = 0, 5 do
        local y = top + row * spacing * 0.8
        local x = WALL + 40 + ((row % 2 == 0) and 0 or spacing / 2)
        while x < W - WALL - 40 do
            Circle("Peg", x, y, 7, color, true)
            x = x + spacing
        end
    end
end

-- Wheels: a hub and a ring of circles. The script moves the ring every update.
local wheels = {}
local function MakeWheel(cx, cy, radius, count, speed)
    local wheel = { cx = cx, cy = cy, radius = radius, speed = speed, spokes = {} }
    Circle("WheelHub", cx, cy, 16, ColorRGB(255, 140, 40), true)
    for i = 1, count do
        wheel.spokes[i] = Circle("Spoke", cx, cy, 10, ColorRGB(255, 170, 60), true)
    end
    wheels[#wheels + 1] = wheel
end
MakeWheel(W * 0.27, H * 0.62, 75, 14,  1.6)
MakeWheel(W * 0.73, H * 0.62, 75, 14, -1.6)

local SWEEPER_Y = H * 0.82
local sweeper   = Rect("Sweeper", W / 2, SWEEPER_Y, 220, 18, ColorRGB(90, 220, 120), true)

local PLOW_RADIUS = 55
local plow        = Circle("Plow", -1000, -1000, PLOW_RADIUS, ColorRGBA(255, 255, 255, 70), true)
local plowParked  = true

-- ---------------------------------------------------------------
-- Dynamic bodies
-- ---------------------------------------------------------------
local bodies      = {}
local nextReuse   = 1
local hue         = 0
local shapeMode   = 3          -- 1 circles, 2 boxes, 3 mixed
local spawnAcc    = 0

local function ClampToWorld(x, y)
    x = math.max(WALL + 12, math.min(W - WALL - 12, x))
    y = math.max(12, math.min(H - WALL - 12, y))
    return x, y
end

local function SpawnBody(x, y)
    x, y = ClampToWorld(x, y)

    if #bodies >= CONFIG.MAX_BODIES then
        -- Reuse the oldest body. It keeps its speed, so it can look lively.
        bodies[nextReuse]:SetPosition(vec2f(x, y))
        nextReuse = nextReuse % CONFIG.MAX_BODIES + 1
        return
    end

    hue = (hue + 0.011) % 1
    local color  = Rainbow(hue)
    local scale  = CONFIG.BODY_SCALE
    local circle = (shapeMode == 1) or (shapeMode == 3 and math.random() < 0.5)
    local name   = "Body_" .. (#bodies + 1)
    local e

    if circle then
        e = Circle(name, x, y, math.random(5, 9) * scale, color, false)
    else
        local size = math.random(10, 16) * scale
        e = Rect(name, x, y, size, size, color, false)
    end

    bodies[#bodies + 1] = e
end

-- Run fn(dx, dy, dist) for each body that is closer than "radius" to (cx, cy).
-- fn returns a displacement (ox, oy) in pixels, or nil to leave the body alone.
local function ForBodiesNear(cx, cy, radius, fn)
    local r2 = radius * radius
    for i = 1, #bodies do
        local e  = bodies[i]
        local p  = e:GetPosition()
        local dx = p.x - cx
        local dy = p.y - cy
        local d2 = dx * dx + dy * dy
        if d2 < r2 and d2 > 4 then
            local d = math.sqrt(d2)
            local ox, oy = fn(dx, dy, d)
            if ox then
                local nx, ny = ClampToWorld(p.x + ox, p.y + oy)
                e:SetPosition(vec2f(nx, ny))
            end
        end
    end
end

-- ---------------------------------------------------------------
-- The "forces"
-- ---------------------------------------------------------------
local function BlackHole(cx, cy, dt)
    local R = 360
    ForBodiesNear(cx, cy, R, function(dx, dy, d)
        local s = math.min(650 * dt * (1 - d / R), d * 0.6)
        local nx, ny = dx / d, dy / d
        -- inward pull plus a sideways push gives a spiral
        return -nx * s - ny * s * 0.9,
               -ny * s + nx * s * 0.9
    end)
end

local function Tornado(cx, cy, dt)
    local R = 320
    ForBodiesNear(cx, cy, R, function(dx, dy, d)
        local f  = 1 - d / R
        local nx, ny = dx / d, dy / d
        return -ny * 520 * dt * f - nx * 150 * dt * f,
                nx * 520 * dt * f - ny * 150 * dt * f - 260 * dt * f
    end)
end

local shock = nil   -- { x, y, r }
local function UpdateShock(dt)
    if not shock then return end
    shock.r = shock.r + 950 * dt
    local band = 45
    ForBodiesNear(shock.x, shock.y, shock.r + band, function(dx, dy, d)
        local off = math.abs(d - shock.r)
        if off > band then return nil end
        local push = 22 * (1 - off / band)
        return dx / d * push, dy / d * push - 6
    end)
    if shock.r > 950 then shock = nil end
end

-- ---------------------------------------------------------------
-- Input. A human and the autopilot make the same table of values.
-- ---------------------------------------------------------------
local lastMouseX, lastMouseY = 0, 0
local spaceWasDown = false

local function ReadHuman()
    local m = Mouse.Position()
    local active = math.abs(m.x - lastMouseX) > 2 or math.abs(m.y - lastMouseY) > 2
    lastMouseX, lastMouseY = m.x, m.y

    local space = Keyboard.IsDown(Key.Space)
    local inp = {
        x = m.x, y = m.y,
        spawn   = Mouse.IsDown(MouseButton.Left),
        attract = Mouse.IsDown(MouseButton.Right),
        plow    = Mouse.IsDown(MouseButton.Middle),
        tornado = Keyboard.IsDown(Key.T),
        shock   = space and not spaceWasDown,
    }
    spaceWasDown = space

    if inp.spawn or inp.attract or inp.plow or inp.tornado or space then
        active = true
    end
    return inp, active
end

local auto = { clock = 0, prevCycle = 0, idle = 0 }

local function Director(dt)
    auto.clock = auto.clock + dt
    local t = auto.clock % 24
    local sweepX = W / 2 + math.sin(auto.clock * 1.1) * W * 0.35

    local inp = { x = W / 2, y = H * 0.55, spawn = false, attract = false,
                  plow = false, tornado = false, shock = false }

    if t < 8 then                      -- rain from a moving point at the top
        inp.x, inp.y, inp.spawn = sweepX, 40, true
    elseif t < 11 then                 -- black hole gathers the bodies
        inp.attract = true
    elseif t < 19 then                 -- plow moves in a loop
        inp.plow = true
        inp.x = W / 2 + math.cos(auto.clock * 1.2) * W * 0.30
        inp.y = H * 0.62 + math.sin(auto.clock * 1.8) * H * 0.15
    else                               -- tornado
        inp.tornado = true
        inp.y = H * 0.75
    end

    if auto.prevCycle < 11 and t >= 11 then
        inp.shock = true
        inp.x, inp.y = W / 2, H * 0.55
    end
    auto.prevCycle = t

    return inp
end

-- ---------------------------------------------------------------
-- Main update. The engine calls this function.
-- ---------------------------------------------------------------
local elapsed    = 0
local titleTimer = 0

local function AnimateStaticParts()
    for _, wheel in ipairs(wheels) do
        local count = #wheel.spokes
        for i, spoke in ipairs(wheel.spokes) do
            local a = (i / count) * 6.2832 + elapsed * wheel.speed
            spoke:SetPosition(vec2f(wheel.cx + math.cos(a) * wheel.radius,
                                    wheel.cy + math.sin(a) * wheel.radius))
        end
    end

    local sweepRange = W / 2 - WALL - 130
    sweeper:SetPosition(vec2f(W / 2 + math.sin(elapsed * 0.9) * sweepRange, SWEEPER_Y))
end

function update(dt)
    elapsed = elapsed + dt

    -- shape keys
    if Keyboard.IsDown(Key.Num1) then shapeMode = 1 end
    if Keyboard.IsDown(Key.Num2) then shapeMode = 2 end
    if Keyboard.IsDown(Key.Num3) then shapeMode = 3 end

    -- choose the input source
    local human, active = ReadHuman()
    if active then auto.idle = 0 else auto.idle = auto.idle + dt end

    local autoOn = CONFIG.AUTO_DEMO and auto.idle > CONFIG.AUTO_IDLE_SECONDS
    local inp = autoOn and Director(dt) or human

    AnimateStaticParts()

    -- pour
    if inp.spawn then
        spawnAcc = spawnAcc + CONFIG.SPAWN_RATE * dt
        while spawnAcc >= 1 do
            SpawnBody(inp.x + math.random(-12, 12), inp.y + math.random(-12, 12))
            spawnAcc = spawnAcc - 1
        end
    else
        spawnAcc = 0
    end

    -- forces
    if inp.attract then BlackHole(inp.x, inp.y, dt) end
    if inp.tornado then Tornado(inp.x, inp.y, dt) end
    if inp.shock   then shock = { x = inp.x, y = inp.y, r = 0 } end
    UpdateShock(dt)

    -- plow
    if inp.plow then
        plow:SetPosition(vec2f(inp.x, inp.y))
        plowParked = false
    elseif not plowParked then
        plow:SetPosition(vec2f(-1000, -1000))
        plowParked = true
    end

    -- title (a status line, 4 times per second)
    titleTimer = titleTimer - dt
    if titleTimer <= 0 then
        titleTimer = 0.25
        local shapeName = (shapeMode == 1 and "circles") or (shapeMode == 2 and "boxes") or "mixed"
        game_window:set_title(string.format(
            "Chaos Sandbox | bodies: %d/%d | shape: %s | %s | LMB pour  RMB black hole  MMB plow  Space shockwave  T tornado  1/2/3 shape",
            #bodies, CONFIG.MAX_BODIES, shapeName, autoOn and "AUTOPILOT (touch anything to take over)" or "manual"))
    end
end

print("[chaos_sandbox] Ready. Do nothing for " .. CONFIG.AUTO_IDLE_SECONDS .. " seconds to start the autopilot.")