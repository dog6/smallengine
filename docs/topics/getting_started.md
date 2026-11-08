# Getting Started

[Index](index.md) | Previous: [Index](index.md) | Next: [Math Types](math.md)

Rules for function calls, the registration order, the global variables and the script lifecycle.

---

## Rules for Calling Functions

Lua has two ways to call a function.

| Syntax | Use for | Example |
|---|---|---|
| Colon (`:`) | Object member functions | `v:pixelsToMeters()` |
| Dot (`.`) | Static functions and functions without an object | `Entman.AddRect(...)` |

**Important:** Use a dot for these functions:

- `Entman.AddCircle` and `Entman.AddRect`
- `EntityFactory.CreateCircleEntity` and `EntityFactory.CreateRectEntity`
- All functions in `Keyboard`, `Mouse` and `TextureStore`

These functions are not object members. If you use a colon, Lua sends the table as the first argument. This causes a type error.

```lua
local position = vec2f(100, 200)

-- Member function
local meters = position:pixelsToMeters()

-- Static function
local entity = Entman.AddRect(
    "Player",
    world_id,
    vec2f(100, 200),
    vec2f(50, 50),
    ColorRGB(255, 0, 0),
    true,
    false
)
```

## Registration Order

Register a type before you register code or globals that use the type.

Recommended order:

1. `RegisterVec2`, `RegisterUVec2`, `RegisterVec2f`
2. `GraphicsLuaBindings::RegisterColor`
3. `sf::Texture` (see [Graphics Types](graphics.md#texturestore-and-sftexture))
4. `GraphicsLuaBindings::RegisterTextureStore`
5. `RegisterGameWindow`
6. `InputLuaBindings::Register`
7. `ECSLuaBindings::RegisterDrawableComponent`, `ECSLuaBindings::RegisterPhysicsComponent`
8. `RegisterEntity`, `RegisterEntityManager`, `RegisterEntityFactory`
9. `RegisterMathFunctions`
10. Register `b2WorldId` and assign the `world_id` global
11. Assign the `game_window` global
12. Load and run the Lua script

The order of the global assignments can change. A type must always be registered before you assign an object of that type.

**Important:** If you assign an object before you register its type, the Lua object can have an empty or wrong metatable. A later registration does not repair the object.

The engine must also register `b2WorldId`. The entity creation functions need it as an argument.

## Global Variables

The example scripts expect these globals.

| Name | Type | Description |
|---|---|---|
| `game_window` | `GameWindow*` | Pointer to the active game window |
| `world_id` | `b2WorldId` | Identifier of the physics world |

### `game_window`

Assign a pointer to the existing window. Do not copy the `GameWindow` object.

```cpp
lua["game_window"] = &sg::Game::GetInstance()->GetWindow();
```

The pointer is valid only while the `Game` object and its window exist.

### `world_id`

Register the Box2D world ID and assign the global:

```cpp
lua.new_usertype<b2WorldId>(
    "b2WorldId",
    sol::no_constructor
);

lua["world_id"] = PhysicsManager::world.worldId;
```

Use the world ID of the world where you want to create entities.

## Lua Script Lifecycle

The engine looks for a global function named **`update`**. It has a lowercase `u`. The engine calls it with the delta time of the frame.

```lua
function update(dt)
    -- Runs each time the engine calls LuaManager::Update().
    -- dt is the elapsed time in seconds.
end
```

The engine does not call a function named `Init`. A script can call its own initialization function at the end of the file, after the definition.

**Example**

```lua
local rectangle = nil

local function Init()
    rectangle = Entman.AddRect(
        "DemoRectangle",
        world_id,
        vec2f(100, 100),
        vec2f(50, 50),
        ColorRGB(255, 0, 0),
        true,
        false
    )
end

function update(dt)
    if not rectangle then
        return
    end

    local position = rectangle:GetPosition()
    position.x = position.x + 100 * dt
    rectangle:SetPosition(position)
end

Init()
```

This example moves the rectangle when it sets the position each frame. It assumes that entity creation, position conversion and the renderer use the same pixels-per-meter scale.

If the engine loads more than one script, manage the lifecycle and entity references of each script according to the script ownership and update code of the engine.

---

[Index](index.md) | Previous: [Index](index.md) | Next: [Math Types](math.md)