local world_id = world_id
local manager = Entman

local CIRCLE_COUNT = 100
local CIRCLE_RADIUS = 5

local SPEED = 120
local MIN_DISTANCE = 100
local MAX_DISTANCE = 300
local MIN_ANGLE = 0.15
local MAX_TRIES = 50
local LEGS_REMEMBERED = 20

local TRAIL_STEP = 3
local TRAIL_THICKNESS = 3

local screen = game_window.resolution
local walkers = {}
local legs = {}

local function cross(ax, ay, bx, by, cx, cy)
    return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
end

local function segments_cross(ax, ay, bx, by, cx, cy, dx, dy)
    local d1 = cross(ax, ay, bx, by, cx, cy)
    local d2 = cross(ax, ay, bx, by, dx, dy)
    local d3 = cross(cx, cy, dx, dy, ax, ay)
    local d4 = cross(cx, cy, dx, dy, bx, by)
    return d1 * d2 < 0 and d3 * d4 < 0
end

local function crosses_any(a, b)
    for _, l in ipairs(legs) do
        if segments_cross(a.x, a.y, b.x, b.y, l[1], l[2], l[3], l[4]) then
            return true
        end
    end
    return false
end

local function is_new_direction(walker, angle)
    for _, used in ipairs(walker.angles) do
        local d = math.abs(angle - used) % math.pi
        if math.min(d, math.pi - d) < MIN_ANGLE then
            return false
        end
    end
    return true
end

local function is_inside(p, r)
    return p.x >= r and p.x <= screen.x - r and p.y >= r and p.y <= screen.y - r
end

local function find_target(walker, strict)
    for _ = 1, MAX_TRIES do
        local angle = smath.random_float(0, 2 * math.pi)
        local distance = smath.random_float(MIN_DISTANCE, MAX_DISTANCE)
        local target = vec2f(
            walker.pos.x + math.cos(angle) * distance,
            walker.pos.y + math.sin(angle) * distance
        )

        if is_inside(target, walker.radius)
            and (not strict
                or (is_new_direction(walker, angle) and not crosses_any(walker.pos, target))) then
            return target, angle
        end
    end
end

local function pick_target(walker)
    local target, angle = find_target(walker, true)

    if not target then
        walker.angles = {}
        target, angle = find_target(walker, true)
    end
    if not target then
        target, angle = find_target(walker, false)
    end
    if not target then
        target = vec2f(screen.x * 0.5, screen.y * 0.5)
    end

    walker.target = target
    if angle then
        walker.angles[#walker.angles + 1] = angle
    end

    legs[#legs + 1] = { walker.pos.x, walker.pos.y, target.x, target.y }
    if #legs > CIRCLE_COUNT * LEGS_REMEMBERED then
        table.remove(legs, 1)
    end
end

local function hue_color(h)
    local function channel(n)
        local k = (n + h * 6) % 6
        return math.floor(255 * (1 - math.max(0, math.min(k, 4 - k, 1))) + 0.5)
    end
    return ColorRGB(channel(5), channel(3), channel(1))
end

local function add_trail(walker, from, to)
    manager.AddLine("Trail", world_id, from, to,
        TRAIL_THICKNESS, walker.color, true, false)
end

local function add_walker(index)
    local radius = CIRCLE_RADIUS
    local x = smath.random_float(radius, screen.x - radius)
    local y = smath.random_float(radius, screen.y - radius)
    local color = hue_color((index - 1) / CIRCLE_COUNT)

    local walker = {
        radius = radius,
        color = color,
        entity = manager.AddCircle("Circle" .. index, world_id, vec2f(x, y), radius, color, true, false),
        pos = vec2f(x, y),
        last = vec2f(x, y),
        angles = {}
    }
    pick_target(walker)
    walkers[#walkers + 1] = walker
end

game_window:set_vsync(true)

for i = 1, CIRCLE_COUNT do
    add_walker(i)
end

function update(dt)
    local step = SPEED * dt

    for _, w in ipairs(walkers) do
        local dx = w.target.x - w.pos.x
        local dy = w.target.y - w.pos.y
        local length = math.sqrt(dx * dx + dy * dy)
        local arrived = length <= step

        if arrived then
            w.pos = w.target
        else
            w.pos = vec2f(w.pos.x + dx / length * step, w.pos.y + dy / length * step)
        end
        w.entity:SetPosition(w.pos)

        local tx = w.pos.x - w.last.x
        local ty = w.pos.y - w.last.y
        local d2 = tx * tx + ty * ty

        if d2 >= TRAIL_STEP * TRAIL_STEP or (arrived and d2 > 0) then
            add_trail(w, w.last, w.pos)
            w.last = w.pos
        end

        if arrived then
            pick_target(w)
        end
    end
end

print("Level exported successfully and loaded into engine.")