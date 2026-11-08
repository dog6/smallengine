-- ===================================================
-- Auto-generated Level Script for SmallzComputing Engine
-- ===================================================
local world_id = world_id
local manager = Entman

local tex_id_1 = TextureStore.LoadTextureFromFile("assets/textures/crate.png")

-- Entity: Block
local ent_0 = manager.AddRect(
    "Block", world_id,
    vec2f.new(664.62, 658.46),
    vec2f.new(760.00, 67.69),
    ColorRGB.new(239, 68, 68),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_0 and ent_0:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_1 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(353.85, 564.62),
    vec2f.new(55.38, 90.08),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_1 and ent_1:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_2 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(481.54, 187.69),
    vec2f.new(71.92, 60.77),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_2 and ent_2:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_3 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(583.08, 196.92),
    vec2f.new(71.00, 60.00),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_3 and ent_3:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_4 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(533.85, 286.15),
    vec2f.new(71.00, 60.00),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_4 and ent_4:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_5 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(584.62, 376.92),
    vec2f.new(71.00, 60.00),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_5 and ent_5:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_6 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(487.69, 373.85),
    vec2f.new(71.00, 60.00),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_6 and ent_6:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_7 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(483.08, 81.54),
    vec2f.new(32.54, 98.46),
    ColorRGB.new(255, 255, 255),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_7 and ent_7:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

-- Entity: Block 1
local ent_8 = manager.AddRect(
    "Block 1", world_id,
    vec2f.new(930.77, 426.15),
    vec2f.new(32.00, 98.00),
    ColorRGB.new(16, 185, 129),
    true, false
)
if tex_id_1 ~= TextureStore.INVALID_TEXTURE then
    local tex = TextureStore.GetTexture(tex_id_1)
    local drw = ent_8 and ent_8:GetComponent("DrawableComponent")
    if tex and drw then drw:SetTexture(tex) end
end

print("Level exported successfully and loaded into engine.")