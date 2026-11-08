# Complete Examples

[Index](index.md) | Previous: [Entities and Components](entities-and-components.md) | Next: [Known Limits](known-limits.md)

Full Lua scripts. Each example uses the types from the other pages.

---

## Create the ground and walls

This example creates a floor and two walls. It uses the resolution of the active window.

```lua
local WALL_THICKNESS = 32.0
local STATIC_BODY = true
local USE_METERS = false
local WHITE = ColorRGB(255, 255, 255)

local res_x = game_window.resolution.x
local res_y = game_window.resolution.y

local ground_size = vec2f(res_x, 32.0)
local ground_pos = vec2f(
    ground_size.x * 0.5,
    res_y - ground_size.y * 0.5
)

Entman.AddRect("Ground", world_id, ground_pos, ground_size,
    WHITE, STATIC_BODY, USE_METERS)

local wall_size = vec2f(WALL_THICKNESS, res_y)

Entman.AddRect("LeftWall", world_id,
    vec2f(WALL_THICKNESS * 0.5, res_y * 0.5), wall_size,
    WHITE, STATIC_BODY, USE_METERS)

Entman.AddRect("RightWall", world_id,
    vec2f(res_x - WALL_THICKNESS * 0.5, res_y * 0.5), wall_size,
    WHITE, STATIC_BODY, USE_METERS)
```

## Read input

This example reads the keyboard and mouse state in the update function.

```lua
local PLAYER_SPEED = 300

function update(dt)
    local vertical = Keyboard.Axis(Key.S, Key.W, PLAYER_SPEED)
    local horizontal = Keyboard.Axis(Key.A, Key.D, PLAYER_SPEED)

    local quit = Keyboard.IsDown(Key.Escape)
    local serve = Keyboard.AnyDown(Key.Space, Key.Enter)
    local click = Mouse.IsDown(MouseButton.Left)

    -- Use these values in your game logic.
    -- This example does not move an entity.
end
```

The input functions report the current state of keys and buttons. They do not show if a key was pressed in the current frame.

## Move a static rectangle around the screen

This example creates a static rectangle. It moves the rectangle clockwise around the screen with position updates.

```lua
local WIDTH = game_window.resolution.x
local HEIGHT = game_window.resolution.y

local RECT_WIDTH = 50
local RECT_HEIGHT = 50

local LEFT = RECT_WIDTH * 0.5
local RIGHT = WIDTH - RECT_WIDTH * 0.5
local TOP = RECT_HEIGHT * 0.5
local BOTTOM = HEIGHT - RECT_HEIGHT * 0.5

local SPEED = 200
local edge = 1
local rectangle = nil

local function Init()
    rectangle = Entman.AddRect(
        "MovingStaticRectangle",
        world_id,
        vec2f(WIDTH * 0.5, HEIGHT * 0.5),
        vec2f(RECT_WIDTH, RECT_HEIGHT),
        ColorRGB(255, 0, 0),
        true,
        false
    )
end

function update(dt)
    if not rectangle then
        return
    end

    local pos = rectangle:GetPosition()
    local distance = SPEED * dt

    if edge == 1 then
        pos.x = math.min(pos.x + distance, RIGHT)
        if pos.x >= RIGHT then edge = 2 end
    elseif edge == 2 then
        pos.y = math.min(pos.y + distance, BOTTOM)
        if pos.y >= BOTTOM then edge = 3 end
    elseif edge == 3 then
        pos.x = math.max(pos.x - distance, LEFT)
        if pos.x <= LEFT then edge = 4 end
    else
        pos.y = math.max(pos.y - distance, TOP)
        if pos.y <= TOP then edge = 1 end
    end

    rectangle:SetPosition(pos)
end

Init()
```

This example assumes these conditions:

- `GetPosition()` and `SetPosition()` use pixels.
- The body position is the center of the rectangle.
- The factory and the renderer use the same conversion scale.

For an object that must move with physics, use a moving body type. Do not teleport a static body.

## Static rectangle with a texture

This example loads a texture. It creates a static rectangle and applies the texture to it. See [`textured_rectangle.lua`](textured_rectangle.lua) for the full script.

```lua
local texture_id = TextureStore.LoadTextureFromFile("assets/textures/crate.png")

if texture_id ~= TextureStore.INVALID_TEXTURE then
    local texture = TextureStore.GetTexture(texture_id)

    local rectangle = Entman.AddRect(
        "TexturedRectangle",
        world_id,
        vec2f(400, 300),
        vec2f(128, 128),
        ColorRGB(255, 255, 255),  -- white: no tint
        true,
        false
    )

    local drawable = rectangle and rectangle:GetComponent("DrawableComponent")

    if texture and drawable then
        drawable:SetTexture(texture)
    end
end
```

---

[Index](index.md) | Previous: [Entities and Components](entities-and-components.md) | Next: [Known Limits](known-limits.md)