# Math Types

[Index](index.md) | Previous: [Getting Started](getting-started.md) | Next: [Graphics Types](graphics.md)

The vector types `vec2`, `uvec2` and `vec2f`, and the `smath` table.

---

## `vec2`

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

## `uvec2`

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

## `vec2f`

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

## `smath`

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

[Index](index.md) | Previous: [Getting Started](getting-started.md) | Next: [Graphics Types](graphics.md)