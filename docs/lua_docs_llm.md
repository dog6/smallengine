# Lua Bindings Reference

This document describes the C++ types and functions that Lua scripts can use in the SmallzComputing game engine. The bindings use **sol2**.

**Version 5 - Texture and component bindings**

Changes from version 4:

- `TextureStore` is documented (section 5.3).
- `DrawableComponent` is documented (section 9.1).
- `PhysicsComponent` is documented (section 9.2).
- The registration order includes `TextureStore`, `sf::Texture` and the component types.
- Section 11 contains a new example: a static rectangle with a texture.
- The list of known limits is updated.

---

## 1. Rules for Calling Functions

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

## 2. Registration Order

Register a type before you register code or globals that use the type.

Recommended order:

1. `RegisterVec2`, `RegisterUVec2`, `RegisterVec2f`
2. `GraphicsLuaBindings::RegisterColor`
3. `sf::Texture` (see section 5.3)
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

## 3. Global Variables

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

---

## 4. Math Types

### 4.1 `vec2`

A two-dimensional vector with integer coordinates.

**Constructors**

| Call | Result |
|---|---|
| `vec2()` or `vec2.new()` | Vector with default values |
| `vec2(x, y)` or `vec2.new(x, y)` | Vector with integer `x` and `y` |

**Properties**

| Name | Type | Access |
|---|---|---|
| `x` | Integer | Read/write |
| `y` | Integer | Read/write |

**Metamethods**

- `tostring(v)` gives text in the form `vec2(x, y)`.

**Example**

```lua
local v = vec2(3, 4)
v.x = 10

print(v) -- vec2(10, 4)
```

### 4.2 `uvec2`

A two-dimensional vector with unsigned integer coordinates.

**Constructors**

| Call | Result |
|---|---|
| `uvec2()` or `uvec2.new()` | Vector with default values |
| `uvec2(x, y)` or `uvec2.new(x, y)` | Vector with unsigned integer `x` and `y` |

**Properties**

| Name | Type | Access |
|---|---|---|
| `x` | Unsigned integer | Read/write |
| `y` | Unsigned integer | Read/write |

**Metamethods**

- `tostring(v)` gives text in the form `uvec2(x, y)`.

An unsigned coordinate cannot hold a negative value.

**Example**

```lua
local resolution = uvec2(1280, 720)
print(resolution) -- uvec2(1280, 720)
```

### 4.3 `vec2f`

A two-dimensional vector with floating-point coordinates.

Use `vec2f` for positions, sizes, movement distances and other values that need fractions.

**Constructors**

| Call | Result |
|---|---|
| `vec2f()` or `vec2f.new()` | Vector with default values |
| `vec2f(x, y)` or `vec2f.new(x, y)` | Vector with floating-point `x` and `y` |

**Properties**

| Name | Type | Access |
|---|---|---|
| `x` | Float | Read/write |
| `y` | Float | Read/write |

**Functions**

| Function | Returns | Description |
|---|---|---|
| `v:pixelsToMeters()` | `vec2f` | Returns a copy converted from pixels to meters |
| `v:metersToPixels()` | `vec2f` | Returns a copy converted from meters to pixels |

These functions do not change the original vector.

The conversion factor is `smath.PIXELS_PER_METER`.

**Operators**

| Operator | Operands | Result |
|---|---|---|
| `a + b` | Two `vec2f` values | `vec2f` |
| `a - b` | Two `vec2f` values | `vec2f` |
| `a * s` | `vec2f` and number | `vec2f` |
| `a == b` | Two `vec2f` values | Boolean |
| `tostring(v)` | `vec2f` | Text in the form `vec2f(x, y)` |

Put the vector on the left side of a multiplication:

```lua
local a = vec2f(100, 50)
local b = vec2f(20, 10)

local sum = a + b       -- vec2f(120, 60)
local half = sum * 0.5  -- vec2f(60, 30)

local meters = a:pixelsToMeters()

print(a == b) -- false
```

