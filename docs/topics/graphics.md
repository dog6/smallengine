# Graphics Types

[Index](index.md) | Previous: [Math Types](math.md) | Next: [Window and Input](window-and-input.md)

Colors and textures: `ColorRGB`, `ColorRGBA`, `TextureStore` and `sf::Texture`.

---

## `ColorRGB`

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

## `ColorRGBA`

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

## `TextureStore` and `sf::Texture`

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

[Index](index.md) | Previous: [Math Types](math.md) | Next: [Window and Input](window-and-input.md)