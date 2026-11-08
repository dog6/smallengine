-- star_catcher.lua  (version 2)
-- An arcade game: catch the falling stars, avoid the bombs, use the power-ups.
--
-- Controls
--   A / D or Left / Right arrows ..... move the paddle (it speeds up and slows down smoothly)
--   Hold the left mouse button ....... move the paddle toward the cursor
--   P ................................ pause / continue
--   Enter or R ....................... restart after "game over"
--
-- Falling objects
--   Gold star ........ 1 point (larger and more common)
--   Pale big star .... 5 points (larger and brighter)
--   Red bomb ......... lose a life (then 1.2 seconds of protection; the paddle blinks)
--   Green circle ..... extra life (maximum 5)
--   Cyan box ......... wide paddle for 10 seconds
--   Violet circle .... slow motion for 6 seconds
--   Orange box ....... magnet for 8 seconds (stars fly to the paddle)
--
-- Scoring
--   Each star caught adds to the combo. Every 5 stars add 1 to the multiplier (maximum x5).
--   A missed star or a bomb sets the combo to zero.
--   Every 30 points you reach the next level, and the game gets faster.
--
-- Screen (there is no text function in the bindings, so the HUD is made of entities)
--   Top right ........ score (seven-segment digits)
--   Top left ......... lives (green), combo progress (gold), power timers (cyan, violet, orange)
--
-- This script uses only functions from the Lua bindings reference.
-- Every object is a static body that the script moves with SetPosition.
-- Load only ONE script at a time that defines update(dt).

local CONFIG = {
    UNITS         = "meters",  -- "meters" or "pixels" (what the entity factory receives)

    PADDLE_W      = 120,       -- all sizes are in pixels
    PADDLE_W_WIDE = 200,
    PADDLE_H      = 20,
    PADDLE_SPEED  = 650,       -- pixels per second
    PADDLE_ACCEL  = 5200,      -- pixels per second, each second

    START_LIVES   = 3,
    MAX_LIVES     = 5,
    BASE_FALL     = 340,       -- faster starting fall speed (pixels per second)
    INVULN_SECONDS = 1.2,
    MAGNET_RADIUS = 260,
    POINTS_PER_LEVEL = 30,

    POWER_SECONDS = { wide = 10, slow = 6, magnet = 8 },

    BACKGROUND_STARS = 90,
    PARTICLES_PER_COLOR = 32,
    SCORE_DIGITS  = 5,
}

-- ---------------------------------------------------------------
-- Unit helpers. The game logic uses pixels. These functions convert
-- the values only when they go to the entity factory.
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

local function MakeCircle(name, x, y, radius, color)
    local e = Entman.AddCircle(name, world_id, Vec(x, y), Len(radius), color, true, USE_METERS)
    assert(e, "Could not create entity " .. name)
    return e
end

local function MakeRect(name, x, y, w, h, color)
    local e = Entman.AddRect(name, world_id, Vec(x, y), Vec(w, h), color, true, USE_METERS)
    assert(e, "Could not create entity " .. name)
    return e
end

-- ---------------------------------------------------------------
-- World values
-- ---------------------------------------------------------------
local W = math.floor(game_window.resolution.x)
local H = math.floor(game_window.resolution.y)

local PARK_X, PARK_Y = -1000, -1000     -- hidden objects wait here (outside the screen)
local PADDLE_Y       = H - 70

local function Park(entity)
    entity:SetPosition(vec2f(PARK_X, PARK_Y))
end

local function Sign(v)
    if v > 0 then return 1 elseif v < 0 then return -1 end
    return 0
end

