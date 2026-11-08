-- block_world.lua
-- A small Terraria-inspired 2D side-scroller for the smallgame Lua bindings.
--
-- Controls:
--   A/D or Left/Right : move
--   Space              : jump
--   Left mouse         : mine/remove a block
--   Right mouse        : place the selected block
--   1/2/3/4            : select grass/dirt/stone/wood
--   P                  : pause
--
-- The world is generated once per script load. Terrain is stored as a tile map;
-- only a pool of entities near the camera is positioned on-screen.

local CONFIG = {
    UNITS = "meters", -- "meters" or "pixels", matching the entity factory
    TILE = 32,
    WORLD_WIDTH = 320,
    WORLD_DEPTH = 48,
    GRAVITY = 1900,
    MOVE_SPEED = 300,
    JUMP_SPEED = 690,
    REACH_TILES = 6,
    MOUSE_REPEAT = 0.12,
    CAMERA_LERP = 10,
}

local USE_METERS = (CONFIG.UNITS == "meters")
local PPM = smath.PIXELS_PER_METER
local W = math.floor(game_window.resolution.x)
local H = math.floor(game_window.resolution.y)
local TILE = CONFIG.TILE
local world_id = world_id

local function Len(px)
    if USE_METERS then return px / PPM end
    return px
end

local function Vec(x, y)
    local v = vec2f(x, y)
    if USE_METERS then return v:pixelsToMeters() end
    return v
end

local function MakeRect(name, x, y, w, h, color)
    local e = Entman.AddRect(name, world_id, Vec(x, y), Vec(w, h), color, true, USE_METERS)
    assert(e, "Could not create entity " .. name)
    return e
end

local PARK = vec2f(-2000, -2000)
local function Park(e)
    e:SetPosition(PARK)
end

local COLORS = {
    grass = ColorRGB(75, 180, 75),
    dirt  = ColorRGB(130, 82, 48),
    stone = ColorRGB(105, 112, 125),
    wood  = ColorRGB(135, 88, 45),
    leaf  = ColorRGB(45, 145, 60),
    player = ColorRGB(80, 220, 255),
    sky = ColorRGB(22, 34, 62),
    sun = ColorRGB(255, 220, 110),
}

-- Background entities are created first so the world draws over them.
local background = MakeRect("World_Sky", W / 2, H / 2, W + 8, H + 8, COLORS.sky)
local sun = MakeRect("World_Sun", W - 110, 95, 54, 54, COLORS.sun)

-- World cells: key -> { kind = block type }.
local cells = {}
local function CellKey(x, y) return tostring(x) .. ":" .. tostring(y) end
local function GetCell(x, y)
    if x < 0 or x >= CONFIG.WORLD_WIDTH or y < 0 or y >= CONFIG.WORLD_DEPTH then
        return nil
    end
    return cells[CellKey(x, y)]
end
local function SetCell(x, y, kind)
    if x < 0 or x >= CONFIG.WORLD_WIDTH or y < 0 or y >= CONFIG.WORLD_DEPTH then
        return false
    end
    local k = CellKey(x, y)
    if kind == nil then
        cells[k] = nil
    else
        cells[k] = { kind = kind }
    end
    return true
end

-- Generate a rolling surface and layered ground.
local surface = {}
local height = 15
for x = 0, CONFIG.WORLD_WIDTH - 1 do
    if math.random() < 0.42 then
        height = height + math.random(-1, 1)
    end
    height = math.max(10, math.min(20, height))
    surface[x] = height

    SetCell(x, height, "grass")
    for y = height + 1, CONFIG.WORLD_DEPTH - 1 do
        local depth = y - height
        local cave = (y > height + 7 and math.random() < 0.045)
        if not cave then
            if depth <= 5 then
                SetCell(x, y, "dirt")
            else
                SetCell(x, y, "stone")
            end
        end
    end
end

-- Scatter trees on the surface. Trunks and leaves are normal editable blocks.
for x = 5, CONFIG.WORLD_WIDTH - 6 do
    if math.random() < 0.075 then
        local ground = surface[x]
        local trunkHeight = math.random(3, 5)
        for t = 1, trunkHeight do
            SetCell(x, ground - t, "wood")
        end
        local crownY = ground - trunkHeight
        for ox = -2, 2 do
            for oy = -2, 1 do
                if math.abs(ox) + math.abs(oy) <= 3 and math.random() > 0.12 then
                    if GetCell(x + ox, crownY + oy) == nil then
                        SetCell(x + ox, crownY + oy, "leaf")
                    end
                end
            end
        end
    end
end

