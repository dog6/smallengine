# Known Limits

[Index](index.md) | Previous: [Complete Examples](examples.md)

Things that the Lua bindings do not do, and rules that you must follow.

---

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

---

[Index](index.md) | Previous: [Complete Examples](examples.md)