-- ---------------------------------------------------------------
-- Definitions
-- ---------------------------------------------------------------
-- size = radius for a circle, side length for a rectangle (pixels)
local KINDS = {
    star    = { shape = "circle", size = 17, color = ColorRGB(255, 215, 0),   count = 28, burst = "gold"   },
    bigstar = { shape = "circle", size = 23, color = ColorRGB(255, 250, 190), count = 6,  burst = "gold"   },
    bomb    = { shape = "rect",   size = 28, color = ColorRGB(235, 50, 50),   count = 14, burst = "red"    },
    heart   = { shape = "circle", size = 14, color = ColorRGB(70, 220, 90),   count = 4,  burst = "green"  },
    wide    = { shape = "rect",   size = 26, color = ColorRGB(80, 220, 255),  count = 4,  burst = "cyan"   },
    slow    = { shape = "circle", size = 15, color = ColorRGB(170, 100, 255), count = 4,  burst = "violet" },
    magnet  = { shape = "rect",   size = 26, color = ColorRGB(255, 140, 40),  count = 4,  burst = "orange" },
}
local KIND_ORDER = { "star", "bigstar", "bomb", "heart", "wide", "slow", "magnet" }

local BURST_COLORS = {
    gold   = ColorRGB(255, 215, 0),
    red    = ColorRGB(235, 50, 50),
    green  = ColorRGB(70, 220, 90),
    cyan   = ColorRGB(80, 220, 255),
    violet = ColorRGB(170, 100, 255),
    orange = ColorRGB(255, 140, 40),
}
local BURST_ORDER = { "gold", "red", "green", "cyan", "violet", "orange" }

-- ---------------------------------------------------------------
-- Create the entities. The creation order is the draw order.
-- ---------------------------------------------------------------

-- 1. Background
local backdrop = {}
for i = 1, CONFIG.BACKGROUND_STARS do
    local shade = math.random(60, 110)
    backdrop[i] = {
        e     = MakeCircle("Backdrop_" .. i, 0, 0, math.random(2, 3), ColorRGB(shade, shade, shade + 30)),
        x     = math.random(0, W),
        y     = math.random(0, H),
        speed = math.random(15, 60),
    }
end

MakeRect("Floor", W / 2, H - 10, W, 20, ColorRGB(60, 60, 75))

