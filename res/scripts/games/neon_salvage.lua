-- Neon Salvage: a small, endlessly replayable top-down survival shooter.
--
-- Move: WASD / arrow keys
-- Upgrades: 1 move speed, 2 health, 3 fire rate, 4 spread shots
-- Restart after defeat: Enter or Space
--
-- The Lua bindings do not expose text drawing or entity removal, so the HUD
-- uses simple bars and upgrade pips, and gameplay entities are recycled.

local W = math.floor(game_window.resolution.x)
local H = math.floor(game_window.resolution.y)
local world = world_id

local COLORS = {
    background = ColorRGB(15, 21, 29),
    floorMark = ColorRGB(25, 34, 43),
    floorLight = ColorRGB(31, 42, 51),
    panel = ColorRGB(22, 30, 39),
    panelEdge = ColorRGB(47, 60, 69),
    shadow = ColorRGB(7, 10, 14),
    player = ColorRGB(245, 248, 242),
    enemy = ColorRGB(72, 196, 119),
    bullet = ColorRGB(255, 75, 82),
    coin = ColorRGB(255, 197, 83),
    health = ColorRGB(242, 89, 99),
    speed = ColorRGB(96, 193, 255),
    fire = ColorRGB(255, 153, 94),
    spread = ColorRGB(193, 143, 255),
    muted = ColorRGB(52, 65, 73),
}

local function Vec(x, y)
    return vec2f(x, y)
end

local function Rect(name, x, y, width, height, color)
    return Entman.AddRect(name, world, Vec(x, y), Vec(width, height), color, true, false)
end

local function Circle(name, x, y, radius, color)
    return Entman.AddCircle(name, world, Vec(x, y), radius, color, true, false)
end

local function Move(entity, x, y)
    entity:SetPosition(Vec(x, y))
end

local function Clamp(value, low, high)
    return math.max(low, math.min(value, high))
end

local function Park(entity)
    Move(entity, -100, -100)
end

local function DistanceSquared(ax, ay, bx, by)
    local dx = ax - bx
    local dy = ay - by
    return dx * dx + dy * dy
end

local function MakeArena()
    Rect("Salvage_Arena", W / 2, H / 2, W + 4, H + 4, COLORS.background)

    -- Randomly scatter quiet ground marks to give the arena a generated,
    -- textured floor without obscuring bullets or actors.
    for i = 1, 74 do
        local x = math.random(24, math.max(24, W - 24))
        local y = math.random(24, math.max(24, H - 24))
        local width = math.random(10, 38)
        local height = math.random(3, 7)
        local color = math.random() < 0.35 and COLORS.floorLight or COLORS.floorMark
        Rect("Floor_Detail", x, y, width, height, color)
    end

    -- Fine perimeter marks frame the play space without adding solid walls.
    Rect("Arena_Top_Rail", W / 2, 20, W - 24, 2, COLORS.panelEdge)
    Rect("Arena_Bottom_Rail", W / 2, H - 20, W - 24, 2, COLORS.panelEdge)
    Rect("Arena_Left_Rail", 20, H / 2, 2, H - 40, COLORS.panelEdge)
    Rect("Arena_Right_Rail", W - 20, H / 2, 2, H - 40, COLORS.panelEdge)
end

MakeArena()

local centerX = W / 2
local centerY = H / 2
local playerSize = 26
local playerX = centerX
local playerY = centerY
local playerSpeed = 230
local maxHealth = 5
local health = maxHealth
local fireDelay = 0.48
local spreadLevel = 0
local currency = 0
local elapsed = 0
local spawnTimer = 0.8
local shotTimer = 0
local damageTimer = 0
local gameOver = false

local playerShadow = Rect("Player_Shadow", playerX + 4, playerY + 8, 34, 30, COLORS.shadow)
local player = Rect("Player", playerX, playerY, playerSize, playerSize, COLORS.player)

