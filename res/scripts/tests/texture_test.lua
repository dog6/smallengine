-- textured_rectangle.lua
-- Creates a static rectangle entity and applies a texture to it.
--
-- Requirements:
--   * The texture file exists at TEXTURE_PATH (relative to the program working directory).
--   * C++ registered TextureStore, sf::Texture and DrawableComponent before this script runs.
--   * The globals game_window and world_id are set.

local TEXTURE_PATH = "D:/Projects/CPP/smallgame/res/sprites/tex_stone.png"
local RECT_SIZE    = vec2f(128, 128)

-- White color: the texture shows with no tint.
local WHITE = ColorRGB(255, 255, 255)

local STATIC_BODY = true
local USE_METERS  = false   -- position and size are in pixels

local rectangle = nil

local function Init()
    -- 1. Load the texture.
    local texture_id = TextureStore.LoadTextureFromFile(TEXTURE_PATH)
    if texture_id == TextureStore.INVALID_TEXTURE then
        print("Could not load texture: " .. TEXTURE_PATH)
        return
    end

    local texture = TextureStore.GetTexture(texture_id)
    if not texture then
        print("Could not get texture with index " .. tostring(texture_id))
        return
    end

    -- 2. Create the static rectangle in the center of the window.
    local center = vec2f(
        game_window.resolution.x * 0.5,
        game_window.resolution.y * 0.5
    )

    rectangle = Entman.AddRect(
        "TexturedRectangle",
        world_id,
        center,
        RECT_SIZE,
        WHITE,
        STATIC_BODY,
        USE_METERS
    )

    if not rectangle then
        print("Could not create the rectangle entity")
        return
    end

    -- 3. Apply the texture to the drawable component.
    local drawable = rectangle:GetComponent("DrawableComponent")
    if not drawable then
        print("The rectangle has no DrawableComponent")
        return
    end

    drawable:SetTexture(texture)
end

-- The engine calls update(dt) each frame. The rectangle is static, so nothing changes here.
function update(dt)
end

Init()