-- 2. Falling objects
local allItems    = {}
local itemsByKind = {}
for _, kind in ipairs(KIND_ORDER) do
    local def = KINDS[kind]
    itemsByKind[kind] = {}
    for i = 1, def.count do
        local name = kind .. "_" .. i
        local e
        local half
        if def.shape == "circle" then
            e    = MakeCircle(name, PARK_X, PARK_Y, def.size, def.color)
            half = def.size
        else
            e    = MakeRect(name, PARK_X, PARK_Y, def.size, def.size, def.color)
            half = def.size / 2
        end
        local item = { kind = kind, e = e, x = 0, y = 0, vx = 0, vy = 0, active = false, hx = half, hy = half }
        itemsByKind[kind][i] = item
        allItems[#allItems + 1] = item
    end
end

-- 3. Paddles (two entities, because an entity cannot change its size)
local paddleNormal = MakeRect("PaddleNormal", PARK_X, PARK_Y,
    CONFIG.PADDLE_W, CONFIG.PADDLE_H, ColorRGB(80, 220, 255))
local paddleWide = MakeRect("PaddleWide", PARK_X, PARK_Y,
    CONFIG.PADDLE_W_WIDE, CONFIG.PADDLE_H, ColorRGB(120, 240, 255))

-- 4. Particles
local particlePools = {}
local allParticles  = {}
for _, burst in ipairs(BURST_ORDER) do
    particlePools[burst] = {}
    for i = 1, CONFIG.PARTICLES_PER_COLOR do
        local p = {
            e = MakeCircle("Spark_" .. burst .. "_" .. i, PARK_X, PARK_Y, 3, BURST_COLORS[burst]),
            x = 0, y = 0, vx = 0, vy = 0, life = 0, active = false,
        }
        particlePools[burst][i] = p
        allParticles[#allParticles + 1] = p
    end
end

-- 5. HUD: rows of "pips" (small shapes that are shown or hidden)
local function MakePipRow(prefix, count, x0, y0, step, makePip)
    local row = { pips = {}, x0 = x0, y0 = y0, step = step, shown = 0 }
    for i = 1, count do
        row.pips[i] = makePip(prefix .. "_" .. i)
    end
    return row
end

local function SetPips(row, n)
    n = math.max(0, math.min(#row.pips, math.floor(n)))
    if row.shown == n then return end
    for i, pip in ipairs(row.pips) do
        if i <= n then
            pip:SetPosition(vec2f(row.x0 + (i - 1) * row.step, row.y0))
        else
            Park(pip)
        end
    end
    row.shown = n
end

local function CircleMaker(radius, color)
    return function(name) return MakeCircle(name, PARK_X, PARK_Y, radius, color) end
end

local function RectMaker(w, h, color)
    return function(name) return MakeRect(name, PARK_X, PARK_Y, w, h, color) end
end

local livesRow  = MakePipRow("Life",   CONFIG.MAX_LIVES, 30, 30, 24, CircleMaker(8, ColorRGB(70, 220, 90)))
local comboRow  = MakePipRow("Combo",  5,                30, 54, 16, CircleMaker(5, ColorRGB(255, 215, 0)))
local wideRow   = MakePipRow("PWide",  8,                30, 74, 14, RectMaker(10, 6, ColorRGB(80, 220, 255)))
local slowRow   = MakePipRow("PSlow",  8,                30, 86, 14, RectMaker(10, 6, ColorRGB(170, 100, 255)))
local magnetRow = MakePipRow("PMagnet", 8,               30, 98, 14, RectMaker(10, 6, ColorRGB(255, 140, 40)))

-- Seven-segment score display
-- Segment order: 1=top, 2=top right, 3=bottom right, 4=bottom, 5=bottom left, 6=top left, 7=middle
local SEG_L, SEG_T = 14, 5
local SEG_OFFSET = {
    { 0,           -SEG_L,       true  },
    { SEG_L / 2,   -SEG_L / 2,   false },
    { SEG_L / 2,    SEG_L / 2,   false },
    { 0,            SEG_L,       true  },
    { -SEG_L / 2,   SEG_L / 2,   false },
    { -SEG_L / 2,  -SEG_L / 2,   false },
    { 0,            0,           true  },
}
local DIGIT_PATTERN = {
    [0] = { 1, 1, 1, 1, 1, 1, 0 },
    [1] = { 0, 1, 1, 0, 0, 0, 0 },
    [2] = { 1, 1, 0, 1, 1, 0, 1 },
    [3] = { 1, 1, 1, 1, 0, 0, 1 },
    [4] = { 0, 1, 1, 0, 0, 1, 1 },
    [5] = { 1, 0, 1, 1, 0, 1, 1 },
    [6] = { 1, 0, 1, 1, 1, 1, 1 },
    [7] = { 1, 1, 1, 0, 0, 0, 0 },
    [8] = { 1, 1, 1, 1, 1, 1, 1 },
    [9] = { 1, 1, 1, 1, 0, 1, 1 },
}

local scoreDigits = {}
for d = 1, CONFIG.SCORE_DIGITS do
    local digit = {
        cx = W - 40 - (CONFIG.SCORE_DIGITS - d) * 34,
        cy = 40,
        segs = {},
        lit  = {},
    }
    for s = 1, 7 do
        local horizontal = SEG_OFFSET[s][3]
        digit.segs[s] = MakeRect("Digit_" .. d .. "_" .. s, PARK_X, PARK_Y,
            horizontal and SEG_L or SEG_T, horizontal and SEG_T or SEG_L,
            ColorRGB(240, 240, 255))
        digit.lit[s] = false
    end
    scoreDigits[d] = digit
end

local displayedScore = -1
local function DrawScore(score)
    if displayedScore == score then return end
    displayedScore = score

    local value = math.min(score, 10 ^ CONFIG.SCORE_DIGITS - 1)
    for d = 1, CONFIG.SCORE_DIGITS do
        local digitValue = math.floor(value / 10 ^ (CONFIG.SCORE_DIGITS - d)) % 10
        local pattern    = DIGIT_PATTERN[digitValue]
        local digit      = scoreDigits[d]
        for s = 1, 7 do
            local want = (pattern[s] == 1)
            if want ~= digit.lit[s] then
                digit.lit[s] = want
                if want then
                    digit.segs[s]:SetPosition(vec2f(digit.cx + SEG_OFFSET[s][1],
                                                    digit.cy + SEG_OFFSET[s][2]))
                else
                    Park(digit.segs[s])
                end
            end
        end
    end
end

-- ---------------------------------------------------------------
-- Game state
-- ---------------------------------------------------------------
local state          = "playing"   -- "playing", "paused", or "gameover"
local score          = 0
local combo          = 0
local best           = 0
local lives          = CONFIG.START_LIVES
local elapsed        = 0
local spawnTimer     = 0
local invuln         = 0
local lastLevel      = 1
local powers         = { wide = 0, slow = 0, magnet = 0 }
local POWER_NAMES    = { "wide", "slow", "magnet" }

local paddleX        = W / 2
local paddleVx       = 0
local paddleIsWide   = false

local pauseWasDown   = false
local restartWasDown = false
local titleDirty     = true

local function PaddleWidth()
    return paddleIsWide and CONFIG.PADDLE_W_WIDE or CONFIG.PADDLE_W
end

local function Multiplier()
    return math.min(1 + math.floor(combo / 5), 5)
end

local function Level()
    return 1 + math.floor(score / CONFIG.POINTS_PER_LEVEL)
end

local function Difficulty()
    -- 1.0 at the start. It grows with time and with the level. The maximum is 4.5.
    return 1 + math.min(elapsed / 90 + (Level() - 1) * 0.3, 3.5)
end

local function SetTitle()
    if state == "gameover" then
        game_window:set_title(string.format(
            "GAME OVER  |  Score: %d  |  Best: %d  |  Press Enter or R to play again",
            score, best))
    elseif state == "paused" then
        game_window:set_title(string.format(
            "PAUSED  |  Score: %d  |  Press P to continue", score))
    else
        game_window:set_title(string.format(
            "Star Catcher  |  Score: %d  |  Level: %d  |  Multiplier: x%d  |  Lives: %d  |  Best: %d",
            score, Level(), Multiplier(), lives, best))
    end
    titleDirty = false
end

-- ---------------------------------------------------------------
-- Particles
-- ---------------------------------------------------------------
local function EmitBurst(burst, x, y, count, speed)
    local pool = particlePools[burst]
    local emitted = 0
    for _, p in ipairs(pool) do
        if not p.active then
            local angle = math.random() * 6.2832
            local s     = (0.4 + 0.6 * math.random()) * (speed or 260)
            p.active = true
            p.x, p.y = x, y
            p.vx = math.cos(angle) * s
            p.vy = math.sin(angle) * s - 120
            p.life = 0.5 + 0.4 * math.random()
            p.e:SetPosition(vec2f(x, y))
            emitted = emitted + 1
            if emitted >= count then return end
        end
    end
end

local function UpdateParticles(dt)
    for _, p in ipairs(allParticles) do
        if p.active then
            p.vy   = p.vy + 620 * dt
            p.x    = p.x + p.vx * dt
            p.y    = p.y + p.vy * dt
            p.life = p.life - dt
            if p.life <= 0 or p.y > H + 20 then
                p.active = false
                Park(p.e)
            else
                p.e:SetPosition(vec2f(p.x, p.y))
            end
        end
    end
end

-- ---------------------------------------------------------------
-- Falling objects
-- ---------------------------------------------------------------
local function Deactivate(item)
    item.active = false
    Park(item.e)
end

local function ClearItems()
    for _, item in ipairs(allItems) do
        if item.active then Deactivate(item) end
    end
end

local function PickKind()
    local d = Difficulty()
    if math.random() < math.min(0.14 + 0.05 * d, 0.38) then
        return "bomb"
    end
    if math.random() < 0.10 then
        local choices = { "wide", "slow", "magnet" }
        if lives < CONFIG.MAX_LIVES then choices[#choices + 1] = "heart" end
        return choices[math.random(#choices)]
    end
    if math.random() < 0.06 then
        return "bigstar"
    end
    return "star"
end

local function SpawnItem()
    local kind = PickKind()
    local d    = Difficulty()
    for _, item in ipairs(itemsByKind[kind]) do
        if not item.active then
            item.active = true
            item.x      = math.random(40, W - 40)
            item.y      = -30
            item.vx     = (math.random() * 2 - 1) * (kind == "bomb" and 95 or 65)
            item.vy     = CONFIG.BASE_FALL * (0.9 + 0.3 * d) * (0.8 + 0.4 * math.random())
            item.e:SetPosition(vec2f(item.x, item.y))
            return
        end
    end
end

local function Overlaps(item)
    return math.abs(item.x - paddleX) <= PaddleWidth() / 2 + item.hx
       and math.abs(item.y - PADDLE_Y) <= CONFIG.PADDLE_H / 2 + item.hy
end

local function IsStar(item)
    return item.kind == "star" or item.kind == "bigstar"
end

-- ---------------------------------------------------------------
-- Rules
-- ---------------------------------------------------------------
local function AddScore(points)
    score = score + points * Multiplier()
    titleDirty = true
end

local function GameOver()
    state   = "gameover"
    best    = math.max(best, score)
    invuln  = 0
    ClearItems()
    EmitBurst("red", paddleX, PADDLE_Y, 24, 420)
    titleDirty = true
end

local function Hit()
    if invuln > 0 then return end
    combo  = 0
    lives  = lives - 1
    invuln = CONFIG.INVULN_SECONDS
    EmitBurst("red", paddleX, PADDLE_Y, 24, 420)
    titleDirty = true
    if lives <= 0 then GameOver() end
end

local function Catch(item)
    local kind = item.kind
    EmitBurst(KINDS[kind].burst, item.x, item.y, (kind == "bomb") and 18 or 12)

    if kind == "star" then
        combo = combo + 1
        AddScore(1)
    elseif kind == "bigstar" then
        combo = combo + 1
        AddScore(5)
    elseif kind == "bomb" then
        Hit()
    elseif kind == "heart" then
        lives = math.min(CONFIG.MAX_LIVES, lives + 1)
        titleDirty = true
    else
        -- "wide", "slow", or "magnet"
        powers[kind] = CONFIG.POWER_SECONDS[kind]
    end
    titleDirty = true
end

local function UpdateItems(dt)
    local speedScale = (powers.slow > 0) and 0.5 or 1.0

    for _, item in ipairs(allItems) do
        if item.active then
            item.y = item.y + item.vy * speedScale * dt
            item.x = item.x + item.vx * speedScale * dt
            if item.x < item.hx then
                item.x = item.hx
                item.vx = math.abs(item.vx)
            elseif item.x > W - item.hx then
                item.x = W - item.hx
                item.vx = -math.abs(item.vx)
            end

            -- Magnet: stars fly to the paddle
            if powers.magnet > 0 and IsStar(item) then
                local dx   = paddleX - item.x
                local dy   = PADDLE_Y - item.y
                local dist = math.sqrt(dx * dx + dy * dy)
                if dist < CONFIG.MAGNET_RADIUS and dist > 1 then
                    local pull = 520 * dt * (1.2 - dist / CONFIG.MAGNET_RADIUS)
                    item.x = item.x + dx / dist * pull
                    item.y = item.y + dy / dist * pull
                end
            end

            if Overlaps(item) then
                Deactivate(item)
                Catch(item)
                if state ~= "playing" then return end
            elseif item.y > H + 40 then
                Deactivate(item)
                if IsStar(item) then
                    combo = 0
                    titleDirty = true
                end
            else
                item.e:SetPosition(vec2f(item.x, item.y))
            end
        end
    end
end

-- ---------------------------------------------------------------
-- Paddle
-- ---------------------------------------------------------------
local function UpdatePaddle(dt)
    local half  = PaddleWidth() / 2
    local speed = CONFIG.PADDLE_SPEED

    if Mouse.IsDown(MouseButton.Left) then
        local target = Mouse.Position().x
        local diff   = target - paddleX
        local step   = speed * 1.6 * dt
        if math.abs(diff) <= step then
            paddleX = target
        else
            paddleX = paddleX + Sign(diff) * step
        end
        paddleVx = 0
    else
        local want = Keyboard.Axis(Key.A, Key.D, speed) + Keyboard.Axis(Key.Left, Key.Right, speed)
        want = math.max(-speed, math.min(speed, want))

        local dv      = want - paddleVx
        local maxStep = CONFIG.PADDLE_ACCEL * dt
        if math.abs(dv) <= maxStep then
            paddleVx = want
        else
            paddleVx = paddleVx + Sign(dv) * maxStep
        end
        paddleX = paddleX + paddleVx * dt
    end

    if paddleX < half then
        paddleX, paddleVx = half, 0
    elseif paddleX > W - half then
        paddleX, paddleVx = W - half, 0
    end
end

local function DrawPaddle()
    -- Change between the normal and the wide paddle
    local wantWide = powers.wide > 0
    if wantWide ~= paddleIsWide then
        Park(paddleIsWide and paddleWide or paddleNormal)
        paddleIsWide = wantWide
    end

    local active = paddleIsWide and paddleWide or paddleNormal

    -- The paddle blinks while it is protected
    if invuln > 0 and math.floor(invuln * 12) % 2 == 0 then
        Park(active)
    else
        active:SetPosition(vec2f(paddleX, PADDLE_Y))
    end
end

-- ---------------------------------------------------------------
-- Timers and HUD
-- ---------------------------------------------------------------
local function UpdateTimers(dt)
    for _, name in ipairs(POWER_NAMES) do
        if powers[name] > 0 then
            powers[name] = math.max(0, powers[name] - dt)
        end
    end
    if invuln > 0 then
        invuln = math.max(0, invuln - dt)
    end
end

local function RefreshHud()
    SetPips(livesRow, lives)
    SetPips(comboRow, (combo <= 0) and 0 or ((combo - 1) % 5 + 1))
    SetPips(wideRow,   math.ceil(powers.wide   / CONFIG.POWER_SECONDS.wide   * 8))
    SetPips(slowRow,   math.ceil(powers.slow   / CONFIG.POWER_SECONDS.slow   * 8))
    SetPips(magnetRow, math.ceil(powers.magnet / CONFIG.POWER_SECONDS.magnet * 8))
    DrawScore(score)
end

local function UpdateBackdrop(dt)
    for _, s in ipairs(backdrop) do
        s.y = s.y + s.speed * dt
        if s.y > H + 5 then
            s.y = -5
            s.x = math.random(0, W)
        end
        s.e:SetPosition(vec2f(s.x, s.y))
    end
end

-- ---------------------------------------------------------------
-- Restart and pause
-- ---------------------------------------------------------------
local function Restart()
    state      = "playing"
    score      = 0
    combo      = 0
    lives      = CONFIG.START_LIVES
    elapsed    = 0
    spawnTimer = 0
    invuln     = 0
    lastLevel  = 1
    paddleX    = W / 2
    paddleVx   = 0

    for _, name in ipairs(POWER_NAMES) do powers[name] = 0 end
    ClearItems()
    titleDirty = true
end

local function TogglePause()
    if state == "playing" then
        state = "paused"
    elseif state == "paused" then
        state = "playing"
    else
        return
    end
    titleDirty = true
end

-- ---------------------------------------------------------------
-- Main update. The engine calls this function.
-- ---------------------------------------------------------------
function update(dt)
    local pauseDown = Keyboard.IsDown(Key.P)
    if pauseDown and not pauseWasDown then TogglePause() end
    pauseWasDown = pauseDown

    if state ~= "paused" then
        UpdateBackdrop(dt)
        UpdateParticles(dt)
    end

    if state == "playing" then
        elapsed = elapsed + dt

        UpdateTimers(dt)
        UpdatePaddle(dt)

        local speedScale = (powers.slow > 0) and 0.5 or 1.0
        spawnTimer = spawnTimer - dt * speedScale
        if spawnTimer <= 0 then
            SpawnItem()
            spawnTimer = math.max(0.16, 0.48 / Difficulty())
        end

        UpdateItems(dt)

        -- New level
        local level = Level()
        if level > lastLevel then
            lastLevel = level
            EmitBurst("cyan", W / 2, 90, 24, 380)
            titleDirty = true
        end

    elseif state == "gameover" then
        local down = Keyboard.AnyDown(Key.Enter, Key.R)
        if down and not restartWasDown then
            Restart()
        end
    end

    restartWasDown = Keyboard.AnyDown(Key.Enter, Key.R)

    DrawPaddle()
    RefreshHud()
    if titleDirty then SetTitle() end
end

game_window:set_vsync(true)
SetTitle()
print("[star_catcher] Ready. Move with A/D or the arrow keys. P = pause.")