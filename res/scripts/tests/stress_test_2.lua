-- spawn_entities.lua
-- Spawns a set number of entities for performance tests.
-- Change the values in the CONFIG table. Do not change the code below it.

local CONFIG = {
    COUNT     = 5000,      -- number of entities to spawn
    STATIC    = false,    -- true: static bodies. false: dynamic bodies.
    DRAWABLE  = true,     -- see the note in CreateOne (false is not supported yet)
    SHAPE     = "circle",  -- "rect", "circle", or "mixed"
    SIZE      = 80,        -- width of a rect, or diameter of a circle (always in pixels)
    GAP       = 4,        -- space between entities at the start (pixels)
    JITTER    = 1,        -- random offset at the start (pixels). Use 0 for a perfect grid.
                          -- The script limits this value to half of GAP, so entities never overlap.
    WALLS     = true,     -- true: make a floor and two walls (static)
    RANDOM_COLORS = true, -- true: random color for each entity

    -- "meters": the script converts the pixel values to meters, then calls the factory
    --           with useMeters = true. This is the same path as physics_stress_test.lua.
    -- "pixels": the script gives pixel values to the factory with useMeters = false.
    UNITS     = "meters",
}

local USE_METERS     = (CONFIG.UNITS == "meters")
local WALL_THICKNESS = 32.0   -- pixels
local PPM            = smath.PIXELS_PER_METER

-- Unit helpers. All layout code below uses pixels. These functions convert the
-- values only at the moment that they go to the factory.
local function Len(pixels)
    if USE_METERS then return pixels / PPM end
    return pixels
end

local function Vec(x, y)
    local v = vec2f(x, y)
    if USE_METERS then return v:pixelsToMeters() end
    return v
end

-- All spawned entities are kept in this table (for example, to remove them later).
local spawned = {}

local function MakeWalls(res_x, res_y)
    local white = ColorRGB(255, 255, 255)

    Entman.AddRect("Ground", world_id,
        Vec(res_x * 0.5, res_y - WALL_THICKNESS * 0.5),
        Vec(res_x, WALL_THICKNESS),
        white, true, USE_METERS)

    Entman.AddRect("LeftWall", world_id,
        Vec(WALL_THICKNESS * 0.5, res_y * 0.5),
        Vec(WALL_THICKNESS, res_y),
        white, true, USE_METERS)

    Entman.AddRect("RightWall", world_id,
        Vec(res_x - WALL_THICKNESS * 0.5, res_y * 0.5),
        Vec(WALL_THICKNESS, res_y),
        white, true, USE_METERS)
end

local function PickColor()
    if CONFIG.RANDOM_COLORS then
        return ColorRGB(math.random(60, 255), math.random(60, 255), math.random(60, 255))
    end
    return ColorRGB(255, 255, 255)
end

-- x and y are in pixels.
local function CreateOne(index, x, y)
    local name = "Entity_" .. index
    local use_circle = (CONFIG.SHAPE == "circle")
        or (CONFIG.SHAPE == "mixed" and index % 2 == 0)

    -- NOTE: Entman.AddRect and Entman.AddCircle always add a Drawable component.
    -- The bindings do not have an argument to turn it off.
    -- To support DRAWABLE = false, add a "drawable" bool to the C++ factory
    -- functions and to their Lua bindings, then pass CONFIG.DRAWABLE below.

    if use_circle then
        return Entman.AddCircle(name, world_id, Vec(x, y), Len(CONFIG.SIZE),
            PickColor(), CONFIG.STATIC, USE_METERS)
    end

    return Entman.AddRect(name, world_id, Vec(x, y), Vec(CONFIG.SIZE, CONFIG.SIZE),
        PickColor(), CONFIG.STATIC, USE_METERS)
end

local function Init()
    if not CONFIG.DRAWABLE then
        print("[spawn_entities] DRAWABLE = false is not supported by the current bindings. "
            .. "Entities will be drawn.")
    end

    local res_x = game_window.resolution.x
    local res_y = game_window.resolution.y

    if CONFIG.WALLS then
        MakeWalls(res_x, res_y)
    end

    -- Grid layout. The rows start at the floor and go up.
    -- When there are more entities than the screen can hold, the top rows start above the screen.
    local spacing    = CONFIG.SIZE + CONFIG.GAP
    local usable_w   = res_x - WALL_THICKNESS * 2
    local columns    = math.max(1, math.floor(usable_w / spacing))
    local x_offset   = WALL_THICKNESS + (usable_w - columns * spacing) * 0.5
    local floor_top  = res_y - WALL_THICKNESS
    local jitter     = math.min(CONFIG.JITTER, CONFIG.GAP * 0.5)

    for i = 0, CONFIG.COUNT - 1 do
        local column = i % columns
        local row    = math.floor(i / columns)

        local x = x_offset + (column + 0.5) * spacing
        local y = floor_top - (row + 0.5) * spacing

        if jitter > 0 then
            x = x + (math.random() * 2 - 1) * jitter
            y = y + (math.random() * 2 - 1) * jitter
        end

        local entity = CreateOne(i, x, y)
        if entity then
            spawned[#spawned + 1] = entity
        end
    end

    print(string.format("[spawn_entities] Spawned %d of %d entities (%s, %s, %s).",
        #spawned, CONFIG.COUNT,
        CONFIG.STATIC and "static" or "dynamic",
        CONFIG.SHAPE, CONFIG.UNITS))
end

Init()