Lua cannot use vector division, unary negation or a length function. The C++ type has more operators, but the Lua binding does not expose them.

### 4.4 `smath`

A table of math functions and constants.

| Name | Type | Description |
|---|---|---|
| `smath.random_int(...)` | Function | Gives a random integer |
| `smath.random_float(...)` | Function | Gives a random floating-point value |
| `smath.PIXELS_PER_METER` | Number | Pixels-per-meter conversion factor |

The random functions call the C++ functions of the same name. See the C++ declarations for the permitted arguments.

`smath.PIXELS_PER_METER` is a copy of the value at registration time. If the C++ constant changes later, the Lua value does not change.

**Example**

```lua
local die_roll = smath.random_int(1, 6)
local position = vec2f(400, 300):pixelsToMeters()
```

---

## 5. Graphics Types

### 5.1 `ColorRGB`

A color with red, green and blue channels.

**Constructors**

```lua
local red = ColorRGB(255, 0, 0)
local blue = ColorRGB.new(0, 0, 255)
```

The constructor accepts integer channel values. It uses `ClampByte` to keep each channel in the range 0 to 255.

**Properties**

| Lua property | C++ member | Access |
|---|---|---|
| `r` | `Red` | Read/write |
| `g` | `Green` | Read/write |
| `b` | `Blue` | Read/write |

**Example**

```lua
local color = ColorRGB(255, 0, 0)
color.g = 128
```

### 5.2 `ColorRGBA`

A color with red, green, blue and alpha channels.

**Constructors**

```lua
local glass = ColorRGBA(0, 120, 255, 100)
local opaque_red = ColorRGBA.new(255, 0, 0, 255)
```

The constructor keeps each channel in the range 0 to 255.

**Properties**

| Lua property | C++ member | Access |
|---|---|---|
| `r` | `Red` | Read/write |
| `g` | `Green` | Read/write |
| `b` | `Blue` | Read/write |
| `a` | `Alpha` | Read/write |

The color bindings do not have a `tostring` metamethod.

### 5.3 `TextureStore` and `sf::Texture`

`TextureStore` loads textures from files. It keeps each texture in memory. Other code gets access to a texture with an index. Each file loads one time.

`TextureStore` has only static functions. Lua cannot create a `TextureStore` object. `TextureStore` is a table. Use a dot to call its functions.

**C++ registration**

```cpp
void GraphicsLuaBindings::RegisterTextureStore(sol::state& lua)
{
    using sg::Content::TextureStore;

    lua.new_usertype<sf::Texture>("Texture");

    sol::table texture_store = lua.create_named_table("TextureStore");
    texture_store["INVALID_TEXTURE"]     = TextureStore::INVALID_TEXTURE;
    texture_store["LoadTextureFromFile"] = &TextureStore::LoadTextureFromFile;
    texture_store["GetTexture"]          = &TextureStore::GetTexture;
}
```

**Members**

| Name | Arguments | Returns | Description |
|---|---|---|---|
| `TextureStore.INVALID_TEXTURE` | None | Number | Error value. The value is 65535. |
| `TextureStore.LoadTextureFromFile(path)` | String | Number | Loads the file. Returns the texture index, or `INVALID_TEXTURE` on error. |
| `TextureStore.GetTexture(index)` | Number | `Texture` or `nil` | Returns the texture at the index. Returns `nil` if the index is not valid. |

**Rules**

- Always compare the return value of `LoadTextureFromFile` with `TextureStore.INVALID_TEXTURE`.
- Always check for `nil` after `GetTexture`.
- The path is relative to the working directory of the program.
- The store can hold 65535 textures.
- The store keeps ownership of each texture. Do not keep a texture after the store is cleared.
- The `Texture` type has no Lua members. Lua can only pass a `Texture` to other functions, for example `DrawableComponent:SetTexture`.

**Example**

