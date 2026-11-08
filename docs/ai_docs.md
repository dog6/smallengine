# SmallzComputing Engine: Lua API (v5, compact)

Lua 5.x scripts run in sol2. C++ is SFML 3 + Box2D. Use this file as the full API reference.

## Call rules
- `:` for object members (`v:pixelsToMeters()`, `entity:GetPosition()`, `game_window:close()`).
- `.` for static functions and tables: `Entman.*`, `EntityFactory.*`, `Keyboard.*`, `Mouse.*`, `TextureStore.*`, `smath.*`.
- A `:` on a static function sends the table as argument 1 and gives a type error.
- `vec2f * number` only (vector on the left).
- Global `update(dt)` (lowercase) runs each frame. `dt` is in seconds. `Init` is NOT called by the engine: call your own `Init()` at the end of the script.
- Always check for `nil` and `INVALID_TEXTURE`. Pointers can be `nil`.

## Globals
| Name | Type | Note |
|---|---|---|
| `game_window` | GameWindow* | Do not copy. Valid while the game runs. |
| `world_id` | b2WorldId | Pass as `w` to entity creation. Opaque. |

## Math
- `vec2(x,y)`, `uvec2(x,y)` (unsigned), `vec2f(x,y)`. All also have `.new(...)` and a no-argument form. Fields `x`, `y` read/write. `tostring` works.
- `vec2f`: `a+b`, `a-b`, `a*s`, `a==b`, `v:pixelsToMeters()`, `v:metersToPixels()` (both return a copy).
- No division, negation or length on any vector.
- `smath.random_int(a,b)`, `smath.random_float(a,b)` (argument forms: see C++), `smath.PIXELS_PER_METER` (number, copy).

## Graphics
- `ColorRGB(r,g,b)`, `ColorRGBA(r,g,b,a)`. Channels 0-255 (clamped). Fields `r g b (a)` read/write. No `tostring`.
- Textures (static table `TextureStore`):
  - `TextureStore.INVALID_TEXTURE` = 65535
  - `TextureStore.LoadTextureFromFile(path) -> index | INVALID_TEXTURE` (path relative to program working directory)
  - `TextureStore.GetTexture(index) -> Texture | nil`
  - `Texture` has no Lua members. Only pass it to `DrawableComponent:SetTexture`.
  - Textures cannot be unloaded. Max 65535.

## Window (`game_window`, colon calls)
`.resolution` (uvec2, read-only), `:is_open() -> bool`, `:close()`, `:set_title(str)`, `:set_vsync(bool)`, `:set_framerate_limit(uint)` (0 = none).

## Input (polling only: no events, no "just pressed")
- `Key.<Name>`: `A`..`Z`, `Num0`..`Num9`, `Numpad0`..`Numpad9`, `Add Subtract Multiply Divide`, `F1`..`F15`, `Left Right Up Down`, `Escape Space Enter Backspace Tab Insert Delete Home End PageUp PageDown Pause Menu`, `LControl RControl LShift RShift LAlt RAlt LSystem RSystem`, `LBracket RBracket Semicolon Comma Period Apostrophe Slash Backslash Grave Equal Hyphen`.
- `MouseButton.Left|Right|Middle|Extra1|Extra2`.
- `Keyboard.IsDown(k)`, `.IsUp(k)`, `.AnyDown(k,...)`, `.AllDown(k,...)`, `.Axis(neg, pos, scale=1)` -> `scale` (only pos), `-scale` (only neg), `0` (both or none).
- `Mouse.IsDown(b)`, `.IsUp(b)`, `.AnyDown(b,...)`, `.AllDown(b,...)`, `.Axis(neg, pos, scale=1)`, `.Position() -> vec2f` (window pixels, can be outside the window), `.ScaledPosition(vec2f) -> vec2f` (per-axis multiply).
- To detect a press, store the previous state in your script and compare.

