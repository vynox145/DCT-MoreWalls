-- More Walls: real see-through glass and glowing light strips.
-- The ModKit paints every material of an OBJ file with the wall's own solid paint. This script swaps the
-- material of the panes and the light strips once the model is on a placed wall. Only looks: nothing is
-- saved or sent, so every player's game does it for itself.

local ids = {
  "MoreWallWindow2m", "MoreWallDoor2m", "MoreWallGlass2m", "MoreWallWindow1m", "MoreWallDoor1m",
  "MoreWall50cm", "MoreWall25cm", "MoreWallPost", "MoreGlassPartition25cm",
  "MoreWallPanorama2m", "MoreWallLoft2m", "MoreWallLoft1m", "MoreWallRibbon2m",
  "MoreWallConcrete2m", "MoreWallConcrete1m", "MoreWallServer2m", "MoreWallServer1m",
  "MoreWallVent2m", "MoreWallHazard2m", "MoreWallDarkDoor1m",
}

local GLASS_MATERIAL = "/Engine/EngineMaterials/Widget3DPassThrough_Translucent_OneSided.Widget3DPassThrough_Translucent_OneSided"
local GLOW_MATERIAL = "/Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial"
local TEXTURE_LIBRARY = "/Script/Engine.Default__KismetRenderingLibrary"

-- Section names from the .mtl files.
local GLASS = { MW_GlassBlue = true }
local GLOW = { MW_LedBlue = { 0.03, 0.45, 1.0 } }

local cfg = DCT.config({ glass = "normal" })
local PICTURES = { clear = "clear.png", normal = "normal.png", dark = "dark.png" }
local picture = DCT.mod.dir .. "/glass/" .. (PICTURES[cfg.glass] or PICTURES.normal)

local warned = {}
local function warn_once(key, text)
  if warned[key] then return end
  warned[key] = true
  DCT.warn("%s", text)
end

local function dynamic(component, index, path)
  local source = DCT.object(path)
  if not source then error("material not found: " .. path, 0) end
  local material = component:CreateDynamicMaterialInstance(index, source, FName("None"))
  if not DCT.valid(material) then error("material not created", 0) end
  return material
end

-- The tint lives in the alpha of a small PNG. It is read again for each round that builds glass instead of
-- being kept: the engine may throw it away once the last pane is gone.
local function load_tint()
  local library = DCT.object(TEXTURE_LIBRARY)
  local texture = library and library:ImportFileAsTexture2D(DCT.world(), picture)
  if not DCT.valid(texture) then error("glass picture not loaded: " .. picture, 0) end
  return texture
end

local done = setmetatable({}, { __mode = "k" })   -- looks that are finished

local function finish(look, round)
  local component = look.component
  component:SetCastShadow(false)
  for i, section in ipairs(look.model.sections) do
    local index = i - 1
    local glow = GLOW[section.material]
    if GLASS[section.material] then
      local before = component:GetMaterial(index)
      local ok, err = pcall(function()
        round.tint = round.tint or load_tint()
        dynamic(component, index, GLASS_MATERIAL):SetTextureParameterValue(FName("SlateUI"), round.tint)
      end)
      if not ok then
        -- Back to the solid blue pane: better than one with a half-made material.
        if DCT.valid(before) then pcall(function() component:SetMaterial(index, before) end) end
        warn_once("glass", "see-through glass is not available, panes stay solid: " .. tostring(err))
      end
    elseif glow then
      local ok, err = pcall(function()
        dynamic(component, index, GLOW_MATERIAL):SetVectorParameterValue(FName("Color"),
          { R = glow[1], G = glow[2], B = glow[3], A = 1 })
      end)
      if not ok then warn_once("glow", "light strips do not glow: " .. tostring(err)) end
    end
  end
end

DCT.every(500, function()
  local round = {}
  for _, id in ipairs(ids) do
    for _, actor in ipairs(DCT.placed(id)) do
      local look = DCT.valid(actor) and DCT.mesh.look_of(actor)
      if look and not done[look] and DCT.valid(look.component) then
        done[look] = true   -- first, so a wall that fails is not tried twice a second
        local ok, err = pcall(finish, look, round)
        if not ok then warn_once("wall", "a wall could not be finished: " .. tostring(err)) end
      end
    end
  end
end)