```lua
local id = TextureStore.LoadTextureFromFile("assets/player.png")

if id == TextureStore.INVALID_TEXTURE then
    print("Load failed")
else
    local texture = TextureStore.GetTexture(id)
end
```

---

## 6. Core Types

### 6.1 `GameWindow`

The game window. Gives access to some window controls.

Lua cannot create or copy a `GameWindow`. Use the global `game_window`.

**Properties**

| Property | Type | Access |
|---|---|---|
| `resolution` | `uvec2` | Read-only |

**Functions**

Use a colon to call these functions.

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `is_open()` | None | Boolean | Checks if the window is open |
| `close()` | None | Nothing | Closes the window |
| `set_title(title)` | String | Nothing | Sets the window title |
| `set_vsync(enabled)` | Boolean | Nothing | Turns vertical synchronization on or off |
| `set_framerate_limit(limit)` | Unsigned integer | Nothing | Sets the frame-rate limit. `0` means no limit. |

**Example**

```lua
game_window:set_title("My Game")
game_window:set_vsync(true)
game_window:set_framerate_limit(60)

print(game_window.resolution)
```

The bindings do not expose the `Render` function or the `window` and `renderer` members.

Do not use the global pointer after the window is destroyed.

---

## 7. Input Types

`InputLuaBindings` provides the input bindings. They read the current state of the keyboard and mouse. They do not give event callbacks.

### 7.1 `Key`

A read-only table of SFML 3 key names. Use the named constants. Do not use numbers.

| Group | Names |
|---|---|
| Letters | `A` through `Z` |
| Digits | `Num0` through `Num9` |
| Numeric keypad | `Numpad0` through `Numpad9`, `Add`, `Subtract`, `Multiply`, `Divide` |
| Function keys | `F1` through `F15` |
| Arrows | `Left`, `Right`, `Up`, `Down` |
| Editing | `Escape`, `Space`, `Enter`, `Backspace`, `Tab`, `Insert`, `Delete`, `Home`, `End`, `PageUp`, `PageDown`, `Pause`, `Menu` |
| Modifiers | `LControl`, `RControl`, `LShift`, `RShift`, `LAlt`, `RAlt`, `LSystem`, `RSystem` |
| Symbols | `LBracket`, `RBracket`, `Semicolon`, `Comma`, `Period`, `Apostrophe`, `Slash`, `Backslash`, `Grave`, `Equal`, `Hyphen` |

These names follow SFML 3. SFML 2 uses different names for some keys.

**Example**

```lua
local jump_key = Key.Space
```

### 7.2 `MouseButton`

A read-only table of mouse button names.

| Name | Description |
|---|---|
| `Left` | Left mouse button |
| `Right` | Right mouse button |
| `Middle` | Middle mouse button |
| `Extra1` | First extra mouse button |
| `Extra2` | Second extra mouse button |

### 7.3 `Keyboard`

A table of keyboard functions. Use a dot to call all functions.

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `Keyboard.IsDown(key)` | One key | Boolean | True while the key is held |
| `Keyboard.IsUp(key)` | One key | Boolean | True while the key is not held |
| `Keyboard.AnyDown(key, ...)` | One or more keys | Boolean | True if at least one key is held |
| `Keyboard.AllDown(key, ...)` | One or more keys | Boolean | True if all keys are held |
| `Keyboard.Axis(negative, positive, scale)` | Two keys and an optional number | Number | Gives a signed direction value |

The default axis scale is `1`.

| Key state | Result |
|---|---:|
| Only the positive key is held | `scale` |
| Only the negative key is held | `-scale` |
| Both keys are held | `0` |
| No key is held | `0` |

**Example**

```lua
if Keyboard.IsDown(Key.Space) then
    print("Jump")
end

local speed = 300
local vertical = Keyboard.Axis(Key.S, Key.W, speed)

local fast = Keyboard.AnyDown(Key.LShift, Key.RShift)
local save = Keyboard.AllDown(Key.LControl, Key.S)
```