## Entities
Create (static, dot calls). Both return `Entity*` (owned by the manager) or `nil`:
```
Entman.AddRect  (name, w, pos, size,   col, isStatic, useMeters)
Entman.AddCircle(name, w, pos, radius, col, isStatic, useMeters)
```
`name` string; `w` = `world_id`; `pos` center, `vec2f`; `size` `vec2f`; `radius` float; `col` ColorRGB or ColorRGBA; `isStatic` bool (static body); `useMeters` bool (`false` = pixels, `true` = meters).

- `EntityFactory.CreateRectEntity(...)` and `.CreateCircleEntity(...)`: same arguments, but do not register with the manager. Return/ownership type unclear: avoid keeping the result.
- `Entman:MakeEntity(...)`, `Entman:RemoveEntity(...)` need a manager object that Lua does not have: do not use.
- `Entity` (colon calls): `:AddComponent(name)`, `:GetComponent(name)` (component wrapper or nil), `:GetPosition() -> vec2f` (pixels), `:SetPosition(vec2f)` (pixels). No `name` property.
- Do not use an entity after it is removed or destroyed.

## Components (get from an entity; do not construct in Lua)
- `DrawableComponent` (`entity:GetComponent("DrawableComponent")`): `:SetTexture(Texture)` (never `nil`), `:GetTexture() -> Texture|nil`, `:GetDrawable()` and `:GetTransformable()` (opaque).
- `PhysicsComponent`: `:GetPosition()`, `:SetPosition(vec2f)` (units unverified: prefer `Entity` methods), `:GetBody()` (opaque), `:Update()` (engine calls it: do not call).
- The color multiplies the texture. Use `ColorRGB(255,255,255)` to show the texture untinted.

## Physics and units
- Lua uses pixels. C++ converts to Box2D meters: `meters = pixels / PIXELS_PER_METER`.
- Position = body center (Box2D). Place by center.
- `SetPosition` teleports the transform. It sets no velocity. Do not call it each frame on a static body for real physics: it is only for demonstrations. Use kinematic/dynamic bodies for physics movement (Lua cannot create them: no API for it yet).

## Example: static rectangle with a texture
```lua
local rectangle = nil

local function Init()
    local id = TextureStore.LoadTextureFromFile("assets/textures/crate.png")
    if id == TextureStore.INVALID_TEXTURE then return end
    local texture = TextureStore.GetTexture(id)
    if not texture then return end

    rectangle = Entman.AddRect(
        "Crate", world_id,
        vec2f(game_window.resolution.x * 0.5, game_window.resolution.y * 0.5),
        vec2f(128, 128),
        ColorRGB(255, 255, 255),
        true,    -- static
        false)   -- pixels
    if not rectangle then return end

    local drawable = rectangle:GetComponent("DrawableComponent")
    if drawable then drawable:SetTexture(texture) end
end

function update(dt)
    if not rectangle then return end
    local p = rectangle:GetPosition()
    p.x = p.x + Keyboard.Axis(Key.A, Key.D, 200) * dt
    rectangle:SetPosition(p)          -- teleport move (demo only)
end

Init()
```

## Walls helper pattern
Full-width floor: `Entman.AddRect("Ground", world_id, vec2f(W*0.5, H-16), vec2f(W,32), col, true, false)` with `W,H = game_window.resolution.x, .y`. Left wall center `(16, H*0.5)`, size `(32, H)`. Right wall center `(W-16, H*0.5)`.

## Host setup (C++, only if you edit the engine)
Register types before assigning globals that use them. Order: Vec2/UVec2/Vec2f, Color, `sf::Texture` + TextureStore, GameWindow, Input, Drawable/Physics components, Entity/EntityManager/EntityFactory, math, `b2WorldId` + `world_id`, `game_window`, then load the script. Assigning an object before its type is registered gives a wrong metatable.

## Not available / assumptions
- Not exposed: vector division/length, tostring for colors, window size beyond `resolution`, input events, body creation of other types, component construction, texture unloading, `Texture`/Drawable members.
- Unverified: the component name string `"DrawableComponent"` for `GetComponent`; `PhysicsComponent` position units; `EntityFactory` return ownership. Check the C++ code before you rely on them.