-- ASTEROIDS: rotate, thrust, and shoot to clear each wave.
--
-- A / D or Left / Right: rotate
-- W / Up: thrust
-- Space: fire
-- P: pause
-- Enter: restart after game over
--
-- Text is represented by seven-segment digits because the Lua bindings do
-- not expose a text renderer. Asteroids and effects use reusable shape pools.

local W = math.floor(game_window.resolution.x)
local H = math.floor(game_window.resolution.y)
local world = world_id
local PI = math.pi
local TAU = PI * 2

local COLORS = {
    background = ColorRGB(10, 15, 25),
    star = ColorRGB(49, 66, 88),
    starBright = ColorRGB(91, 123, 153),
    panel = ColorRGB(18, 27, 41),
    rail = ColorRGB(45, 64, 86),
    dim = ColorRGB(32, 46, 64),
    rock = {
        ColorRGB(109, 133, 154),
        ColorRGB(137, 158, 175),
        ColorRGB(82, 105, 129),
        ColorRGB(165, 177, 182),
    },
    rockMark = ColorRGB(57, 78, 99),
    ship = ColorRGB(237, 247, 248),
    shipCore = ColorRGB(81, 220, 236),
    thrust = ColorRGB(255, 164, 83),
    bullet = ColorRGB(255, 226, 151),
    bulletGlow = ColorRGB(255, 160, 88),
    score = ColorRGB(255, 221, 130),
    wave = ColorRGB(102, 221, 240),
    life = ColorRGB(248, 124, 150),
    status = ColorRGB(23, 34, 50),
    statusAccent = ColorRGB(104, 221, 239),
    gameOver = ColorRGB(255, 113, 141),
}

local function Vec(x, y)
    return vec2f(x, y)
end

local function Rect(name, x, y, width, height, color)
    local entity = Entman.AddRect(name, world, Vec(x, y), Vec(width, height), color, true, false)
    assert(entity, "Failed to create rectangle entity: " .. name)
    return entity
end

local function Circle(name, x, y, radius, color)
    local entity = Entman.AddCircle(name, world, Vec(x, y), radius, color, true, false)
    assert(entity, "Failed to create circle entity: " .. name)
    return entity
end

local function Move(entity, x, y)
    entity:SetPosition(Vec(x, y))
end

local function Park(entity)
    Move(entity, -100, -100)
end

local function Clamp(value, low, high)
    return math.max(low, math.min(value, high))
end

local function Wrap(value, limit)
    if value < 0 then return value + limit end
    if value >= limit then return value - limit end
    return value
end

local function WrapDelta(delta, limit)
    if delta > limit * 0.5 then return delta - limit end
    if delta < -limit * 0.5 then return delta + limit end
    return delta
end

local function Rotate(x, y, angle)
    local c = math.cos(angle)
    local s = math.sin(angle)
    return x * c - y * s, x * s + y * c
end

local function DrawBackdrop()
    Rect("Asteroids_Background", W / 2, H / 2, W + 4, H + 4, COLORS.background)

    for i = 1, 84 do
        local x = math.random(16, math.max(16, W - 16))
        local y = math.random(82, math.max(82, H - 18))
        local radius = i % 9 == 0 and 2 or 1
        local color = radius == 2 and COLORS.starBright or COLORS.star
        Circle("Star", x, y, radius, color)
    end

    Rect("Playfield_Top_Rail", W / 2, 84, W - 40, 2, COLORS.dim)
    Rect("Playfield_Bottom_Rail", W / 2, H - 18, W - 40, 2, COLORS.dim)
    Rect("Playfield_Left_Rail", 20, H / 2, 2, H - 110, COLORS.dim)
    Rect("Playfield_Right_Rail", W - 20, H / 2, 2, H - 110, COLORS.dim)
end

DrawBackdrop()

local function MakeDigit(x, y, color)
    local placements = {
        { 0, -11, 10, 2.5 },
        { 6, -6, 2.5, 8 },
        { 6, 6, 2.5, 8 },
        { 0, 11, 10, 2.5 },
        { -6, 6, 2.5, 8 },
        { -6, -6, 2.5, 8 },
        { 0, 0, 10, 2.5 },
    }
    local segments = {}
    for i, placement in ipairs(placements) do
        segments[i] = {
            entity = Rect("HUD_Digit_Segment", -100, -100,
                placement[3], placement[4], color),
            dx = placement[1],
            dy = placement[2],
        }
    end
    return { x = x, y = y, segments = segments }
end