local enemies = {}
for i = 1, 24 do
    local shadow = Rect("Enemy_Shadow", -100, -100, 34, 28, COLORS.shadow)
    local body = Rect("Enemy", -100, -100, 25, 25, COLORS.enemy)
    enemies[i] = {
        shadow = shadow,
        body = body,
        active = false,
        x = -100,
        y = -100,
        health = 1,
        speed = 62,
    }
end

local bullets = {}
for i = 1, 96 do
    bullets[i] = {
        body = Circle("Red_Bullet", -100, -100, 4, COLORS.bullet),
        active = false,
        x = -100,
        y = -100,
        vx = 0,
        vy = 0,
        life = 0,
    }
end

local coins = {}
for i = 1, 24 do
    local shadow = Circle("Coin_Shadow", -100, -100, 7, COLORS.shadow)
    local body = Circle("Salvage_Coin", -100, -100, 5, COLORS.coin)
    coins[i] = { shadow = shadow, body = body, active = false, x = -100, y = -100 }
end

-- Minimal HUD: health, wallet, and four upgrade progress tracks.
local hud = {}
hud.top = Rect("HUD_Top", W / 2, 40, W - 40, 42, COLORS.panel)
hud.healthBack = Rect("HUD_Health_Back", 94, 40, 112, 8, COLORS.muted)
hud.walletBack = Rect("HUD_Wallet_Back", W - 111, 40, 116, 8, COLORS.muted)
hud.healthPips = {}
for i = 1, 10 do
    hud.healthPips[i] = Rect("HUD_Health_Pip", -100, -100, 7, 5, COLORS.health)
end
hud.walletPips = {}
for i = 1, 20 do
    hud.walletPips[i] = Rect("HUD_Wallet_Pip", -100, -100, 3, 5, COLORS.coin)
end

local shopWidth = 72
local shopGap = 9
local shopStartX = W / 2 - (shopWidth * 2 + shopGap * 1.5)
local shopItems = {
    { key = "1", color = COLORS.speed, level = 0 },
    { key = "2", color = COLORS.health, level = 0 },
    { key = "3", color = COLORS.fire, level = 0 },
    { key = "4", color = COLORS.spread, level = 0 },
}

for i, item in ipairs(shopItems) do
    local x = shopStartX + (i - 1) * (shopWidth + shopGap)
    item.panel = Rect("Upgrade_Card", x, H - 35, shopWidth, 34, COLORS.panel)
    item.edge = Rect("Upgrade_Accent", x, H - 50, shopWidth - 8, 2, item.color)
    item.track = Rect("Upgrade_Track", x, H - 28, 54, 4, COLORS.muted)
    item.pips = {}
    for level = 1, 5 do
        item.pips[level] = Rect("Upgrade_Level_Pip", -100, -100, 6, 3, item.color)
    end
end

local function UpdateHUD()
    for i, pip in ipairs(hud.healthPips) do
        if i <= health then
            Move(pip, 42 + (i - 1) * 10, 40)
        else
            Park(pip)
        end
    end

    for i, pip in ipairs(hud.walletPips) do
        if i <= currency then
            Move(pip, W - 163 + (i - 1) * 5.5, 40)
        else
            Park(pip)
        end
    end

    for i, item in ipairs(shopItems) do
        local x = shopStartX + (i - 1) * (shopWidth + shopGap)
        for level, pip in ipairs(item.pips) do
            if level <= item.level then
                Move(pip, x - 21 + (level - 1) * 10, H - 28)
            else
                Park(pip)
            end
        end
    end
end

local function FindFree(pool)
    for _, item in ipairs(pool) do
        if not item.active then return item end
    end
    return nil
end

local function FindNearestEnemy()
    local nearest = nil
    local nearestDistance = math.huge
    for _, enemy in ipairs(enemies) do
        if enemy.active then
            local distance = DistanceSquared(playerX, playerY, enemy.x, enemy.y)
            if distance < nearestDistance then
                nearest = enemy
                nearestDistance = distance
            end
        end
    end
    return nearest
end