### 7.4 `Mouse`

A table of mouse functions. Use a dot to call all functions.

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `Mouse.IsDown(button)` | One button | Boolean | True while the button is held |
| `Mouse.IsUp(button)` | One button | Boolean | True while the button is not held |
| `Mouse.AnyDown(button, ...)` | One or more buttons | Boolean | True if at least one button is held |
| `Mouse.AllDown(button, ...)` | One or more buttons | Boolean | True if all buttons are held |
| `Mouse.Axis(negative, positive, scale)` | Two buttons and an optional number | Number | Gives a signed direction value |
| `Mouse.Position()` | None | `vec2f` | Cursor position in window pixels |
| `Mouse.ScaledPosition(scale)` | `vec2f` | `vec2f` | Cursor position multiplied by a scale factor for each axis |

The mouse functions use the game window automatically. They do not need a window argument.

The cursor can leave the window. Its coordinates can then be negative or larger than the window size.

**Example**

```lua
if Mouse.IsDown(MouseButton.Left) then
    local cursor = Mouse.Position()
    print(cursor)
end

local half = Mouse.ScaledPosition(vec2f(0.5, 0.5))
```

---

## 8. Entity Types

### 8.1 `Entity`

An entity is a game object that holds components.

**Functions**

Use a colon to call member functions.

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `entity:AddComponent(name)` | Component type name | Component wrapper | Adds a component and returns its wrapper |
| `entity:GetComponent(name)` | Component type name | Component wrapper | Returns the component of that type |
| `entity:GetPosition()` | None | `vec2f` | Returns the position of the entity in pixels |
| `entity:SetPosition(pos)` | `vec2f` | Nothing | Sets the position of the entity in pixels |

The methods of a component wrapper depend on the components that C++ registers. Sections 9.1 and 9.2 describe the two registered components.

The `name` property is not registered.

#### Position and coordinate conventions

Use **pixels** when you read or set an entity position with `GetPosition()` and `SetPosition()`.

```lua
local position = entity:GetPosition()
position.x = position.x + 100

entity:SetPosition(position)
```

The C++ entity methods convert between pixels and Box2D meters. They use the engine value `PIXELS_PER_METER`.

meters = pixels / PIXELS_PER_METER

pixels = meters x PIXELS_PER_METER

Use the same scale for entity creation, position access and rendering. Do not give pixel coordinates to Box2D as meters.

**Important:** A Box2D body position is usually the center of the body. Remember this when you place rectangles and circles.

`SetPosition()` changes the Box2D transform. It does not set a velocity. It does not move the body over time. If you call it each frame, the body teleports to the new position.

A static body must stay in one place. You can move a static body with `SetPosition()` for a simple demonstration. For a physics object that moves, use a kinematic or dynamic body.

### 8.2 `Entman` (`EntityManager`)

`Entman` gives functions to create entities. Lua cannot create an `EntityManager` with this binding.

**Functions**

| Function | Call style | Returns | Description |
|---|---|---|---|
| `Entman.MakeEntity(...)` | Member (colon) | See the C++ declaration | Creates an entity through the manager |
| `Entman.RemoveEntity(...)` | Member (colon) | See the C++ declaration | Removes an entity |
| `Entman.AddCircle(...)` | Static (dot) | `Entity*` | Creates a circle entity and registers it |
| `Entman.AddRect(...)` | Static (dot) | `Entity*` | Creates a rectangle entity and registers it |

`MakeEntity` and `RemoveEntity` are member functions. They need a manager object. The global `Entman` does not give Lua a manager object.

#### `AddCircle` arguments

| Position | Argument | Type |
|---:|---|---|
| 1 | `name` | String |
| 2 | `w` | `b2WorldId` |
| 3 | `pos` | `vec2f` |
| 4 | `radius` | Float |
| 5 | `col` | `ColorRGB` or `ColorRGBA` |
| 6 | `isStatic` | Boolean |
| 7 | `useMeters` | Boolean |

