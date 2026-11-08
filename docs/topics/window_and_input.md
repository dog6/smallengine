# Window and Input

[Index](index.md) | Previous: [Graphics Types](graphics.md) | Next: [Entities and Components](entities-and-components.md)

The game window, and the keyboard and mouse input functions.

---

## Core Types

### `GameWindow`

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

## Input Types

`InputLuaBindings` provides the input bindings. They read the current state of the keyboard and mouse. They do not give event callbacks.

### `Key`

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

### `MouseButton`

A read-only table of mouse button names.

| Name | Description |
|---|---|
| `Left` | Left mouse button |
| `Right` | Right mouse button |
| `Middle` | Middle mouse button |
| `Extra1` | First extra mouse button |
| `Extra2` | Second extra mouse button |

### `Keyboard`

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

### `Mouse`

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

[Index](index.md) | Previous: [Graphics Types](graphics.md) | Next: [Entities and Components](entities-and-components.md)