local DIGITS = {
    [0] = { 1, 2, 3, 4, 5, 6 },
    [1] = { 2, 3 },
    [2] = { 1, 2, 7, 5, 4 },
    [3] = { 1, 2, 7, 3, 4 },
    [4] = { 6, 7, 2, 3 },
    [5] = { 1, 6, 7, 3, 4 },
    [6] = { 1, 6, 7, 5, 3, 4 },
    [7] = { 1, 2, 3 },
    [8] = { 1, 2, 3, 4, 5, 6, 7 },
    [9] = { 1, 2, 3, 4, 6, 7 },
}

local function ShowDigit(digit, value)
    local lit = {}
    for _, segment in ipairs(DIGITS[value] or DIGITS[0]) do
        lit[segment] = true
    end
    for i, segment in ipairs(digit.segments) do
        if lit[i] then
            Move(segment.entity, digit.x + segment.dx, digit.y + segment.dy)
        else
            Park(segment.entity)
        end
    end
end

local function ShowNumber(digits, value)
    value = math.floor(Clamp(value, 0, 99999))
    for i, digit in ipairs(digits) do
        local divisor = 10 ^ (#digits - i)
        ShowDigit(digit, math.floor(value / divisor) % 10)
    end
end

local score = 0
local wave = 1
local lives = 3
local paused = false
local gameOver = false
local invulnerable = 0
local playerX = W / 2
local playerY = H / 2
local playerVX = 0
local playerVY = 0
local playerAngle = 0
local playerRadius = 13
local rotateSpeed = 3.8
local thrustPower = 310
local maxPlayerSpeed = 300
local fireCooldown = 0
local fireDelay = 0.17
local remainingRocks = 0

local scoreDigits = {}
local waveDigits = {}
local lifeIcons = {}
for i = 1, 5 do
    lifeIcons[i] = {}
end

local function UpdateHUD()
    ShowNumber(scoreDigits, score)
    ShowNumber(waveDigits, wave)
    for i, icon in ipairs(lifeIcons) do
        if i <= lives then
            Move(icon.nose, W - 120 + (i - 1) * 16, 38)
            Move(icon.left, W - 124 + (i - 1) * 16, 47)
            Move(icon.right, W - 116 + (i - 1) * 16, 47)
        else
            Park(icon.nose)
            Park(icon.left)
            Park(icon.right)
        end
    end
end

local rockTiers = {
    { radius = 35, pieces = 7, color = COLORS.rock[1], score = 30 },
    { radius = 22, pieces = 6, color = COLORS.rock[2], score = 20 },
    { radius = 13, pieces = 5, color = COLORS.rock[3], score = 10 },
}

local rocks = { {}, {}, {} }
local rockMarkColors = { COLORS.rockMark, COLORS.rock[3], COLORS.rock[1] }

local function MakeRock(tierIndex)
    local tier = rockTiers[tierIndex]
    local rock = {
        tier = tierIndex,
        radius = tier.radius,
        active = false,
        x = -100,
        y = -100,
        vx = 0,
        vy = 0,
        angle = 0,
        spin = 0,
        parts = {},
    }

    local phase = math.random() * TAU
    for i = 1, tier.pieces do
        local angle = phase + (i - 1) * TAU / tier.pieces
        local offset = tier.radius * (0.32 + math.random() * 0.15)
        local size = tier.radius * (0.49 + math.random() * 0.12)
        rock.parts[#rock.parts + 1] = {
            body = Circle("Asteroid_Fragment", -100, -100, size, tier.color),
            localX = math.cos(angle) * offset,
            localY = math.sin(angle) * offset,
        }
    end

    for i = 1, 3 do
        local angle = phase + i * TAU / 3 + 0.2
        local offset = tier.radius * 0.4
        rock.parts[#rock.parts + 1] = {
            body = Circle("Asteroid_Facet", -100, -100, tier.radius * 0.14,
                rockMarkColors[(i + tierIndex - 2) % #rockMarkColors + 1]),
            localX = math.cos(angle) * offset,
            localY = math.sin(angle) * offset,
        }
    end
    return rock
end

for i = 1, 7 do rocks[1][i] = MakeRock(1) end
for i = 1, 14 do rocks[2][i] = MakeRock(2) end
for i = 1, 28 do rocks[3][i] = MakeRock(3) end

local ship = {
    nose = Circle("Ship_Nose", -100, -100, 7, COLORS.ship),
    left = Circle("Ship_Left_Wing", -100, -100, 6, COLORS.ship),
    right = Circle("Ship_Right_Wing", -100, -100, 6, COLORS.ship),
    core = Circle("Ship_Core", -100, -100, 3, COLORS.shipCore),
    flame = {
        Circle("Thrust_Flame", -100, -100, 5, COLORS.thrust),
        Circle("Thrust_Flame", -100, -100, 4, COLORS.score),
        Circle("Thrust_Flame", -100, -100, 3, COLORS.ship),
    },
}

local bullets = {}
for i = 1, 36 do
    bullets[i] = {
        glow = Circle("Laser_Glow", -100, -100, 5, COLORS.bulletGlow),
        body = Circle("Laser", -100, -100, 2.5, COLORS.bullet),
        active = false,
        x = -100,
        y = -100,
        vx = 0,
        vy = 0,
        life = 0,
    }
end

local particles = {}
for i = 1, 24 do
    particles[i] = {
        body = Circle("Rock_Debris", -100, -100, math.random(2, 4), rockMarkColors[(i - 1) % #rockMarkColors + 1]),
        active = false,
        x = -100,
        y = -100,
        vx = 0,
        vy = 0,
        life = 0,
    }
end

Rect("HUD_Foreground_Panel", W / 2, 43, W - 36, 58, COLORS.panel)
Rect("HUD_Foreground_Rail", W / 2, 73, W - 60, 2, COLORS.rail)
Rect("HUD_Foreground_Left_Accent", 41, 43, 3, 37, COLORS.score)
Rect("HUD_Foreground_Right_Accent", W - 41, 43, 3, 37, COLORS.wave)
for i = 1, 5 do
    scoreDigits[i] = MakeDigit(87 + (i - 1) * 17, 43, COLORS.score)
end
waveDigits[1] = MakeDigit(W - 176, 43, COLORS.wave)
waveDigits[2] = MakeDigit(W - 158, 43, COLORS.wave)
for i = 1, 5 do
    lifeIcons[i] = {
        nose = Circle("Life_Nose", -100, -100, 4, COLORS.life),
        left = Circle("Life_Wing", -100, -100, 3, COLORS.life),
        right = Circle("Life_Wing", -100, -100, 3, COLORS.life),
    }
end

local statusPanel = Rect("Status_Panel", -100, -100, 164, 88, COLORS.status)
local statusAccent = Rect("Status_Accent", -100, -100, 112, 3, COLORS.statusAccent)
local pauseSymbol = {
    Rect("Pause_Bar", -100, -100, 6, 28, COLORS.statusAccent),
    Rect("Pause_Bar", -100, -100, 6, 28, COLORS.statusAccent),
}
local gameOverSymbol = {
    Rect("Game_Over_Bar", -100, -100, 38, 4, COLORS.gameOver),
    Rect("Game_Over_Bar", -100, -100, 38, 4, COLORS.gameOver),
    Rect("Game_Over_Bar", -100, -100, 4, 38, COLORS.gameOver),
}

local function UpdateStatus()
    if paused or gameOver then
        Move(statusPanel, W / 2, H / 2)
        Move(statusAccent, W / 2, H / 2 - 35)
    else
        Park(statusPanel)
        Park(statusAccent)
    end

    for i, bar in ipairs(pauseSymbol) do
        if paused and not gameOver then
            Move(bar, W / 2 + (i == 1 and -10 or 10), H / 2)
        else
            Park(bar)
        end
    end
    for i, bar in ipairs(gameOverSymbol) do
        if gameOver then
            local positions = {
                { W / 2, H / 2 - 17 },
                { W / 2, H / 2 + 17 },
                { W / 2, H / 2 },
            }
            Move(bar, positions[i][1], positions[i][2])
        else
            Park(bar)
        end
    end
end

local function UpdateShipVisual(thrusting)
    local noseX, noseY = Rotate(0, -15, playerAngle)
    local leftX, leftY = Rotate(-11, 12, playerAngle)
    local rightX, rightY = Rotate(11, 12, playerAngle)
    Move(ship.nose, playerX + noseX, playerY + noseY)
    Move(ship.left, playerX + leftX, playerY + leftY)
    Move(ship.right, playerX + rightX, playerY + rightY)
    Move(ship.core, playerX, playerY)

    for i, flame in ipairs(ship.flame) do
        if thrusting and not gameOver then
            local distance = 15 + i * 7 + math.random() * 4
            local x, y = Rotate(math.random(-3, 3), distance, playerAngle)
            Move(flame, playerX + x, playerY + y)
        else
            Park(flame)
        end
    end

    if invulnerable > 0 and math.floor(invulnerable * 12) % 2 == 0 then
        Park(ship.nose)
        Park(ship.left)
        Park(ship.right)
        Park(ship.core)
    end
end

local function DrawRock(rock)
    for _, part in ipairs(rock.parts) do
        local dx, dy = Rotate(part.localX, part.localY, rock.angle)
        Move(part.body, rock.x + dx, rock.y + dy)
    end
end

local function FindFreeRock(tierIndex)
    for _, rock in ipairs(rocks[tierIndex]) do
        if not rock.active then return rock end
    end
    return nil
end

local function SetRock(rock, x, y, speed, angle)
    rock.x = x
    rock.y = y
    rock.angle = angle or math.random() * TAU
    rock.spin = (math.random() * 2 - 1) * (0.4 + (4 - rock.tier) * 0.12)
    local direction = math.random() * TAU
    rock.vx = math.cos(direction) * speed
    rock.vy = math.sin(direction) * speed
    rock.active = true
    DrawRock(rock)
    remainingRocks = remainingRocks + 1
end

local function SpawnWave()
    local count = math.min(7, 4 + wave - 1)
    local speed = math.min(100 + wave * 5, 210)
    local margin = 52
    for i = 1, count do
        local rock = FindFreeRock(1)
        if not rock then
            print("Asteroid pool is full; cannot spawn the complete wave.")
            break
        end

        local x, y
        local clear = false
        for attempt = 1, 10 do
            local side = math.random(1, 4)
            if side == 1 then
                x, y = math.random(margin, math.max(margin, W - margin)), margin
            elseif side == 2 then
                x, y = math.random(margin, math.max(margin, W - margin)), H - margin
            elseif side == 3 then
                x, y = margin, math.random(margin, math.max(margin, H - margin))
            else
                x, y = W - margin, math.random(margin, math.max(margin, H - margin))
            end
            local dx = WrapDelta(x - playerX, W)
            local dy = WrapDelta(y - playerY, H)
            if dx * dx + dy * dy > 180 * 180 then
                clear = true
                break
            end
        end
        if not clear then
            x = margin + (i - 1) * (W - margin * 2) / math.max(1, count - 1)
            y = margin
        end
        SetRock(rock, x, y, speed, math.random() * TAU)
    end
    UpdateHUD()
    print("Wave " .. tostring(wave) .. ": incoming asteroids.")
end

local function FindFreeBullet()
    for _, bullet in ipairs(bullets) do
        if not bullet.active then return bullet end
    end
    return nil
end

local function Fire()
    local bullet = FindFreeBullet()
    if not bullet then return end
    local dx = math.sin(playerAngle)
    local dy = -math.cos(playerAngle)
    bullet.active = true
    bullet.x = playerX + dx * 17
    bullet.y = playerY + dy * 17
    bullet.vx = playerVX + dx * 480
    bullet.vy = playerVY + dy * 480
    bullet.life = 1.35
end

local function SpawnDebris(x, y, sourceVX, sourceVY)
    for i = 1, 5 do
        for _, particle in ipairs(particles) do
            if not particle.active then
                local angle = math.random() * TAU
                local speed = math.random(35, 115)
                particle.active = true
                particle.x = x
                particle.y = y
                particle.vx = sourceVX * 0.25 + math.cos(angle) * speed
                particle.vy = sourceVY * 0.25 + math.sin(angle) * speed
                particle.life = 0.25 + math.random() * 0.35
                Move(particle.body, x, y)
                break
            end
        end
    end
end

local function DamageAsteroid(rock)
    rock.active = false
    for _, part in ipairs(rock.parts) do
        Park(part.body)
    end
    remainingRocks = remainingRocks - 1
    score = score + rockTiers[rock.tier].score
    SpawnDebris(rock.x, rock.y, rock.vx, rock.vy)

    if rock.tier < 3 then
        for i = 1, 2 do
            local child = FindFreeRock(rock.tier + 1)
            if child then
                SetRock(child, rock.x, rock.y,
                    math.min(math.sqrt(rock.vx * rock.vx + rock.vy * rock.vy) + 35, 250),
                    math.random() * TAU)
            end
        end
    end
    UpdateHUD()
end

local function ResetPlayer()
    playerX = W / 2
    playerY = H / 2
    playerVX = 0
    playerVY = 0
    playerAngle = 0
end

local function RestartGame()
    score = 0
    wave = 1
    lives = 3
    gameOver = false
    paused = false
    invulnerable = 1.7
    fireCooldown = 0
    remainingRocks = 0
    for tier = 1, #rocks do
        for _, rock in ipairs(rocks[tier]) do
            rock.active = false
            for _, part in ipairs(rock.parts) do
                Park(part.body)
            end
        end
    end
    for _, bullet in ipairs(bullets) do
        bullet.active = false
        Park(bullet.body)
        Park(bullet.glow)
    end
    for _, particle in ipairs(particles) do
        particle.active = false
        Park(particle.body)
    end
    ResetPlayer()
    UpdateHUD()
    UpdateStatus()
    SpawnWave()
end

UpdateHUD()
UpdateStatus()
ResetPlayer()
SpawnWave()

print("ASTEROIDS | A/D or Left/Right rotate | W/Up thrust | hold Space to fire | P pauses")
print("The ship and asteroids wrap around screen edges. Clear each wave to continue.")

function update(dt)
    dt = math.min(dt, 0.04)

    if gameOver then
        if Keyboard.IsPressed(Key.Enter) or Keyboard.IsPressed(Key.Space) then
            RestartGame()
        end
        return
    end

    if Keyboard.IsPressed(Key.P) then
        paused = not paused
        UpdateStatus()
    end
    if paused then return end

    invulnerable = math.max(0, invulnerable - dt)
    fireCooldown = math.max(0, fireCooldown - dt)

    local turn = Keyboard.Axis(Key.A, Key.D, 1)
        + Keyboard.Axis(Key.Left, Key.Right, 1)
    playerAngle = playerAngle + turn * rotateSpeed * dt
    local thrusting = Keyboard.IsDown(Key.W) or Keyboard.IsDown(Key.Up)
    if thrusting then
        playerVX = playerVX + math.sin(playerAngle) * thrustPower * dt
        playerVY = playerVY - math.cos(playerAngle) * thrustPower * dt
    end
    local damping = 0.992 ^ (dt * 60)
    playerVX = playerVX * damping
    playerVY = playerVY * damping
    local speed = math.sqrt(playerVX * playerVX + playerVY * playerVY)
    if speed > maxPlayerSpeed then
        playerVX = playerVX / speed * maxPlayerSpeed
        playerVY = playerVY / speed * maxPlayerSpeed
    end
    playerX = Wrap(playerX + playerVX * dt, W)
    playerY = Wrap(playerY + playerVY * dt, H)
    UpdateShipVisual(thrusting)

    if Keyboard.IsDown(Key.Space) and fireCooldown <= 0 then
        Fire()
        fireCooldown = fireDelay
    end

    for _, bullet in ipairs(bullets) do
        if bullet.active then
            bullet.x = Wrap(bullet.x + bullet.vx * dt, W)
            bullet.y = Wrap(bullet.y + bullet.vy * dt, H)
            bullet.life = bullet.life - dt
            if bullet.life <= 0 then
                bullet.active = false
                Park(bullet.body)
                Park(bullet.glow)
            else
                Move(bullet.glow, bullet.x, bullet.y)
                Move(bullet.body, bullet.x, bullet.y)
                for _, tier in ipairs(rocks) do
                    for _, rock in ipairs(tier) do
                        if rock.active then
                            local dx = WrapDelta(bullet.x - rock.x, W)
                            local dy = WrapDelta(bullet.y - rock.y, H)
                            local radius = rock.radius + 3
                            if dx * dx + dy * dy <= radius * radius then
                                bullet.active = false
                                Park(bullet.body)
                                Park(bullet.glow)
                                DamageAsteroid(rock)
                                break
                            end
                        end
                    end
                    if not bullet.active then break end
                end
            end
        end
    end

    for tierIndex, tier in ipairs(rocks) do
        for _, rock in ipairs(tier) do
            if rock.active then
                rock.x = Wrap(rock.x + rock.vx * dt, W)
                rock.y = Wrap(rock.y + rock.vy * dt, H)
                rock.angle = (rock.angle + rock.spin * dt) % TAU
                DrawRock(rock)

                if invulnerable <= 0 then
                    local dx = WrapDelta(playerX - rock.x, W)
                    local dy = WrapDelta(playerY - rock.y, H)
                    local radius = rock.radius + playerRadius
                    if dx * dx + dy * dy <= radius * radius then
                        lives = lives - 1
                        UpdateHUD()
                        if lives <= 0 then
                            gameOver = true
                            UpdateStatus()
                            print("Ship lost. Final score: " .. tostring(score) .. ". Press Enter to launch again.")
                            return
                        end
                        ResetPlayer()
                        invulnerable = 2
                        break
                    end
                end
            end
        end
    end

    for _, particle in ipairs(particles) do
        if particle.active then
            particle.life = particle.life - dt
            if particle.life <= 0 then
                particle.active = false
                Park(particle.body)
            else
                particle.x = Wrap(particle.x + particle.vx * dt, W)
                particle.y = Wrap(particle.y + particle.vy * dt, H)
                Move(particle.body, particle.x, particle.y)
            end
        end
    end

    if remainingRocks <= 0 then
        wave = wave + 1
        SpawnWave()
    end
end