local function FireAt(enemy)
    local dx = enemy.x - playerX
    local dy = enemy.y - playerY
    local length = math.sqrt(dx * dx + dy * dy)
    if length < 0.001 then return end
    dx = dx / length
    dy = dy / length

    local count = 1 + spreadLevel * 2
    local spread = math.rad(10 + spreadLevel * 5)
    for i = 1, count do
        local bullet = FindFree(bullets)
        if not bullet then return end

        local offset = count == 1 and 0 or ((i - 1) / (count - 1) - 0.5) * 2
        local angle = offset * spread
        local vx = dx * math.cos(angle) - dy * math.sin(angle)
        local vy = dx * math.sin(angle) + dy * math.cos(angle)

        bullet.active = true
        bullet.x = playerX + vx * 20
        bullet.y = playerY + vy * 20
        bullet.vx = vx * 520
        bullet.vy = vy * 520
        bullet.life = 1.5
        Move(bullet.body, bullet.x, bullet.y)
    end
end

local function SpawnEnemy()
    if gameOver then return end
    local enemy = FindFree(enemies)
    if not enemy then return end

    local angle = math.random() * math.pi * 2
    local minDistance = math.min(190, math.max(90, math.min(W, H) * 0.32))
    local distance = minDistance + math.random(0, 70)
    enemy.x = Clamp(playerX + math.cos(angle) * distance, 38, W - 38)
    enemy.y = Clamp(playerY + math.sin(angle) * distance, 78, H - 80)
    enemy.health = 1 + math.floor(elapsed / 35)
    enemy.speed = math.min(122, 62 + elapsed * 0.45)
    enemy.active = true
    Move(enemy.shadow, enemy.x + 4, enemy.y + 7)
    Move(enemy.body, enemy.x, enemy.y)
end

local function DropCoin(x, y)
    local coin = FindFree(coins)
    if not coin then return end
    coin.active = true
    coin.x = x
    coin.y = y
    Move(coin.shadow, x + 2, y + 4)
    Move(coin.body, x, y)
end

local function DamagePlayer()
    if damageTimer > 0 or gameOver then return end
    health = health - 1
    damageTimer = 0.8
    if health <= 0 then
        health = 0
        gameOver = true
        print("Salvage run ended. Press Enter or Space to restart.")
    end
end

local function BuyUpgrade(index)
    local item = shopItems[index]
    if not item then return end
    local cost = 4 + item.level * 3
    if currency < cost then return end
    if index == 2 and maxHealth >= 10 then
        print("Health upgrade is already at maximum.")
        return
    end
    if index ~= 2 and item.level >= 5 then
        print("That upgrade is already at maximum.")
        return
    end

    currency = currency - cost
    item.level = item.level + 1
    if index == 1 then
        playerSpeed = playerSpeed + 28
    elseif index == 2 then
        maxHealth = maxHealth + 1
        health = math.min(maxHealth, health + 2)
    elseif index == 3 then
        fireDelay = math.max(0.13, fireDelay * 0.82)
    else
        spreadLevel = spreadLevel + 1
    end
    print(string.format("Upgrade %d purchased for %d salvage.", index, cost))
    UpdateHUD()
end

local function Restart()
    playerX = centerX
    playerY = centerY
    health = maxHealth
    gameOver = false
    elapsed = 0
    damageTimer = 1
    spawnTimer = 0.6
    shotTimer = 0
    for _, enemy in ipairs(enemies) do
        enemy.active = false
        Park(enemy.body)
        Park(enemy.shadow)
    end
    for _, bullet in ipairs(bullets) do
        bullet.active = false
        Park(bullet.body)
    end
    for _, coin in ipairs(coins) do
        coin.active = false
        Park(coin.body)
        Park(coin.shadow)
    end
    Move(player, playerX, playerY)
    Move(playerShadow, playerX + 4, playerY + 8)
    UpdateHUD()
    print("New salvage run. Upgrades and currency retained.")
end

print("NEON SALVAGE | WASD / arrows move | Auto-fire is enabled")
print("Spend salvage: 1 speed, 2 health, 3 fire rate, 4 spread shots")
print("Collect gold salvage from green enemies. Press Enter or Space after defeat.")