-- A single pool per block material lets the blocks keep their colors without
-- requiring a SetColor binding. Only visible blocks occupy pool entities.
local POOL_SIZE = {
    grass = 100,
    dirt = 500,
    stone = 500,
    wood = 100,
    leaf = 120,
}
local blockPools = {}
for kind, count in pairs(POOL_SIZE) do
    blockPools[kind] = {}
    for i = 1, count do
        local e = MakeRect("Tile_" .. kind .. "_" .. i, PARK.x, PARK.y, TILE - 1, TILE - 1, COLORS[kind])
        blockPools[kind][i] = { e = e, used = false }
    end
end

local player = MakeRect("Player", 0, 0, 23, 42, COLORS.player)
local playerX, playerY = 8 * TILE, (surface[8] - 1) * TILE - 21
local velocityX, velocityY = 0, 0
local onGround = false

local cameraX = 0
local cameraY = surface[8] * TILE - H * 0.58
local paused = false
local pauseWasDown = false
local jumpWasDown = false
local leftWasDown = false
local rightWasDown = false
local mouseCooldown = 0
local selected = "dirt"
local selectedIndex = 2
local BLOCK_SELECT = { [1] = "grass", [2] = "dirt", [3] = "stone", [4] = "wood" }
local BLOCK_LABEL = { grass = "Grass", dirt = "Dirt", stone = "Stone", wood = "Wood" }
local titleDirty = true

local function IsSolid(tx, ty)
    return GetCell(tx, ty) ~= nil
end

-- Axis-separated tile collision for a simple, reliable platformer.
local function MoveAndCollide(dx, dy)
    local halfW, halfH = 11, 20
    playerX = playerX + dx

    if dx ~= 0 then
        local left = math.floor((playerX - halfW) / TILE)
        local right = math.floor((playerX + halfW) / TILE)
        local top = math.floor((playerY - halfH + 2) / TILE)
        local bottom = math.floor((playerY + halfH - 2) / TILE)
        for tx = left, right do
            for ty = top, bottom do
                if IsSolid(tx, ty) then
                    if dx > 0 then
                        playerX = tx * TILE - halfW - 0.01
                    else
                        playerX = (tx + 1) * TILE + halfW + 0.01
                    end
                end
            end
        end
    end

    playerY = playerY + dy
    onGround = false
    if dy ~= 0 then
        local left = math.floor((playerX - halfW + 2) / TILE)
        local right = math.floor((playerX + halfW - 2) / TILE)
        local top = math.floor((playerY - halfH) / TILE)
        local bottom = math.floor((playerY + halfH) / TILE)
        for tx = left, right do
            for ty = top, bottom do
                if IsSolid(tx, ty) then
                    if dy > 0 then
                        playerY = ty * TILE - halfH - 0.01
                        velocityY = 0
                        onGround = true
                    else
                        playerY = (ty + 1) * TILE + halfH + 0.01
                        velocityY = 0
                    end
                end
            end
        end
    end
end

local function IsNearPlayer(wx, wy)
    local dx = wx - playerX
    local dy = wy - playerY
    return dx * dx + dy * dy <= (CONFIG.REACH_TILES * TILE) ^ 2
end

local function MouseTile()
    local m = Mouse.Position()
    local wx = m.x + cameraX
    local wy = m.y + cameraY
    return math.floor(wx / TILE), math.floor(wy / TILE)
end

local function TileIntersectsPlayer(tx, ty)
    local cx, cy = tx * TILE + TILE / 2, ty * TILE + TILE / 2
    return math.abs(cx - playerX) < TILE / 2 + 12
       and math.abs(cy - playerY) < TILE / 2 + 21
end

local function TryMine()
    local tx, ty = MouseTile()
    if IsNearPlayer(tx * TILE + TILE / 2, ty * TILE + TILE / 2) and GetCell(tx, ty) then
        SetCell(tx, ty, nil)
    end
end

local function TryPlace()
    local tx, ty = MouseTile()
    if IsNearPlayer(tx * TILE + TILE / 2, ty * TILE + TILE / 2)
       and GetCell(tx, ty) == nil
       and not TileIntersectsPlayer(tx, ty)
       and tx >= 0 and tx < CONFIG.WORLD_WIDTH
       and ty >= 0 and ty < CONFIG.WORLD_DEPTH then
        SetCell(tx, ty, selected)
    end
end

