# Lua Bindings Reference

This reference describes the C++ types and functions that Lua scripts can use in the SmallzComputing game engine. The bindings use **sol2**.

**Version 5 - Texture and component bindings**

## Pages

| Page | Contents |
|---|---|
| [Getting Started](getting-started.md) | Function call rules, registration order, global variables, script lifecycle |
| [Math Types](math.md) | `vec2`, `uvec2`, `vec2f`, `smath` |
| [Graphics Types](graphics.md) | `ColorRGB`, `ColorRGBA`, `TextureStore`, `sf::Texture` |
| [Window and Input](window-and-input.md) | `GameWindow`, `Key`, `MouseButton`, `Keyboard`, `Mouse` |
| [Entities and Components](entities-and-components.md) | `Entity`, `Entman`, `EntityFactory`, `DrawableComponent`, `PhysicsComponent` |
| [Complete Examples](examples.md) | Ground and walls, input, a moving rectangle, a textured rectangle |
| [Known Limits](known-limits.md) | Rules and limits of the Lua bindings |

The script [`textured_rectangle.lua`](textured_rectangle.lua) is the full script for the textured rectangle example.

## Where to start

1. Read [Getting Started](getting-started.md). It explains the function call rules and the globals.
2. Read the page for the system that you use.
3. Read [Known Limits](known-limits.md) before you write a large script.

## Changes from version 4

- `TextureStore` is documented. See [Graphics Types](graphics.md#texturestore-and-sftexture).
- `DrawableComponent` is documented. See [Entities and Components](entities-and-components.md#drawablecomponent).
- `PhysicsComponent` is documented. See [Entities and Components](entities-and-components.md#physicscomponent).
- The registration order includes `TextureStore`, `sf::Texture` and the component types. See [Getting Started](getting-started.md#registration-order).
- A new example shows a static rectangle with a texture. See [Complete Examples](examples.md#static-rectangle-with-a-texture).
- The list of known limits is updated.