#### `AddRect` arguments

| Position | Argument | Type |
|---:|---|---|
| 1 | `name` | String |
| 2 | `w` | `b2WorldId` |
| 3 | `pos` | `vec2f` |
| 4 | `size` | `vec2f` |
| 5 | `col` | `ColorRGB` or `ColorRGBA` |
| 6 | `isStatic` | Boolean |
| 7 | `useMeters` | Boolean |

The color argument accepts `ColorRGB` or `ColorRGBA`.

**Units:** The `useMeters` argument sets the units that the C++ entity factory expects. If it is `false`, you give values in pixels. If it is `true`, you give values in meters.

The `isStatic` argument sets if the physics body is static.

**Example: create and keep a static rectangle**

```lua
local rectangle = Entman.AddRect(
    "Player",
    world_id,
    vec2f(400, 300),
    vec2f(50, 50),
    ColorRGB(255, 0, 0),
    true,   -- static body
    false   -- values in pixels
)

if rectangle then
    local position = rectangle:GetPosition()
    print(position)
end
```

The returned pointer refers to an entity that the entity manager owns. Keep the entity manager alive while you use the pointer. Do not use the Lua reference after the entity is removed or destroyed.

### 8.3 `EntityFactory`

`EntityFactory` gives functions to create entities. It does not add the entities to the entity manager.

Lua cannot create an `EntityFactory` object. Use a dot to call its functions.

| Function | Arguments | Returns |
|---|---|---|
| `EntityFactory.CreateCircleEntity(...)` | Same as `AddCircle` | Entity result that the C++ binding defines |
| `EntityFactory.CreateRectEntity(...)` | Same as `AddRect` | Entity result that the C++ binding defines |

Both functions accept `ColorRGB` or `ColorRGBA`.

**Example**

```lua
local coin = EntityFactory.CreateCircleEntity(
    "Coin",
    world_id,
    vec2f(100, 100),
    20,
    ColorRGBA(255, 215, 0, 255),
    false,
    false
)
```

**Ownership warning:** The ownership rules depend on the C++ return type. If the factory returns `std::unique_ptr<Entity>`, do not duplicate the ownership in Lua. Do not use the entity in a conflicting ownership context. Read the sol2 binding before you keep or transfer the result.

---

## 9. Component Types

Get a component from an entity with `entity:GetComponent(name)`. Use a colon to call the component functions.

**Important:** The `new` constructors of `DrawableComponent` and `PhysicsComponent` need a `std::unique_ptr` argument. Lua cannot supply this argument. Get components from entities that C++ creates. Do not create components in Lua.

### 9.1 `DrawableComponent`

Holds the object that the engine draws for an entity (an `sf::Drawable`). It also gives access to the texture.

**C++ registration**

```cpp
lua.new_usertype<sg::ECS::Components::DrawableComponent>("DrawableComponent",
    "GetDrawable",    &DrawableComponent::GetDrawable,
    "GetTransformable", &DrawableComponent::GetTransformable,
    "SetTexture",     sol::overload(/* Texture& , shared_ptr<Texture> */),
    "GetTexture",     &DrawableComponent::GetTexture
);
```

**Functions**

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `drawable:GetDrawable()` | None | Opaque value | Returns the SFML drawable. Lua cannot use its members. |
| `drawable:GetTransformable()` | None | Opaque value | Returns the SFML transformable. Lua cannot use its members. |
| `drawable:SetTexture(texture)` | `Texture` | Nothing | Applies the texture to the drawable |
| `drawable:GetTexture()` | None | `Texture` or `nil` | Returns the texture that is applied now |

**Rules**