local function UpdateBlocks()
    for _, pool in pairs(blockPools) do
        for _, slot in ipairs(pool) do slot.used = false end
    end

    local firstX = math.max(0, math.floor(cameraX / TILE) - 1)
    local lastX = math.min(CONFIG.WORLD_WIDTH - 1, math.floor((cameraX + W) / TILE) + 1)
    local firstY = math.max(0, math.floor(cameraY / TILE) - 1)
    local lastY = math.min(CONFIG.WORLD_DEPTH - 1, math.floor((cameraY + H) / TILE) + 1)

    for tx = firstX, lastX do
        for ty = firstY, lastY do
            local cell = GetCell(tx, ty)
            if cell then
                local pool = blockPools[cell.kind]
                if pool then
                    for _, slot in ipairs(pool) do
                        if not slot.used then
                            slot.used = true
                            slot.e:SetPosition(vec2f(
                                tx * TILE + TILE / 2 - cameraX,
                                ty * TILE + TILE / 2 - cameraY
                            ))
                            break
                        end
                    end
                end
            end
        end
    end

    for _, pool in pairs(blockPools) do
        for _, slot in ipairs(pool) do
            if not slot.used then Park(slot.e) end
        end
    end
end

local function UpdateTitle()
    game_window:set_title(
        "Blockbound | A/D move | Space jump | Left mine | Right place | 1-4 blocks: "
        .. BLOCK_LABEL[selected] .. (paused and " | PAUSED (P)" or " | P pause")
    )
    titleDirty = false
end

game_window:set_vsync(true)
UpdateTitle()

function update(dt)
    dt = math.max(0, math.min(dt or 0.016, 0.05))

    local pauseDown = Keyboard.IsDown(Key.P)
    if pauseDown and not pauseWasDown then paused = not paused end
    pauseWasDown = pauseDown

    local k1 = Keyboard.IsDown(Key.Num1)
    local k2 = Keyboard.IsDown(Key.Num2)
    local k3 = Keyboard.IsDown(Key.Num3)
    local k4 = Keyboard.IsDown(Key.Num4)
    if k1 then selected, selectedIndex = "grass", 1
    elseif k2 then selected, selectedIndex = "dirt", 2
    elseif k3 then selected, selectedIndex = "stone", 3
    elseif k4 then selected, selectedIndex = "wood", 4 end
    titleDirty = true

    if not paused then
        local axis = Keyboard.Axis(Key.A, Key.D, 1) + Keyboard.Axis(Key.Left, Key.Right, 1)
        axis = math.max(-1, math.min(1, axis))
        velocityX = axis * CONFIG.MOVE_SPEED

        local jumpDown = Keyboard.IsDown(Key.Space) or Keyboard.IsDown(Key.W) or Keyboard.IsDown(Key.Up)
        if jumpDown and not jumpWasDown and onGround then
            velocityY = -CONFIG.JUMP_SPEED
            onGround = false
        end
        jumpWasDown = jumpDown

        velocityY = math.min(velocityY + CONFIG.GRAVITY * dt, 1050)
        MoveAndCollide(velocityX * dt, velocityY * dt)

        -- Keep the player near the center while clamping the camera to world edges.
        local targetX = playerX - W * 0.42
        local maxCameraX = math.max(0, CONFIG.WORLD_WIDTH * TILE - W)
        targetX = math.max(0, math.min(maxCameraX, targetX))
        cameraX = cameraX + (targetX - cameraX) * math.min(1, CONFIG.CAMERA_LERP * dt)

        local surfaceY = (surface[math.max(0, math.min(CONFIG.WORLD_WIDTH - 1,
            math.floor(playerX / TILE)))] or 15) * TILE
        local targetY = math.max(0, math.min(CONFIG.WORLD_DEPTH * TILE - H,
            surfaceY - H * 0.58))
        cameraY = cameraY + (targetY - cameraY) * math.min(1, CONFIG.CAMERA_LERP * dt)

        mouseCooldown = math.max(0, mouseCooldown - dt)
        local leftDown = Mouse.IsDown(MouseButton.Left)
        local rightDown = Mouse.IsDown(MouseButton.Right)
        if mouseCooldown <= 0 then
            if leftDown then
                TryMine()
                mouseCooldown = CONFIG.MOUSE_REPEAT
            elseif rightDown then
                TryPlace()
                mouseCooldown = CONFIG.MOUSE_REPEAT
            end
        end
        leftWasDown, rightWasDown = leftDown, rightDown
    else
        jumpWasDown = Keyboard.IsDown(Key.Space)
    end

    background:SetPosition(vec2f(W / 2, H / 2))
    sun:SetPosition(vec2f(W - 110, 95))
    player:SetPosition(vec2f(playerX - cameraX, playerY - cameraY))
    UpdateBlocks()
    if titleDirty then UpdateTitle() end
end
