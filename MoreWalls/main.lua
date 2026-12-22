-- More Walls: everything about the walls that the ModKit can't read from an OBJ file.
--   * see-through and switchable glass, light strips, printed signs (materials of the model's sections)
--   * the sliding glass door, the switch of the smart glass and the button of the sign wall
--   * collision of the walls with a power, network, water, drain or air line
-- Each game does this for itself. Only the state of switches is stored, in the ModKit's data of the save.

local IDS = {
  "MoreWallWindow2m", "MoreWallDoor2m", "MoreWallGlass2m", "MoreWallWindow1m",
  "MoreWallDoor1m", "MoreWall50cm", "MoreWall25cm", "MoreWallPost",
  "MoreGlassPartition25cm", "MoreWallPanorama2m", "MoreWallLoft2m", "MoreWallLoft1m",
  "MoreWallRibbon2m", "MoreWallConcrete2m", "MoreWallConcrete1m", "MoreWallServer2m",
  "MoreWallServer1m", "MoreWallVent2m", "MoreWallHazard2m", "MoreWallDarkDoor1m",
  "MoreWallWhite2m", "MoreWallWhite1m", "MoreWallBlack2m", "MoreWallBlack1m",
  "MoreWallRed2m", "MoreWallRed1m", "MoreWallBlue2m", "MoreWallBlue1m",
  "MoreWallWood2m", "MoreWallWood1m", "MoreWallPowerLine25cm", "MoreWallPowerLine1m",
  "MoreWallNetworkLine25cm", "MoreWallNetworkLine1m", "MoreWallWaterLine25cm", "MoreWallWaterLine1m",
  "MoreWallDrainLine25cm", "MoreWallDrainLine1m", "MoreWallAirLine25cm", "MoreWallAirLine1m",
  "MoreWallAirLine2m", "MoreWallSmart2m", "MoreWallSlide2m", "MoreWallSign2m",
  "MoreWallLogo2m", "MoreWallPostWhite", "MoreWallPostConcrete", "MoreWallPostServer",
  "MoreWallPostLoft", "MoreWallHalfConcrete1m", "MoreWallHalfGlass1m", "MoreWallHalfServer1m",
  "MoreWallBrick2m", "MoreWallBrick1m", "MoreWallTile2m", "MoreWallTile1m",
  "MoreWallAcoustic2m", "MoreWallAcoustic1m", "MoreWallPrivacy2m", "MoreWallPrivacy1m",
  "MoreWallSmart1m", "MoreWallSlideDark2m", "MoreWallConcreteDoor1m", "MoreWallWoodDoor1m",
  "MoreWallStatus2m",
}
-- Walls with a line through them. Each is a repeater of the game: how wide it is in cm.
local LINES = {
  MoreWallPowerLine25cm = 24,
  MoreWallPowerLine1m = 99,
  MoreWallNetworkLine25cm = 24,
  MoreWallNetworkLine1m = 99,
  MoreWallWaterLine25cm = 24,
  MoreWallWaterLine1m = 99,
  MoreWallDrainLine25cm = 24,
  MoreWallDrainLine1m = 99,
  MoreWallAirLine25cm = 24,
  MoreWallAirLine1m = 99,
  MoreWallAirLine2m = 199,
}

local MAT = "/Engine/EngineMaterials/"
local SEE_THROUGH = MAT .. "Widget3DPassThrough_Translucent_OneSided.Widget3DPassThrough_Translucent_OneSided"
local PRINT = MAT .. "Widget3DPassThrough_Opaque_OneSided.Widget3DPassThrough_Opaque_OneSided"
local GLOW = MAT .. "EmissiveMeshMaterial.EmissiveMeshMaterial"
local TEXTURE_LIBRARY = "/Script/Engine.Default__KismetRenderingLibrary"
local MESH_COMPONENT = "/Script/Engine.StaticMeshComponent"
local CUBE = "/Engine/BasicShapes/Cube.Cube"

local PAWN, FOCUS = 2, 16           -- collision channels: people, and what the player looks at
local IGNORE, BLOCK = 0, 2

local cfg = DCT.config({ glass = "normal", led = "blue", led_status = true, last_version = "" })
local TINTS = { clear = "clear", normal = "normal", dark = "dark" }
local TINT = TINTS[cfg.glass] or "normal"
local LEDS = { blue = { 0.03, 0.45, 1.0 }, white = { 0.85, 0.92, 1.0 }, green = { 0.05, 1.0, 0.25 },
  purple = { 0.45, 0.08, 1.0 }, orange = { 1.0, 0.32, 0.02 } }
local LED = LEDS[cfg.led] or LEDS.blue
local RED, YELLOW = { 1.0, 0.03, 0.02 }, { 1.0, 0.55, 0.02 }
local SIGNS = 6

local DIR = tostring(DCT.mod.dir)
local valid = DCT.valid

-- Words in the game's language. English for every other one.
local WORDS = {
  en = { smart = "Smart glass", switch = "Switch", sign = "Sign", next = "Next sign", hello = "More Walls %s: %d walls in the build menu, tab \"%s\"" },
  de = { smart = "Smart-Glas", switch = "Umschalten", sign = "Schild", next = "Nächstes Schild", hello = "More Walls %s: %d Wände im Bau-Menü, Tab \"%s\"" },
  fr = { smart = "Verre intelligent", switch = "Basculer", sign = "Panneau", next = "Panneau suivant", hello = "More Walls %s : %d murs dans le menu de construction, onglet « %s »" },
  es = { smart = "Cristal inteligente", switch = "Cambiar", sign = "Cartel", next = "Siguiente cartel", hello = "More Walls %s: %d paredes en el menú de construcción, pestaña \"%s\"" },
  it = { smart = "Vetro smart", switch = "Cambia", sign = "Cartello", next = "Cartello successivo", hello = "More Walls %s: %d pareti nel menu di costruzione, scheda \"%s\"" },
  pt = { smart = "Vidro inteligente", switch = "Alternar", sign = "Placa", next = "Próxima placa", hello = "More Walls %s: %d paredes no menu de construção, aba \"%s\"" },
  pl = { smart = "Smart szkło", switch = "Przełącz", sign = "Tablica", next = "Następna tablica", hello = "More Walls %s: %d ścian w menu budowy, karta \"%s\"" },
  ru = { smart = "Смарт-стекло", switch = "Переключить", sign = "Табличка", next = "Следующая табличка", hello = "More Walls %s: стен в меню строительства: %d, вкладка \"%s\"" },
  tr = { smart = "Akıllı cam", switch = "Değiştir", sign = "Tabela", next = "Sonraki tabela", hello = "More Walls %s: inşa menüsünde %d duvar, sekme \"%s\"" },
  zh = { smart = "智能玻璃", switch = "切换", sign = "标牌", next = "下一个标牌", hello = "More Walls %s：建造菜单中有 %d 种墙，标签页“%s”" },
  ja = { smart = "スマートガラス", switch = "切り替え", sign = "標識", next = "次の標識", hello = "More Walls %s：建設メニューに%d種類の壁、タブ「%s」" },
}
-- Asked each time: at load time the game does not know its language yet.
local function language()
  local ok, l = pcall(DCT.language)
  l = ok and tostring(l):sub(1, 2):lower() or "en"
  return WORDS[l] and l or "en"
end
local function word(key) return WORDS[language()][key] end

local warned = {}
local function warn_once(key, text)
  if warned[key] then return end
  warned[key] = true
  DCT.warn("%s", text)
end

local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close() end
  return f ~= nil
end

-- A logo next to the mod's folder comes first: updating the mod replaces the folder, but not that file.
local LOGO = DIR .. "/logo.png"
do
  local own = DIR:gsub("[/\\]+$", ""):match("^(.*)[/\\][^/\\]+$")
  if own and exists(own .. "/MoreWalls-logo.png") then LOGO = own .. "/MoreWalls-logo.png" end
end

-- Switch positions of this save --------------------------------------------------------------

if DCT.save_data then pcall(DCT.save_data) end   -- starts the watch, so the table is there after a load

local function key_of(p) return string.format("%d_%d_%d", math.floor(p.x + 0.5), math.floor(p.y + 0.5), math.floor(p.z + 0.5)) end
local function stored(p)
  local ok, t = pcall(function() return DCT.save_data and DCT.save_data() end)
  return ok and type(t) == "table" and t[key_of(p)] or nil
end
local function store(p, v)
  pcall(function()
    local t = DCT.save_data and DCT.save_data()
    if type(t) == "table" then t[key_of(p)] = v end
  end)
end

-- Materials ----------------------------------------------------------------------------------

-- Pictures are read again for each round instead of being kept: the engine may throw a picture away once the
-- last wall that shows it is gone.
local function picture(round, path)
  local t = round[path]
  if t and valid(t) then return t end
  local library = DCT.object(TEXTURE_LIBRARY)
  t = library and library:ImportFileAsTexture2D(DCT.world(), path)
  if not valid(t) then error("picture not loaded: " .. path, 0) end
  round[path] = t
  return t
end

local function dynamic(component, index, path)
  local source = DCT.object(path)
  if not source then error("material not found: " .. path, 0) end
  local m = component:CreateDynamicMaterialInstance(index, source, FName("None"))
  if not valid(m) then error("material not created", 0) end
  return m
end

-- Puts a picture on a section. If that fails the section keeps the solid colour it had.
local function show(component, index, material, path, round)
  local before = component:GetMaterial(index)
  local ok, m = pcall(function()
    local t = picture(round, path)
    local d = dynamic(component, index, material)
    d:SetTextureParameterValue(FName("SlateUI"), t)
    return d
  end)
  if ok then return m end
  if valid(before) then pcall(function() component:SetMaterial(index, before) end) end
  warn_once(material, "a picture or see-through glass is not available, the surface stays solid: " .. tostring(m))
  return nil
end

local function colour(material, c)
  material:SetVectorParameterValue(FName("Color"), { R = c[1], G = c[2], B = c[3], A = 1 })
end

local function texture_file(name) return DIR .. "/textures/" .. name .. ".png" end
-- Pictures with words on them: one folder per language.
local function printed(name) return texture_file(language() .. "/" .. name) end

local function paint(look, wall, round)
  local component = look.component
  component:SetCastShadow(false)
  for i, section in ipairs(look.model.sections) do
    local index, name = i - 1, section.material
    if name == "MW_GlassBlue" then
      show(component, index, SEE_THROUGH, texture_file(TINT), round)
    elseif name == "MW_SmartGlass" then
      wall.pane = show(component, index, SEE_THROUGH, texture_file(wall.state == 1 and "milk" or TINT), round)
    elseif name == "MW_FrostGlass" then
      show(component, index, SEE_THROUGH, texture_file("milk"), round)
    elseif name == "MW_Tex_status0" then
      wall.board = show(component, index, PRINT, printed("status" .. (type(DCT.rack) == "function" and 0 or 3)), round)
      wall.shown = 0
    elseif name == "MW_LedBlue" then
      local ok, m = pcall(dynamic, component, index, GLOW)
      if ok then
        pcall(colour, m, LED)
        wall.strips = wall.strips or {}
        wall.strips[#wall.strips + 1] = m
      else
        warn_once("glow", "light strips do not glow: " .. tostring(m))
      end
    elseif name == "MW_Tex_sign1" then
      wall.sign = show(component, index, PRINT, printed("sign" .. (wall.state or 1)), round)
    elseif name == "MW_Tex_logo" then
      show(component, index, PRINT, LOGO, round)
    else
      local label = name:match("^MW_Tex_(.+)$")
      if label then show(component, index, PRINT, printed(label), round) end
    end
  end
end

-- Places -------------------------------------------------------------------------------------

local function place_of(actor)
  local l, r = actor:K2_GetActorLocation(), actor:K2_GetActorRotation()
  return { x = l.X, y = l.Y, z = l.Z, yaw = r.Yaw }
end
local function same_place(a, b)
  return math.abs(a.x - b.x) < 0.5 and math.abs(a.y - b.y) < 0.5 and math.abs(a.z - b.z) < 0.5
    and math.abs((a.yaw - b.yaw + 180) % 360 - 180) < 0.5
end
-- cm in front of (x) and beside (y) the wall -> direction in the world
local function turned(p, x, y)
  local a = math.rad(p.yaw)
  local c, s = math.cos(a), math.sin(a)
  return x * c - y * s, x * s + y * c
end

-- An invisible box that belongs to the wall. It stops people, and with `aim` also the player's look, so the wall can
-- be picked anywhere. Cables, building and everything else pass through.
local function solid(actor, x, y, z, sx, sy, sz, aim)
  local class, cube = DCT.object(MESH_COMPONENT), DCT.object(CUBE)
  if not class or not cube then error("engine shapes not found", 0) end
  local c = actor:AddComponentByClass(class, false, { Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
    Translation = { X = x, Y = y, Z = z }, Scale3D = { X = sx / 100, Y = sy / 100, Z = sz / 100 } }, false)
  if not valid(c) then error("box not created", 0) end
  c:SetHiddenInGame(true, false)
  c:SetCastShadow(false)
  c:SetStaticMesh(cube)
  c:SetCollisionResponseToAllChannels(IGNORE)
  c:SetCollisionResponseToChannel(PAWN, BLOCK)
  if aim then c:SetCollisionResponseToChannel(FOCUS, BLOCK) end
  c:SetCollisionEnabled(3)
  return c
end

-- Walls with a line -----------------------------------------------------------------------------

-- The box of the game's repeater sticks out of the wall at floor level: nobody should trip over something invisible.
local function no_tripping(actor)
  local list = actor:K2_GetComponentsByClass(DCT.object(MESH_COMPONENT))
  for i = 1, #list do
    local c = list[i]
    if type(c) == "userdata" and c.get then c = c:get() end
    if valid(c) then c:SetCollisionResponseToChannel(PAWN, IGNORE) end
  end
end

-- The device of the game inside the wall must not be seen. The ModKit hides what is visible at the moment the model is
-- put on, but the game shows parts of its device again later (seen in game: a network strip at the foot of its wall),
-- for example after the building animation or when a cable changes. Sockets and cables stay as they are.
local BODY = { "Body", "Box", "Lid", "Strip", "Skid", "Plinth", "Fins", "ArtMesh", "StatusLed", "StatusText", "Screen", "ScreenBezel",
  "StackCollar", "AlarmLight", "InputMark", "OutputMark" }

local function hide_part(c)
  if not valid(c) then return end
  if c:IsVisible() then c:SetVisibility(false, false) end
  if c.bHiddenInGame ~= true then c:SetHiddenInGame(true, false) end
end

local function hide_device(wall)
  local look, actor = wall.look, wall.actor
  if look.hide_originals then look:hide_originals() end
  for _, c in ipairs(look.hidden or {}) do hide_part(c) end
  if not wall.line then return end
  for _, name in ipairs(BODY) do
    local ok, c = pcall(function() return actor[name] end)
    if ok and type(c) == "userdata" then pcall(hide_part, c) end
  end
  pcall(function()
    local parts = actor.BlockoutParts
    for i = 1, #parts do hide_part(parts[i]) end
  end)
end

-- Often in the first ten seconds, then every three seconds for walls with a line. The other walls have nothing that
-- comes back.
local function hide_again(wall, tick)
  wall.age = (wall.age or 0) + 1
  if wall.age <= 20 or wall.line and (tick + wall.number) % 6 == 0 then
    local ok, err = pcall(hide_device, wall)
    if not ok then warn_once("hide", "the device inside a wall may be visible: " .. tostring(err)) end
  end
end

-- Repeaters of the game snap onto each other to stack. Walls stand side by side, so theirs must not: otherwise the next
-- wall would jump on top of its neighbour. Only the copies of this mod are changed. Returns true when all are done.
local no_stack = {}
local function stop_stacking()
  local all = true
  for id in pairs(LINES) do
    if not no_stack[id] then
      local def = DCT.buildable(id)
      if valid(def) then
        no_stack[id] = true
        local ok, err = pcall(DCT.set, def, "Placement.SnapSearchRadius", 1)
        if not ok then warn_once("snap", "walls with a line may stack: " .. tostring(err)) end
      else
        all = false
      end
    end
  end
  return all
end

-- Same size while building and when built -----------------------------------------------------------

-- The model hangs on the root of the object, or of the build preview, and takes over its scale. The files are in real
-- size, so it always has to be 1.
local function real_size(component)
  local s = component:K2_GetComponentScale()
  if math.abs(s.X - 1) < 0.001 and math.abs(s.Y - 1) < 0.001 and math.abs(s.Z - 1) < 0.001 then return false end
  component:SetWorldScale3D({ X = 1, Y = 1, Z = 1 })
  return true
end

local function scale_text(s) return string.format("%.3f/%.3f/%.3f", s.X, s.Y, s.Z) end

-- One line per kind of wall in UE4SS.log: what the preview looks like, to compare it with the built wall.
local measured = {}
local function measure(what, actor, look)
  local key = what .. tostring(look.model.file)
  if measured[key] then return end
  measured[key] = true
  local seen = {}
  local list = actor:K2_GetComponentsByClass(DCT.object(MESH_COMPONENT))
  for i = 1, #list do
    local c = list[i]
    if type(c) == "userdata" and c.get then c = c:get() end
    if valid(c) and c:IsVisible() then seen[#seen + 1] = c:GetFName():ToString() .. " " .. scale_text(c:K2_GetComponentScale()) end
  end
  local b = look.model.bounds
  DCT.log("%s %s: model %.0f x %.0f x %.0f cm, scale %s, also visible: %s", what, tostring(look.model.file):match("[^/\\]+$") or "?",
    b.max.X - b.min.X, b.max.Y - b.min.Y, b.max.Z - b.min.Z, scale_text(look.component:K2_GetComponentScale()),
    #seen > 0 and table.concat(seen, ", ") or "nothing")
end

local builders, builders_at = {}, -10
local ours = {}   -- model file -> true, for the models of this mod
local function fix_preview()
  local alive = false
  for _, b in ipairs(builders) do if valid(b) then alive = true end end
  if not alive then
    if os.clock() - builders_at < 3 then return end
    builders_at = os.clock()
    builders = DCT.find_all("BaquBuilderComponent")
  end
  for _, b in ipairs(builders) do
    local preview = valid(b) and b.Preview or nil
    if preview and valid(preview) then
      local look = DCT.mesh.look_of(preview)
      if look and valid(look.component) then
        local file = tostring(look.model.file)
        if ours[file] == nil then ours[file] = file:find("MoreWalls", 1, true) ~= nil end
        if ours[file] then
          measure("preview", preview, look)
          -- The preview makes new meshes of the game's own object when it snaps. The ModKit hides them four times a
          -- second; until then the object would stick out of the wall.
          if look.hide_originals then look:hide_originals() end
          real_size(look.component)
        end
      end
    end
  end
end

DCT.every(100, function()
  local ok, err = pcall(fix_preview)
  if not ok then warn_once("preview", "the build preview was not checked: " .. tostring(err)) end
end)

-- Doors, switches ----------------------------------------------------------------------------

local leaf_model
local groups = 0

local function sliding_door(wall, round)
  leaf_model = leaf_model or DCT.mesh.load("models/sliding_leaf.obj", { up = "z" })
  local p, parts, handles = wall.place, {}, {}
  for _, side in ipairs({ -1, 1 }) do
    local dx, dy = turned(p, 0, side * 23.625)
    -- A 1 m cube only gives the leaf an actor of normal size; the ModKit hides it behind the model.
    local a = DCT.shape("Cube", { p.x + dx, p.y + dy, p.z }, { 100, 100, 100 },
      { solid = false, shadow = false, group = wall.group, rot = { yaw = p.yaw } })
    paint(DCT.mesh.apply(a, leaf_model), {}, round)
    parts[side] = a
  end
  local ax, ay = turned(p, 170, 0)
  local bx, by = turned(p, 0, 75)
  local w, h = math.abs(ax) + math.abs(bx), math.abs(ay) + math.abs(by)
  for _, side in ipairs({ -1, 1 }) do
    local sx, sy = turned(p, 0, side * 45)
    handles[#handles + 1] = DCT.door({ parts[side] }, { near = { p.x - w, p.y - h, p.x + w, p.y + h },
      slide = { sx, sy, 0 }, seconds = 0.6 })
  end
  wall.doors = handles
end

-- A small button through the wall's frame, so it can be pressed from both sides. y: cm beside the middle of the wall.
local function button(wall, y, z, name, action, fn)
  if type(DCT.prompt) ~= "function" then
    warn_once("prompt", "the switches of the smart glass and the sign wall need DCT ModKit 0.8.7 or newer")
    return
  end
  local p = wall.place
  local dx, dy = turned(p, 0, y)
  local a = DCT.shape("Cube", { p.x + dx, p.y + dy, p.z + z }, { 14, 7, 11 },
    { color = { 0.75, 0.78, 0.8 }, solid = false, shadow = false, group = wall.group, rot = { yaw = p.yaw } })
  wall.prompt = DCT.prompt(a, { action = action, name = name, fn = fn })
end

local function smart_glass(wall)
  button(wall, wall.id == "MoreWallSmart1m" and -42.5 or -92.5, 115, word("smart"), word("switch"), function()
    wall.state = wall.state == 1 and 0 or 1
    store(wall.place, wall.state)
    if valid(wall.pane) then
      wall.pane:SetTextureParameterValue(FName("SlateUI"), picture({}, texture_file(wall.state == 1 and "milk" or TINT)))
    end
  end)
end

local function sign_wall(wall)
  button(wall, -75, 115, word("sign"), word("next"), function()
    wall.state = (wall.state or 1) % SIGNS + 1
    store(wall.place, wall.state)
    if valid(wall.sign) then
      wall.sign:SetTextureParameterValue(FName("SlateUI"), picture({}, printed("sign" .. wall.state)))
    end
  end)
end

-- Walls --------------------------------------------------------------------------------------

local walls = {}                                  -- walls with something to look after
local done = setmetatable({}, { __mode = "k" })   -- looks that are finished

local function clear(wall)
  for _, h in ipairs(wall.doors or {}) do pcall(h.remove) end
  if wall.prompt then pcall(wall.prompt.remove) end
  wall.doors, wall.prompt = nil, nil
  pcall(DCT.blocks_clear, wall.group)
end

-- The parts that stand next to the wall as actors of their own.
local EXTRAS = { MoreWallSlide2m = sliding_door, MoreWallSlideDark2m = sliding_door, MoreWallSmart2m = smart_glass,
  MoreWallSmart1m = smart_glass, MoreWallSign2m = sign_wall }
local function extras(wall, round)
  local fn = EXTRAS[wall.id]
  if not fn then return end
  local ok, err = pcall(fn, wall, round)
  if not ok then
    clear(wall)
    warn_once("extra " .. wall.id, wall.id .. ": " .. tostring(err))
  end
end

local function finish(id, actor, look, round)
  groups = groups + 1
  local place = place_of(actor)
  local wall = { id = id, actor = actor, place = place, group = "wall" .. groups, state = stored(place), look = look,
    number = groups, line = LINES[id] ~= nil }
  if id == "MoreWallSign2m" and (type(wall.state) ~= "number" or wall.state < 1 or wall.state > SIGNS) then wall.state = 1 end
  pcall(measure, "built", actor, look)
  pcall(real_size, look.component)
  paint(look, wall, round)
  local width = LINES[id]
  if width then
    local ok, err = pcall(function()
      no_tripping(actor)
      -- Thinner than the wall, so the sockets on its faces are in front of it.
      solid(actor, 0, 0, 125, 9, width, 250, true)
    end)
    if not ok then warn_once("solid", "walls with a line can be walked through: " .. tostring(err)) end
  elseif id == "MoreWallDoor2m" or id == "MoreWallSlide2m" or id == "MoreWallSlideDark2m" then
    -- The base is a doorway of 1 m: the wall left and right of it.
    local ok, err = pcall(function()
      for _, side in ipairs({ -1, 1 }) do solid(actor, 0, side * 73.5, 125, 12, 52, 250, true) end
    end)
    if not ok then warn_once("solid door", "the sides of the 2 m door can be walked through: " .. tostring(err)) end
  end
  extras(wall, round)
  hide_again(wall, 0)
  walls[#walls + 1] = wall
end

-- DCT.placed(id) looks through everything the player built, once per id. With this many walls that would cost frames
-- in a big hall, so all walls are found in one look through the game's list.
local manager, manager_world
local function each_wall(fn)
  local world = DCT.world()
  if not valid(world) then manager = nil; return 0 end
  local at = world:GetAddress()
  if manager_world ~= at or not valid(manager) then manager, manager_world = DCT.find("BaquBuildManager"), at end
  if not valid(manager) then return 0 end
  local ids = {}
  for _, id in ipairs(IDS) do
    local def = DCT.buildable(id)
    if valid(def) then ids[def:GetAddress()] = id end
  end
  local list = manager.Placed
  local n = #list
  for i = 1, n do
    local r = list[i]
    local def = r.Definition
    local id = def and ids[def:GetAddress()]
    if id then
      local actor = r.Actor
      if valid(actor) then fn(id, actor) end
    end
  end
  return n
end

local tick, last_count, busy = 0, -1, 0
local function count_built()
  local ok, n = pcall(function() return valid(manager) and #manager.Placed or -1 end)
  return ok and n or -1
end

local stacking_done = false
DCT.every(500, function()
  local round = {}
  stacking_done = stacking_done or stop_stacking()
  tick = tick + 1
  local count = count_built()
  if count ~= last_count then last_count, busy = count, 8 end   -- something was built: look more often for 4 s
  busy = math.max(0, busy - 1)
  for i = #walls, 1, -1 do
    local wall = walls[i]
    if not valid(wall.actor) then
      clear(wall)
      table.remove(walls, i)
    elseif not wall.line and not wall.strips and not wall.board and not EXTRAS[wall.id] and (wall.age or 0) >= 20 then
      table.remove(walls, i)   -- a plain wall that is settled needs no more looking after
    else
      hide_again(wall, tick)
      if EXTRAS[wall.id] then
        local now = place_of(wall.actor)
        if not same_place(now, wall.place) then
          clear(wall)
          wall.place = now
          store(now, wall.state)
          extras(wall, round)
        end
      end
    end
  end
  if busy == 0 and tick % 4 ~= 0 then return end
  local ok, err = pcall(each_wall, function(id, actor)
    local look = DCT.mesh.look_of(actor)
    if look and not done[look] and valid(look.component) then
      done[look] = true   -- first, so a wall that fails is not tried again and again
      local fine, why = pcall(finish, id, actor, look, round)
      if not fine then warn_once("wall", "a wall could not be finished: " .. tostring(why)) end
    end
  end)
  if not ok then warn_once("list", "the list of walls could not be read: " .. tostring(err)) end
end)

-- Light strips and the status wall show how the racks are ---------------------------------------------

local NEAR = 800   -- cm
local BAD = { no_power = true, psu_overloaded = true, no_network = true, network_outage = true }

if type(DCT.rack) == "function" then
  DCT.every(3000, function()
    local lit, boards = {}, {}
    for _, wall in ipairs(walls) do
      if valid(wall.actor) then
        if wall.strips and cfg.led_status ~= false then lit[#lit + 1] = wall end
        if wall.board then boards[#boards + 1] = wall end
      end
    end
    if #lit == 0 and #boards == 0 then return end
    -- Racks that are switched off or still being filled are not a problem, so they do not count.
    local racks, working, worst = {}, 0, 0
    for _, rack in ipairs(DCT.find_all("DCTServerRack")) do
      if valid(rack) then
        local r = DCT.rack(rack)
        local status = r and r.status
        local level = BAD[status] and 2 or status == "throttled" and 1 or 0
        if level > 0 or status == "running" then working = working + 1 end
        if level > worst then worst = level end
        if level > 0 then
          local l = rack:K2_GetActorLocation()
          racks[#racks + 1] = { l.X, l.Y, l.Z, level }
        end
      end
    end
    for _, wall in ipairs(lit) do
      local p, level = place_of(wall.actor), 0
      for _, r in ipairs(racks) do
        if r[4] > level and math.abs(r[3] - p.z) < 300 and (r[1] - p.x) ^ 2 + (r[2] - p.y) ^ 2 <= NEAR * NEAR then level = r[4] end
      end
      if wall.level ~= level then
        wall.level = level
        local c = level == 2 and RED or level == 1 and YELLOW or LED
        for _, m in ipairs(wall.strips) do if valid(m) then pcall(colour, m, c) end end
      end
    end
    local state, round = working == 0 and 3 or worst, {}
    for _, wall in ipairs(boards) do
      if wall.shown ~= state and valid(wall.board) then
        local ok, err = pcall(function()
          wall.board:SetTextureParameterValue(FName("SlateUI"), picture(round, printed("status" .. state)))
        end)
        if ok then wall.shown = state else warn_once("board", "the status wall can't change its picture: " .. tostring(err)) end
      end
    end
  end)
end

-- Which version runs, and which tabs the build menu has ------------------------------------------------

local VERSION = tostring(DCT.mod.version or "?")
local TAB = "More Walls"

local function ready_walls()
  local n, tab = 0, nil
  for _, id in ipairs(IDS) do
    local def = DCT.buildable(id)
    if valid(def) then
      n = n + 1
      tab = tab or DCT.value(def.MenuCategory)
    end
  end
  return n, tab
end

-- After an update a message in the game says so once: then it is clear that the new version is the one that runs.
local told = false
local function say_version()
  if told or not valid(DCT.world()) or not DCT.level or not DCT.level() then return end
  told = true
  local n, tab = ready_walls()
  DCT.log("version %s: %d of %d walls ready, tab '%s'", VERSION, n, #IDS, tostring(tab))
  if cfg.last_version ~= VERSION then
    cfg.last_version = VERSION
    pcall(DCT.toast, string.format(word("hello"), VERSION, n, tostring(tab)), "success")
    pcall(DCT.save_config, cfg)
  end
end

-- One time per game, while the build page is open: the cards of this mod on it and the short texts beside the cards.
-- The tabs are among them. Only written to UE4SS.log, for the case that the tab is missing.
local listed, open_for = false, 0
local function list_tabs()
  if listed then return end
  local page
  for _, p in ipairs(FindAllOf("DCTBuildPageWidget") or {}) do
    if valid(p) and p:IsVisible() then page = p end
  end
  open_for = page and open_for + 1 or 0
  if open_for < 3 then return end   -- the page is still being filled
  listed = true
  local seen, texts, found = {}, {}, false
  for _, t in ipairs(FindAllOf("TextBlock") or {}) do
    if #texts >= 60 then break end
    if valid(t) and t:IsVisible() then
      local s = t:GetText():ToString()
      if s == TAB then found = true end
      if #s > 1 and #s < 24 and not seen[s] and not s:find("%d") then
        seen[s] = true
        texts[#texts + 1] = s
      end
    end
  end
  DCT.log("build page open, tab '%s' %s. Texts on screen: %s", TAB, found and "found" or "NOT found", table.concat(texts, " | "))
end

DCT.every(1000, function()
  if not told then
    local ok, err = pcall(say_version)
    if not ok then told = true; warn_once("version", "version message: " .. tostring(err)) end
  end
  if not listed then
    local ok, err = pcall(list_tabs)
    if not ok then listed = true; warn_once("tabs", "the tabs were not listed: " .. tostring(err)) end
  end
end)