- Get the texture from `TextureStore.GetTexture`. The store keeps the texture in memory for the life of the program.
- Do not pass `nil` to `SetTexture`.
- The texture covers the drawable. The drawable color tints the texture. Use `ColorRGB(255, 255, 255)` for the entity color to show the texture with no tint.
- `GetDrawable` and `GetTransformable` return types that are not registered in Lua. Lua can hold the values but cannot call functions on them.

**Example**

```lua
local drawable = rectangle:GetComponent("DrawableComponent")
local texture = TextureStore.GetTexture(texture_id)

if drawable and texture then
    drawable:SetTexture(texture)
end
```

### 9.2 `PhysicsComponent`

Holds the physics body of an entity.

**Functions**

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `physics:GetBody()` | None | Opaque value | Returns the physics body. Lua cannot use its members. |
| `physics:Update()` | See the C++ declaration | See the C++ declaration | Updates the component |
| `physics:SetPosition(pos)` | `vec2f` | Nothing | Sets the body position |
| `physics:GetPosition()` | None | `vec2f` | Returns the body position |

**Important:** Check the units that `PhysicsComponent::SetPosition` and `PhysicsComponent::GetPosition` use in the C++ code. `Entity:GetPosition()` and `Entity:SetPosition()` always use pixels. Use the entity functions in Lua code when you can.

`PhysicsComponent::Update` is normally called by the engine. Do not call it from a Lua script.

---

## 10. Lua Script Lifecycle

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

## 11. Complete Examples

### 11.1 Create the ground and walls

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

### 11.2 Read input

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

### 11.3 Move a static rectangle around the screen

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

### 11.4 Static rectangle with a texture

This example loads a texture. It creates a static rectangle and applies the texture to it. See `textured_rectangle.lua` for the full script.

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

## 12. Known Limits

- `Entman` does not give Lua a manager object for `MakeEntity` and `RemoveEntity`. Expose an object if scripts need these functions.
- C++ must register `b2WorldId`. C++ must assign `world_id` before scripts use it.
- `vec2`, `uvec2` and the color types do not expose the same operators as `vec2f`.
- `vec2f` does not expose division, unary negation or a length function in Lua.
- `GameWindow` has no general window-size function. It has only the read-only `resolution` property.
- `Mouse.ScaledPosition(scale)` needs a scale vector from the caller. The cursor can be outside the window.
- Input queries read the current state. There is no query for "just pressed" or "just released". A script must keep the previous state to find a change.
- The Lua update callback is named `update(dt)`. The engine calls it from its update path. It is not a separate Lua game loop.
- `Entity:GetPosition()` and `Entity:SetPosition(pos)` use pixels and convert to and from Box2D meters. Other APIs can use different units. Check the C++ code.
- `SetPosition()` changes the body transform. It does not set a velocity.
- A static body must stay in one place. Changing the transform of a static body is acceptable for a simple demonstration. It is not the correct method for a moving physics object.
- `Entman.AddRect` and `Entman.AddCircle` return pointers to entities that the entity manager owns. Do not keep or use a reference after the entity is destroyed.
- The ownership and lifetime of `EntityFactory` results depend on the C++ return type and the sol2 binding.
- `ColorRGB` and `ColorRGBA` have no `tostring` metamethod.
- An unsigned `uvec2` value cannot hold a negative coordinate.
- The Lua value `smath.PIXELS_PER_METER` is a copy of the C++ value at registration time.
- The `game_window` pointer is valid only while the game and window exist.
- The available component names and methods depend on the component wrappers that C++ registers.
- The `new` functions of `DrawableComponent` and `PhysicsComponent` cannot be used from Lua. They need a `std::unique_ptr` argument.
- `DrawableComponent:GetDrawable()`, `GetTransformable()` and `PhysicsComponent:GetBody()` return types that are not registered. Lua cannot call functions on the values.
- `sf::Texture` has no members in Lua. Lua can only pass a texture to `SetTexture`.
- `TextureStore` cannot unload a texture.
- `DrawableComponent:SetTexture` only works if the drawable of the entity supports textures. The drawable of a rectangle entity does.