function update(dt)
    dt = math.min(dt, 0.05)
    elapsed = elapsed + dt
    shotTimer = math.max(0, shotTimer - dt)
    damageTimer = math.max(0, damageTimer - dt)

    if gameOver then
        if Keyboard.IsPressed(Key.Enter) or Keyboard.IsPressed(Key.Space) then
            Restart()
        end
        return
    end

    if Keyboard.IsPressed(Key.Num1) then BuyUpgrade(1) end
    if Keyboard.IsPressed(Key.Num2) then BuyUpgrade(2) end
    if Keyboard.IsPressed(Key.Num3) then BuyUpgrade(3) end
    if Keyboard.IsPressed(Key.Num4) then BuyUpgrade(4) end

    local moveX = Keyboard.Axis(Key.A, Key.D, 1) + Keyboard.Axis(Key.Left, Key.Right, 1)
    local moveY = Keyboard.Axis(Key.W, Key.S, 1) + Keyboard.Axis(Key.Up, Key.Down, 1)
    if moveX ~= 0 and moveY ~= 0 then
        moveX = moveX * 0.70710678
        moveY = moveY * 0.70710678
    end

    playerX = Clamp(playerX + moveX * playerSpeed * dt, 35, W - 35)
    playerY = Clamp(playerY + moveY * playerSpeed * dt, 65, H - 72)
    Move(player, playerX, playerY)
    Move(playerShadow, playerX + 4, playerY + 8)

    spawnTimer = spawnTimer - dt
    local spawnDelay = math.max(0.42, 1.45 - elapsed * 0.008)
    if spawnTimer <= 0 then
        SpawnEnemy()
        spawnTimer = spawnDelay
    end

    local target = FindNearestEnemy()
    if target and shotTimer <= 0 then
        FireAt(target)
        shotTimer = fireDelay
    end

    for _, bullet in ipairs(bullets) do
        if bullet.active then
            bullet.x = bullet.x + bullet.vx * dt
            bullet.y = bullet.y + bullet.vy * dt
            bullet.life = bullet.life - dt
            if bullet.life <= 0 or bullet.x < 22 or bullet.x > W - 22
                or bullet.y < 22 or bullet.y > H - 22 then
                bullet.active = false
                Park(bullet.body)
            else
                Move(bullet.body, bullet.x, bullet.y)
                for _, enemy in ipairs(enemies) do
                    if enemy.active and math.abs(bullet.x - enemy.x) < 17
                        and math.abs(bullet.y - enemy.y) < 17 then
                        bullet.active = false
                        Park(bullet.body)
                        enemy.health = enemy.health - 1
                        enemy.hitFlash = 0.09
                        if enemy.health <= 0 then
                            enemy.active = false
                            Park(enemy.body)
                            Park(enemy.shadow)
                            DropCoin(enemy.x, enemy.y)
                        end
                        break
                    end
                end
            end
        end
    end

    for _, enemy in ipairs(enemies) do
        if enemy.active then
            local dx = playerX - enemy.x
            local dy = playerY - enemy.y
            local length = math.sqrt(dx * dx + dy * dy)
            if length > 0.001 then
                enemy.x = enemy.x + dx / length * enemy.speed * dt
                enemy.y = enemy.y + dy / length * enemy.speed * dt
            end
            Move(enemy.body, enemy.x, enemy.y)
            Move(enemy.shadow, enemy.x + 4, enemy.y + 7)

            if math.abs(playerX - enemy.x) < 24 and math.abs(playerY - enemy.y) < 24 then
                DamagePlayer()
                enemy.x = enemy.x - dx / math.max(length, 0.001) * 22
                enemy.y = enemy.y - dy / math.max(length, 0.001) * 22
            end
        end
    end

    for _, coin in ipairs(coins) do
        if coin.active then
            if DistanceSquared(playerX, playerY, coin.x, coin.y) < 24 * 24 then
                coin.active = false
                Park(coin.body)
                Park(coin.shadow)
                currency = currency + 1
                UpdateHUD()
            end
        end
    end

    UpdateHUD()
end
