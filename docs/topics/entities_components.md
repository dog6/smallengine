# Entities and Components

[Index](index.md) | Previous: [Window and Input](window-and-input.md) | Next: [Complete Examples](examples.md)

Entities, the entity manager, the entity factory, and the components that an entity holds.

---

## Entity Types

### `Entity`

An entity is a game object that holds components.

**Functions**

Use a colon to call member functions.

| Function | Arguments | Returns | Description |
|---|---|---|---|
| `entity:AddComponent(name)` | Component type name | Component wrapper | Adds a component and returns its wrapper |
| `entity:GetComponent(name)` | Component type name | Component wrapper or `nil` | Returns the component of that type |
| `entity:GetPosition()` | None | `vec2f` | Returns the position of the entity in pixels |
| `entity:SetPosition(pos)` | `vec2f` | Nothing | Sets the position of the entity in pixels |
| `entity:Move(...)` | See the C++ declaration | See the C++ declaration | Moves the entity |
| `entity:SetLinearVelocity(...)` | See the C++ declaration | See the C++ declaration | Sets the linear velocity of the physics body |
| `entity:GetLinearVelocity()` | None | See the C++ declaration | Returns the linear velocity of the physics body |

Check the C++ declarations of `Move`, `SetLinearVelocity` and `GetLinearVelocity` for the argument types and units.

The methods of a component wrapper depend on the components that C++ registers. The [Component Types](#component-types) section describes the two registered components.

If the component name is not `PhysicsComponent` or `DrawableComponent`, Lua gets the base `Component` object. This object has no functions.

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

**Important:** A Box2D body position is usually the center of the body. Remember this when you place rectangles, circles and lines. The position of a line entity is the midpoint of the line.

`SetPosition()` changes the Box2D transform. It does not set a velocity. It does not move the body over time. If you call it each frame, the body teleports to the new position.

A static body must stay in one place. You can move a static body with `SetPosition()` for a simple demonstration. For a physics object that moves, use a kinematic or dynamic body.

### `Entman` (`EntityManager`)

`Entman` gives functions to create entities. The global `entman` is the entity manager object.

Lua is case sensitive. `Entman` (upper case) is the type table. `entman` (lower case) is the manager object.

**Functions**

| Function | Call style | Returns | Description |
|---|---|---|---|
| `entman:MakeEntity(...)` | Member (colon) | See the C++ declaration | Creates an entity through the manager |
| `entman:RemoveEntity(...)` | Member (colon) | See the C++ declaration | Removes an entity |
| `Entman.AddCircle(...)` | Static (dot) | `Entity*` | Creates a circle entity and registers it |
| `Entman.AddRect(...)` | Static (dot) | `Entity*` | Creates a rectangle entity and registers it |

`MakeEntity` and `RemoveEntity` are member functions. Call them on the `entman` object. A call on the `Entman` table does not work.

There is no `AddLine` function. A line entity that `EntityFactory.CreateLineEntity` creates is not registered with the manager.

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

### `EntityFactory`

`EntityFactory` gives functions to create entities. It does not add the entities to the entity manager.

Lua cannot create an `EntityFactory` object. Use a dot to call its functions.

| Function | Arguments | Returns |
|---|---|---|
| `EntityFactory.CreateCircleEntity(...)` | Same as `AddCircle` | Entity result that the C++ binding defines |
| `EntityFactory.CreateRectEntity(...)` | Same as `AddRect` | Entity result that the C++ binding defines |
| `EntityFactory.CreateLineEntity(...)` | See the two forms below | Entity result that the C++ binding defines |

All functions accept `ColorRGB` or `ColorRGBA`.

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

#### `CreateLineEntity`

`CreateLineEntity` creates a line between two points. The line has a thickness.

The physics shape is a capsule. The capsule has round ends. Its radius is half of the thickness. The drawn shape is a rectangle that is longer than the line by the thickness.

The body is at the midpoint of the line. Use `entity:GetPosition()` to get the midpoint.

The function has two forms. Lua selects the form from the number of arguments.

**Form 1: start point and end point (8 arguments)**

| Position | Argument | Type |
|---:|---|---|
| 1 | `name` | String |
| 2 | `w` | `b2WorldId` |
| 3 | `start` | `vec2f` |
| 4 | `end` | `vec2f` |
| 5 | `thickness` | Float |
| 6 | `col` | `ColorRGB` or `ColorRGBA` |
| 7 | `isStatic` | Boolean |
| 8 | `useMeters` | Boolean |

**Form 2: start point, direction and distance (9 arguments)**

| Position | Argument | Type |
|---:|---|---|
| 1 | `name` | String |
| 2 | `w` | `b2WorldId` |
| 3 | `start` | `vec2f` |
| 4 | `dir` | `vec2f` |
| 5 | `dist` | Float |
| 6 | `thickness` | Float |
| 7 | `col` | `ColorRGB` or `ColorRGBA` |
| 8 | `isStatic` | Boolean |
| 9 | `useMeters` | Boolean |

The function normalizes `dir`. The vector can have any length, but it must not be zero.

The end point is `start + dir * dist`.

**Units:** If `useMeters` is `false`, all values are in pixels. If `useMeters` is `true`, `start`, `end`, `thickness` and `dist` are in meters.

**Rules**

- `CreateLineEntity` does not register the entity with the entity manager. The engine does not update or draw the entity until it is registered.
- No Lua function can register the entity at this time.

**Example**

```lua
-- Start point and end point
local wall_a = EntityFactory.CreateLineEntity(
    "WallA", world_id,
    vec2f(100, 100), vec2f(500, 300),
    8, ColorRGB(255, 255, 255), true, false
)

-- Start point, direction and distance
local wall_b = EntityFactory.CreateLineEntity(
    "WallB", world_id,
    vec2f(100, 400), vec2f(1, 0), 300,
    8, ColorRGB(255, 255, 255), true, false
)
```

## Component Types

Get a component from an entity with `entity:GetComponent(name)`. Use a colon to call the component functions.

**Important:** Lua cannot create `DrawableComponent` or `PhysicsComponent` objects. Both types use `sol::no_constructor`. Get components from entities that C++ creates.

### `DrawableComponent`

Holds the object that the engine draws for an entity (an `sf::Drawable`). It also gives access to the texture.

**C++ registration**

```cpp
lua.new_usertype<DrawableComponent>("DrawableComponent",
    sol::no_constructor,

    "GetDrawable",      &DrawableComponent::GetDrawable,
    "GetTransformable", &DrawableComponent::GetTransformable,
    "SetTexture", [](DrawableComponent& self, sf::Texture& tex) {
        self.SetTexture(tex);
    },
    "GetTexture",       &DrawableComponent::GetTexture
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
- `SetTexture` accepts a `Texture` only. It has no other overload.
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

### `PhysicsComponent`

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

[Index](index.md) | Previous: [Window and Input](window-and-input.md) | Next: [Complete Examples](examples.md)