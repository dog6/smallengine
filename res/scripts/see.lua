-- ===================================================
-- Auto-generated Level Script for SmallzComputing Engine
-- ===================================================
local world_id = world_id
local manager = Entman

local tex_id_1 = TextureStore.LoadTextureFromFile("assets/textures/crate.png")

-- Entity: GameObject
local ent_0 = manager.AddRect(
    "GameObject", world_id,
    vec2f.new(261.54, 416.92),
    vec2f.new(103.08, 267.69),
    ColorRGB.new(16, 185, 129),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_0 and ent_0:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: GameObject
local ent_1 = manager.AddCircle(
    "GameObject", world_id,
    vec2f.new(640.00, 360.00),
    38.38,
    ColorRGB.new(16, 185, 129),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_1 and ent_1:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: GameObject
local ent_2 = manager.AddRect(
    "GameObject", world_id,
    vec2f.new(684.62, 529.23),
    vec2f.new(649.15, 68.54),
    ColorRGB.new(16, 185, 129),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_2 and ent_2:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

print("Level exported successfully and loaded into engine.")