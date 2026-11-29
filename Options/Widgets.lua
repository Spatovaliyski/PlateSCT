local ADDON_NAME, BD = ...
local W = {}
BD.OptionsWidgets = W

local MEDIA = "Interface\\AddOns\\" .. (ADDON_NAME or "PlateSCT") .. "\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ROUND = MEDIA .. "UI\\Round.png"
local CONTROL_WIDTH = 220
local CONTROL_HEIGHT = 32
local ROW_PAD = 12

-- Version A ("Ember") palette: warm near-black surfaces, one gold accent.
local C = {
    window = { 0.071, 0.063, 0.051, 1 },
    sidebar = { 0.055, 0.047, 0.039, 1 },
    drawer = { 0.043, 0.039, 0.031, 1 },
    edge = { 0.180, 0.157, 0.122, 1 },
    line = { 0.141, 0.122, 0.094, 1 },
    rule = { 0.125, 0.110, 0.086, 1 },
    field = { 0.106, 0.094, 0.075, 1 },
    fieldHover = { 0.133, 0.118, 0.094, 1 },
    fieldOpen = { 0.141, 0.122, 0.090, 1 },
    selected = { 0.169, 0.145, 0.106, 1 },
    navActive = { 0.133, 0.114, 0.086, 1 },
    hover = { 0.098, 0.086, 0.067, 1 },
    menu = { 0.118, 0.102, 0.078, 1 },
    menuHover = { 0.165, 0.141, 0.106, 1 },
    card = { 0.090, 0.078, 0.059, 1 },
    cardHover = { 0.106, 0.094, 0.071, 1 },
    cardSelected = { 0.137, 0.114, 0.071, 1 },
    warning = { 0.176, 0.063, 0.055, 1 }, -- red, so warnings stand out from the gold accent
    accent = { 0.851, 0.682, 0.373, 1 },
    accentHover = { 0.902, 0.741, 0.439, 1 },
    accentDown = { 0.722, 0.573, 0.306, 1 },
    accentSoft = { 0.851, 0.682, 0.373, 0.55 },
    -- Gold fading out: the selected sidebar row, the header's glow and the rim along the top.
    wash = { 0.851, 0.682, 0.373, 0.17 },
    glow = { 0.851, 0.682, 0.373, 0.07 },
    rim = { 0.851, 0.682, 0.373, 0.75 },
    clear = { 0.851, 0.682, 0.373, 0 },
    onAccent = { 0, 0, 0 },
    text = { 0.929, 0.902, 0.847 },
    bright = { 0.945, 0.918, 0.863 },
    navText = { 0.788, 0.753, 0.690 },
    muted = { 0.639, 0.604, 0.541 },
    dim = { 0.549, 0.518, 0.459 },
    disabledText = { 0.45, 0.42, 0.37 },
    warningText = { 1, 0.475, 0.431 },
    warningIcon = { 1, 0.333, 0.290 },
    warningRing = { 1, 0.333, 0.290, 0.75 },
    reasonText = { 0.835, 0.706, 0.506 },
    switchOff = { 0.180, 0.157, 0.125, 1 },
    switchOffHover = { 0.216, 0.192, 0.153, 1 },
    switchDisabled = { 0.122, 0.106, 0.082, 1 },
    switchOnDisabled = { 0.400, 0.325, 0.192, 1 },
    knobOn = { 0.078, 0.067, 0.047, 1 },
    knobOff = { 0.549, 0.518, 0.459, 1 },
    knobDisabled = { 0.227, 0.200, 0.165, 1 },
    black = { 0, 0, 0, 1 },
    blackHover = { 0.075, 0.067, 0.055, 1 },
    radio = { 0.353, 0.318, 0.267, 1 },
    health = { 0.722, 0.196, 0.165, 1 },
    number = { 1, 0.827, 0.302 },
    incoming = { 1, 0.420, 0.369 },
}
W.COLORS = C
local GOLD, TEXT, MUTED = C.accent, C.text, C.muted

local function Localize(text)
    return BD.L and BD.L[text] or text
end

local function Hook(frame, event, handler)
    if frame.HookScript then
        frame:HookScript(event, handler)
    else
        local previous = frame:GetScript(event)
        frame:SetScript(event, function(self, ...)
            if previous then previous(self, ...) end
            handler(self, ...)
        end)
    end
end

local function RGB(color) return color[1], color[2], color[3] end

-- Fonts -------------------------------------------------------------------------------------

-- Source Sans 3 covers Latin and Cyrillic; page titles use its SemiBold. Korean and Chinese
-- use the client font, which also keeps user-entered names in those scripts readable.
local FONT_FILES = {
    regular = "SourceSans3-Regular.ttf", medium = "SourceSans3-Medium.ttf",
    semibold = "SourceSans3-Semibold.ttf", display = "SourceSans3-Semibold.ttf",
}
local CJK = { koKR = true, zhCN = true, zhTW = true }

function W.FontPath(role)
    local code = BD.ResolveLocaleCode and BD:ResolveLocaleCode()
    local client = GetLocale and GetLocale()
    if CJK[code] or CJK[client] then
        return BD.GetDefaultFontPath and BD.GetDefaultFontPath() or STANDARD_TEXT_FONT
    end
    return MEDIA .. "Fonts\\" .. (FONT_FILES[role] or FONT_FILES.regular)
end

-- The client loads a font file on first use. Text laid out before that can stay blank, so
-- touch every bundled font while the addon loads, well before the settings window is built.
if CreateFrame then
    local loader = CreateFrame("Frame")
    loader:Hide()
    for _, file in pairs(FONT_FILES) do
        local probe = loader:CreateFontString(nil, "ARTWORK")
        if probe.SetFont then pcall(probe.SetFont, probe, MEDIA .. "Fonts\\" .. file, 13, "") end
        probe:SetText("Aa")
    end
end

-- Re-lay text whose font may have loaded after it was set.
function W.RefreshText(region)
    local text = region:GetText()
    if not text then return end
    region:SetText("")
    region:SetText(text)
end

-- Supporting text under a label (descriptions, notes, disabled reasons) sits one step below
-- the 14pt label size. Lower this to let it go under BD.MIN_FONT_SIZE in the settings
-- window only. Combat numbers use their own floor, BD.MIN_NUMBER_FONT_SIZE.
W.SMALL_SIZE = 13

local function FontFloor(region)
    return region.optionsSmall and W.SMALL_SIZE or BD.MIN_FONT_SIZE
end

-- Blizzard's font templates add a 1px drop shadow. Set to true to bring it back.
W.TEXT_SHADOW = false

local function ApplyShadow(region)
    if W.TEXT_SHADOW or not region.SetShadowOffset then return end
    region:SetShadowOffset(0, 0)
end

local function ApplyFont(region, path, size, flags)
    ApplyShadow(region)
    if size >= BD.MIN_FONT_SIZE then
        BD.SafeSetFont(region, path, size, flags)
        -- A font file the client rejects can leave the old font in place without an error.
        -- Keep the intended size by falling back to the client font.
        local _, current = region:GetFont()
        if current and math.abs(current - size) > 0.5 then
            BD.SafeSetFont(region, BD.GetDefaultFontPath and BD.GetDefaultFontPath() or STANDARD_TEXT_FONT, size, flags)
        end
        return
    end
    -- SafeSetFont clamps to the combat-text minimum, so set the small size directly.
    local ok, loaded = pcall(region.SetFont, region, path, size, flags or "")
    if not ok or loaded == false then
        pcall(region.SetFont, region, BD.GetDefaultFontPath and BD.GetDefaultFontPath() or STANDARD_TEXT_FONT, size, flags or "")
    end
end

-- Clamp only addon-owned regions; never change shared Blizzard FontObjects.
function W.SetFont(region, role, size, flags)
    region.optionsRole = role or "regular"
    size = math.max(FontFloor(region), size or BD.MIN_FONT_SIZE)
    region.optionsSize = size
    ApplyFont(region, W.FontPath(region.optionsRole), size, flags)
end

function W.ReadableFont(region, sizeOverride)
    local _, size, flags = region:GetFont()
    size = math.max(FontFloor(region), sizeOverride or region.optionsSize or size or BD.MIN_FONT_SIZE)
    region.optionsSize = size
    ApplyFont(region, W.FontPath(region.optionsRole or "regular"), size, flags)
end

-- Make a text region supporting text: smaller than the label it explains.
function W.SetSmall(region)
    region.optionsSmall = true
    W.SetFont(region, region.optionsRole or "regular", W.SMALL_SIZE)
    region:SetSpacing(3)
    return region
end

local TEMPLATE_ROLES = {
    GameFontNormalLarge = "semibold", GameFontNormalHuge = "semibold",
    GameFontNormal = "medium", GameFontNormalSmall = "medium",
}

-- Uppercase for section labels. Lua's upper() only folds ASCII, so map Latin-1 and Cyrillic too.
local upperCase = {}
do
    local lower = "àáâãäåæçèéêëìíîïðñòóôõöøùúûüýœабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
    local upper = "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝŒАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
    local from, to = {}, {}
    for char in lower:gmatch("[%z\1-\127\194-\244][\128-\191]*") do from[#from + 1] = char end
    for char in upper:gmatch("[%z\1-\127\194-\244][\128-\191]*") do to[#to + 1] = char end
    for index, char in ipairs(from) do upperCase[char] = to[index] end
end
-- Section headings use title case in English ("Display Mode"). Other languages keep their
-- own capitalization, which title case would make wrong.
local MINOR_WORDS = {
    a = true, an = true, ["and"] = true, as = true, at = true, but = true, by = true, ["for"] = true,
    from = true, ["in"] = true, into = true, of = true, on = true, ["or"] = true, per = true,
    the = true, to = true, via = true, vs = true, with = true,
}
function W.Title(text)
    text = text or ""
    local code = BD.ResolveLocaleCode and BD:ResolveLocaleCode() or "enUS"
    if code ~= "enUS" then return text end
    local index = 0
    return (text:gsub("[%w'%-]+", function(word)
        index = index + 1
        if index > 1 and MINOR_WORDS[word:lower()] then return word:lower() end
        return word:sub(1, 1):upper() .. word:sub(2)
    end))
end

function W.Upper(text)
    if CJK[BD.ResolveLocaleCode and BD:ResolveLocaleCode() or ""] then return text or "" end
    return ((text or ""):gsub("[a-z]", string.upper):gsub("[\194-\244][\128-\191]*", upperCase))
end

-- Rounded shapes ----------------------------------------------------------------------------

-- A shape is four quarter-circle corners and three strips, tinted with vertex colors.
-- Every fill is opaque, so the strips may abut without visible seams.
local CORNERS = {
    { "TOPLEFT", 1, -1, 0, 0.5, 0, 0.5 },
    { "TOPRIGHT", -1, -1, 0.5, 1, 0, 0.5 },
    { "BOTTOMRIGHT", -1, 1, 0.5, 1, 0.5, 1 },
    { "BOTTOMLEFT", 1, 1, 0, 0.5, 0.5, 1 },
}

local function NoSnap(texture)
    if texture.SetSnapToPixelGrid then texture:SetSnapToPixelGrid(false) end
    if texture.SetTexelSnappingBias then texture:SetTexelSnappingBias(0) end
end

local function NewShape(frame, sublevel)
    local shape = { frame = frame, parts = {} }
    for index = 1, 7 do
        local texture = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel)
        NoSnap(texture)
        shape.parts[index] = texture
    end
    return shape
end

local function LayoutShape(shape, radius, inset, square)
    shape.radius, shape.inset = radius, inset
    local key = radius .. ":" .. inset .. ":" .. (square or "")
    if shape.key == key then return end
    shape.key = key
    local frame, parts = shape.frame, shape.parts
    for index, spec in ipairs(CORNERS) do
        local corner = parts[index]
        corner:ClearAllPoints()
        corner:SetPoint(spec[1], frame, spec[1], spec[2] * inset, spec[3] * inset)
        corner:SetSize(radius, radius)
        if square and square:find(tostring(index), 1, true) then
            corner:SetTexture(WHITE); corner:SetTexCoord(0, 1, 0, 1)
        else
            corner:SetTexture(ROUND); corner:SetTexCoord(spec[4], spec[5], spec[6], spec[7])
        end
    end
    local top, middle, bottom = parts[5], parts[6], parts[7]
    for _, strip in ipairs({ top, middle, bottom }) do strip:SetTexture(WHITE); strip:ClearAllPoints() end
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", inset + radius, -inset)
    top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset - radius, -inset)
    top:SetHeight(math.max(radius, 0.01))
    bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", inset + radius, inset)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset - radius, inset)
    bottom:SetHeight(math.max(radius, 0.01))
    middle:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset - radius)
    middle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset + radius)
    shape.rounded = radius > 0
end

local function ColorShape(shape, color)
    for index, part in ipairs(shape.parts) do
        part:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
        part:SetShown(shape.rounded or index == 6)
    end
end

local function HideShape(shape)
    if not shape then return end
    for _, part in ipairs(shape.parts) do part:Hide() end
end

-- Paint a rounded fill, with an optional 1px ring. `square` lists corners (1 TL, 2 TR,
-- 3 BR, 4 BL) that stay square where a panel meets the window edge.
function W.Paint(frame, fill, radius, ring, square)
    radius = radius or 8
    frame.optionsFillShape = frame.optionsFillShape or NewShape(frame, -6)
    if ring then
        frame.optionsRingShape = frame.optionsRingShape or NewShape(frame, -7)
        LayoutShape(frame.optionsRingShape, radius, 0, square)
        ColorShape(frame.optionsRingShape, ring)
        LayoutShape(frame.optionsFillShape, math.max(0, radius - 1), 1, square)
    else
        HideShape(frame.optionsRingShape)
        LayoutShape(frame.optionsFillShape, radius, 0, square)
    end
    ColorShape(frame.optionsFillShape, fill)
    frame.optionsFill = fill
end

function W.Unpaint(frame)
    HideShape(frame.optionsFillShape)
    HideShape(frame.optionsRingShape)
    frame.optionsFill = nil
end

local function GradientMix(a, b, t)
    return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t,
        (a[4] or 1) + ((b[4] or 1) - (a[4] or 1)) * t }
end

-- A left-to-right gradient on one texture: SetGradient with colors on current clients, the older
-- SetGradientAlpha elsewhere, a flat middle color when neither exists.
local function Gradient(texture, left, right)
    if texture.SetGradient and CreateColor then
        local ok = pcall(texture.SetGradient, texture, "HORIZONTAL",
            CreateColor(left[1], left[2], left[3], left[4]), CreateColor(right[1], right[2], right[3], right[4]))
        if ok then return end
    end
    if texture.SetGradientAlpha then
        texture:SetGradientAlpha("HORIZONTAL", left[1], left[2], left[3], left[4], right[1], right[2], right[3], right[4])
        return
    end
    local middle = GradientMix(left, right, 0.5)
    texture:SetVertexColor(middle[1], middle[2], middle[3], middle[4])
end

-- A texture of its own filled with that gradient.
function W.Fade(parent, left, right, layer)
    local texture = parent:CreateTexture(nil, layer or "BORDER")
    texture:SetTexture(WHITE)
    Gradient(texture, left, right)
    return texture
end

-- Paint a rounded fill running from `from` (left edge) to `to` (right edge) across `width`, with
-- an optional ring. The corners take the color at their position; the strips carry the gradient.
function W.PaintGradient(frame, from, to, width, radius, ring)
    W.Paint(frame, from, radius, ring)
    local shape = frame.optionsFillShape
    local r, inset = shape.radius or 0, shape.inset or 0
    width = math.max(1, width or frame:GetWidth() or 1)
    local function At(x) return GradientMix(from, to, math.min(1, math.max(0, x / width))) end
    local parts = shape.parts
    local left, right = At(inset + r / 2), At(width - inset - r / 2)
    parts[1]:SetVertexColor(left[1], left[2], left[3], left[4])
    parts[4]:SetVertexColor(left[1], left[2], left[3], left[4])
    parts[2]:SetVertexColor(right[1], right[2], right[3], right[4])
    parts[3]:SetVertexColor(right[1], right[2], right[3], right[4])
    Gradient(parts[5], At(inset + r), At(width - inset - r))
    Gradient(parts[7], At(inset + r), At(width - inset - r))
    Gradient(parts[6], At(inset), At(width - inset))
end

function W.Icon(parent, name, size, color, layer)
    local icon = parent:CreateTexture(nil, layer or "ARTWORK")
    icon:SetTexture(MEDIA .. "UI\\Icons\\" .. name .. ".png")
    icon:SetSize(size or 16, size or 16)
    NoSnap(icon)
    if color then icon:SetVertexColor(color[1], color[2], color[3], color[4] or 1) end
    return icon
end

function W.SetIcon(icon, name)
    icon:SetTexture(MEDIA .. "UI\\Icons\\" .. name .. ".png")
end

function W.Line(parent, color, layer)
    local line = parent:CreateTexture(nil, layer or "BORDER")
    line:SetColorTexture(RGB(color or C.line))
    return line
end

local function Circle(parent, size, color, layer, sublevel)
    local circle = parent:CreateTexture(nil, layer or "ARTWORK", nil, sublevel)
    circle:SetTexture(ROUND)
    circle:SetSize(size, size)
    NoSnap(circle)
    if color then circle:SetVertexColor(color[1], color[2], color[3], color[4] or 1) end
    return circle
end

-- Surfaces ----------------------------------------------------------------------------------

local KINDS = {
    window = { fill = C.window, radius = 10, ring = C.edge },
    inset = { fill = C.sidebar, radius = 8 },
    control = { fill = C.field, radius = 8 },
    button = { fill = C.field, radius = 8 },
    focus = { fill = C.fieldOpen, radius = 8, ring = C.accentSoft },
    selected = { fill = C.selected, radius = 8, ring = C.accent },
    card = { fill = C.card, radius = 10 },
    cardSelected = { fill = C.cardSelected, radius = 10, ring = C.accent },
    menu = { fill = C.menu, radius = 10, ring = C.edge },
    warning = { fill = C.warning, radius = 8 },
    drawer = { fill = C.drawer, radius = 0 },
}

-- Action buttons are filled gold pills; every state changes only the fill and label color.
local ACTION_FACES = {
    idle = { fill = C.accent, text = C.onAccent },
    hover = { fill = C.accentHover, text = C.onAccent },
    down = { fill = C.accentDown, text = C.onAccent },
    selected = { fill = C.accentHover, text = C.onAccent },
    disabled = { fill = { 0.200, 0.176, 0.141, 1 }, text = C.disabledText },
    disabledHover = { fill = { 0.235, 0.208, 0.165, 1 }, text = C.muted },
}

function W.PaintAction(frame, mode)
    if mode == "idle" and frame.IsMouseOver and frame:IsMouseOver() then mode = "hover" end
    if frame.IsEnabled and not frame:IsEnabled() then
        mode = mode == "hover" and "disabledHover" or "disabled"
    end
    local faces = frame.optionsActionFaces or ACTION_FACES   -- a promo button can bring its own colors
    local face = faces[mode] or ACTION_FACES[mode] or ACTION_FACES.idle
    W.Paint(frame, face.fill, frame.optionsRadius or 8)
    local font = frame.GetFontString and frame:GetFontString()
    if font and face.text then font:SetTextColor(RGB(face.text)) end
end

function W.Backdrop(frame, kind, radius)
    frame.optionsBackdropKind = kind
    if frame.optionsStyle == "action" and (kind == "action" or kind == "selected") then
        W.PaintAction(frame, kind == "selected" and "selected" or "idle")
        return
    end
    local spec = KINDS[kind]
    if not spec then W.Unpaint(frame); return end
    W.Paint(frame, spec.fill, radius or spec.radius, spec.ring)
end

-- Text --------------------------------------------------------------------------------------

function W.Text(parent, text, x, y, width, template, color)
    local label = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    label.optionsRole = TEMPLATE_ROLES[template or ""] or "regular"
    W.ReadableFont(label)
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0)
    if width then label:SetWidth(width) end
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    label:SetSpacing(4)
    label:SetWordWrap(true)
    label:SetText(text or "")
    label:SetTextColor(RGB(color or TEXT))
    return label
end

-- The width of a label's whole text, even while its region is too narrow to show all of it
-- (a button about to be fitted to its label).
function W.TextWidth(region)
    if region.GetUnboundedStringWidth then return region:GetUnboundedStringWidth() or 0 end
    return region:GetStringWidth() or 0
end

-- `text` is a string, or a function of the owner that returns one (nil or "" for no tooltip).
function W.Tooltip(owner, text)
    if not text then return end
    Hook(owner, "OnEnter", function(self)
        local message = text
        if type(text) == "function" then message = text(self) end
        if type(message) ~= "string" or message == "" or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(message, nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    Hook(owner, "OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    Hook(owner, "OnHide", function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end)
end

-- Buttons -----------------------------------------------------------------------------------

-- Non-action styles: "flat" (filled field), "nav" (sidebar page), "utility" (quieter sidebar
-- page), "tab" (section tab, underlined when selected), "ghost" (no fill until hovered),
-- "segment" (one of a segmented control) and "menu" (dropdown entry).
local function PaintButton(button)
    local style = button.optionsStyle
    if style == "action" then
        W.PaintAction(button, button.optionsSelected and "selected" or "idle")
        return
    end
    local enabled = not button.IsEnabled or button:IsEnabled()
    local over = enabled and button.IsMouseOver and button:IsMouseOver()
    local selected, open = button.optionsSelected, button.optionsOpen
    local fill, text, icon
    if style == "flat" then
        fill = open and C.fieldOpen or selected and C.selected or over and C.fieldHover or C.field
        text = not enabled and C.disabledText or selected and C.accent or C.bright
        icon = not enabled and C.disabledText or C.muted
    elseif style == "menu" then
        fill = over and C.menuHover or nil
        text = selected and C.accent or over and C.bright or C.text
    elseif style == "result" then
        fill = (selected or over) and C.menuHover or nil
        text = C.bright
    elseif style == "text" then
        text = not enabled and C.disabledText or over and C.bright or C.accent
    elseif style == "black" then
        fill = over and C.blackHover or C.black
        text = enabled and C.bright or C.disabledText
    elseif style == "segment" then
        fill = selected and C.selected or over and C.navActive or nil
        text = selected and C.accent or over and C.bright or C.muted
    elseif style == "nav" or style == "utility" then
        -- The selected page shows by its gold bar and wash (optionsSelection), not a fill.
        fill = not selected and over and C.hover or nil
        text = (selected or over) and C.bright or (style == "nav" and C.navText or C.muted)
        icon = selected and C.accent or over and C.navText or C.dim
    elseif style == "tab" then
        text = (selected or over) and C.bright or C.muted
    else -- ghost
        fill = selected and C.navActive or over and C.fieldHover or nil
        text = not enabled and C.disabledText or selected and C.accent or over and C.bright or C.muted
        icon = text
    end
    if fill then W.Paint(button, fill, button.optionsRadius or 8, style == "black" and C.edge or nil) else W.Unpaint(button) end
    local font = button:GetFontString()
    if font then font:SetTextColor(RGB(text)) end
    if button.optionsIcon then button.optionsIcon:SetVertexColor(RGB(icon or text)) end
    if button.optionsTrailing then button.optionsTrailing:SetVertexColor(RGB(icon or text)) end
    for _, region in ipairs(button.optionsSelection or {}) do region:SetShown(selected and true or false) end
end
W.PaintButton = PaintButton

function W.SetSelected(button, selected)
    button.optionsSelected = selected and true or false
    PaintButton(button)
end

function W.Button(parent, label, width, height, onClick, style)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width or 160, height or 32)
    style = style or "action"
    button.optionsStyle = style
    -- No Blizzard font template or state font objects: the client can reapply those (and
    -- their yellow GameFontNormal color) after PaintButton runs, e.g. when the welcome
    -- opens during login. Every label color comes from PaintButton/PaintAction instead.
    local font = button:CreateFontString(nil, "OVERLAY")
    local role = (style == "action" or style == "black") and "semibold" or "medium"
    if style == "utility" or style == "menu" or style == "result" then role = "regular" end
    local size = (style == "ghost") and 13 or 14
    W.SetFont(font, role, size)
    button:SetFontString(font)
    button:SetText(label or "")
    font:ClearAllPoints()
    local centered = style == "action" or style == "segment" or style == "black" or style == "tab" or style == "ghost"
    local inset = style == "text" and 0 or style == "segment" and 4 or (style == "tab" or style == "ghost") and 10
        or centered and 14 or 12
    font:SetPoint("LEFT", inset, 0)
    font:SetPoint("RIGHT", -inset, 0)
    font:SetJustifyH(centered and "CENTER" or "LEFT")
    font:SetWordWrap(false)
    if button.SetMotionScriptsWhileDisabled then button:SetMotionScriptsWhileDisabled(true) end
    Hook(button, "OnEnter", function(self)
        if self.optionsStyle == "action" then W.PaintAction(self, "hover") else PaintButton(self) end
    end)
    Hook(button, "OnLeave", PaintButton)
    Hook(button, "OnEnable", PaintButton)
    Hook(button, "OnDisable", PaintButton)
    Hook(button, "OnShow", PaintButton)
    if style == "action" then
        Hook(button, "OnMouseDown", function(self)
            if self:IsEnabled() then W.PaintAction(self, "down") end
        end)
        Hook(button, "OnMouseUp", PaintButton)
    end
    button:SetScript("OnClick", function(self, ...)
        if self:IsEnabled() and onClick then onClick(self, ...) end
    end)
    -- Keep the addon font and readable size through state changes.
    for _, event in ipairs({ "OnEnter", "OnLeave", "OnEnable", "OnDisable", "OnShow", "OnMouseUp" }) do
        Hook(button, event, function() W.ReadableFont(font) end)
    end
    PaintButton(button)
    return button
end

-- The width a button needs for its label, with `extra` around it.
function W.FitButton(button, extra, minimum)
    local width = math.max(minimum or 0, math.ceil(W.TextWidth(button:GetFontString()) + extra))
    button:SetWidth(width)
    return width
end

-- Sidebar page: a full-width row with a leading icon and, at the right, a small count (`count`).
-- The selected row has a gold bar at the window's edge and a gold wash fading out to the right.
-- "utility" rows are the quieter pages pinned to the bottom of the sidebar.
function W.NavButton(parent, label, icon, width, height, onClick, style)
    local button = W.Button(parent, label, width, height, onClick, style or "nav")
    button.optionsRadius = 0
    local wash = W.Fade(button, C.wash, C.clear)
    wash:SetPoint("TOPLEFT"); wash:SetPoint("BOTTOMLEFT")
    wash:SetWidth(math.floor(width * 0.9))
    local bar = button:CreateTexture(nil, "ARTWORK")
    bar:SetColorTexture(RGB(GOLD))
    bar:SetWidth(2)
    bar:SetPoint("TOPLEFT"); bar:SetPoint("BOTTOMLEFT")
    button.optionsSelection = { wash, bar }
    button.optionsIcon = W.Icon(button, icon, button.optionsStyle == "nav" and 16 or 15)
    button.optionsIcon:SetPoint("LEFT", 22, 0)
    button.count = W.Text(button, "", 0, 0, 28, nil, C.muted)
    W.SetFont(button.count, "medium", 13)
    button.count:ClearAllPoints()
    button.count:SetPoint("RIGHT", button, "RIGHT", -18, 0)
    button.count:SetJustifyH("RIGHT")
    button.count:SetWordWrap(false)
    local font = button:GetFontString()
    font:ClearAllPoints()
    font:SetPoint("LEFT", 50, 0)
    font:SetPoint("RIGHT", -48, 0)
    PaintButton(button)
    return button
end

-- A section tab: its label, underlined in gold while its section is in view.
function W.TabButton(parent, height, onClick)
    local button = W.Button(parent, "", 60, height, onClick, "tab")
    local line = button:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(RGB(GOLD))
    line:SetHeight(2)
    line:SetPoint("BOTTOMLEFT", 10, 0); line:SetPoint("BOTTOMRIGHT", -10, 0)
    button.optionsSelection = { line }
    PaintButton(button)
    return button
end

-- A field button with a leading icon, as wide as its label needs (`Fit`).
function W.IconButton(parent, label, icon, onClick)
    local button = W.Button(parent, label, 140, 30, onClick, "flat")
    button.optionsIcon = W.Icon(button, icon, 14)
    button.optionsIcon:SetPoint("LEFT", 12, 0)
    local font = button:GetFontString()
    font:ClearAllPoints()
    font:SetPoint("LEFT", 34, 0)
    font:SetPoint("RIGHT", -12, 0)
    font:SetJustifyH("LEFT")
    function button:Fit() return W.FitButton(self, 48) end
    button:Fit()
    PaintButton(button)
    return button
end

function W.TextLink(parent, label, onClick)
    local link = CreateFrame("Button", nil, parent)
    local font = link:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    link:SetFontString(font); link:SetText(label)
    W.SetFont(font, "medium", 14)
    font:SetPoint("CENTER"); font:SetWordWrap(false); font:SetTextColor(RGB(GOLD))
    link:SetSize(font:GetStringWidth() + 8, font:GetStringHeight() + 8)
    local underline = link:CreateTexture(nil, "ARTWORK")
    underline:SetPoint("TOPLEFT", font, "BOTTOMLEFT", 0, -1)
    underline:SetPoint("TOPRIGHT", font, "BOTTOMRIGHT", 0, -1)
    underline:SetHeight(1); underline:SetColorTexture(RGB(GOLD)); underline:Hide()
    link:SetScript("OnEnter", function() font:SetTextColor(RGB(C.accentHover)); underline:Show() end)
    link:SetScript("OnLeave", function() font:SetTextColor(RGB(GOLD)); underline:Hide() end)
    link:SetScript("OnHide", function() font:SetTextColor(RGB(GOLD)); underline:Hide() end)
    link:SetScript("OnClick", function(self) if self:IsEnabled() then onClick() end end)
    return link
end

function W.CloseButton(parent, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(32, 32)
    button.optionsStyle = "ghost"
    local icon = W.Icon(button, "Close", 16, C.muted)
    icon:SetPoint("CENTER")
    button.icon = icon
    button:SetScript("OnEnter", function(self)
        W.Paint(self, C.hover, 8); self.icon:SetVertexColor(RGB(C.bright))
    end)
    button:SetScript("OnLeave", function(self)
        W.Unpaint(self); self.icon:SetVertexColor(RGB(C.muted))
    end)
    button:SetScript("OnClick", function(self, ...)
        if onClick then onClick(self, ...) end
    end)
    return button
end

function W.EditBox(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width or CONTROL_WIDTH, height or CONTROL_HEIGHT)
    box:SetAutoFocus(false)
    W.Backdrop(box, "control")
    box:SetFontObject("GameFontHighlight")
    W.SetFont(box, "medium", 14)
    box:SetTextInsets(12, 12, 0, 0)
    box:SetJustifyH("LEFT")
    box:SetTextColor(RGB(C.bright))
    return box
end

-- Settings rows -----------------------------------------------------------------------------

local function GetBinding(binding)
    if type(binding) == "table" then return binding.get() end
    return BD.db and BD.db[binding]
end

local function SetBinding(binding, value)
    if type(binding) == "table" then
        binding.set(value)
    else
        BD.db[binding] = value
    end
end

local function BindingId(binding)
    return type(binding) == "table" and binding.id or binding
end

local function Evaluate(value, control)
    if type(value) == "function" then return value(control) end
    return value
end

-- `root.holdRefresh` defers the refresh while several settings change together (a section reset).
local function Changed(root, binding, value, onChanged)
    SetBinding(binding, value)
    if onChanged then onChanged(value) end
    if not root.retired and not root.holdRefresh then root:Refresh() end
end

-- The default a setting is reset to: BD.DEFAULTS for a saved key, `binding.default` (a value or a
-- function) for a computed one. nil when there is none: the control then has no changed mark.
local function BindingDefault(binding)
    if type(binding) == "table" then
        local value = binding.default
        if type(value) == "function" then return value() end
        return value
    end
    return BD.DEFAULTS and BD.DEFAULTS[binding]
end

local function SameValue(a, b)
    if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 1e-4 end
    if type(a) == "boolean" or type(b) == "boolean" then return (a and true or false) == (b and true or false) end
    return a == b
end

local function SetAvailable(control)
    local available = not control.isEnabled or control.isEnabled()
    control.available = available and true or false
    control:SetEnabled(available and true or false)
    control.label:SetTextColor(RGB(available and TEXT or C.dim))
    local row = control.row
    if row and row.layoutDescription then
        local description = Evaluate(row.descriptionSource, control)
        row.layoutDescription:SetText(description or "")
        row.layoutDescription:SetShown(description ~= nil and description ~= "")
        row.layoutDescription:SetTextColor(RGB(available and MUTED or C.dim))
    end
    if control.layoutType == "input" or control.layoutType == "amount" then
        control:SetTextColor(RGB(available and C.bright or C.dim))
    end
    if control.reason then
        local reason = Evaluate(control.disabledReason, control)
        control.reason:SetText(not available and reason or "")
        control.reason:SetShown(not available and reason and reason ~= "")
    end
    if not available and control.menu and control.menu:IsShown() then
        control.menu:Hide()
    end
    if control.Paint then control:Paint() end
    return available
end

local function OptionsFor(control)
    if (control.binding == "fontFace" or control.binding == "incomingFontFace") and BD.GetFontFaceOptions then
        control.options = BD.GetFontFaceOptions()
    end
    return type(control.options) == "function" and control.options() or control.options or {}
end

local function OptionText(option)
    return option.label or (option.labelKey and Localize(option.labelKey)) or tostring(option.id or "")
end

local function OptionDisplay(option)
    local text = OptionText(option)
    if option.recommended then
        text = text .. " |cffa39a8a(" .. Localize("Recommended") .. ")|r"
    end
    return text
end

local function HideFontPreview(menu, owner)
    local preview = menu.fontPreview
    if preview and (not owner or preview.owner == owner) then
        preview.owner = nil
        preview:Hide()
    end
end

local function ShowFontPreview(menu, entry)
    if not menu.owner or (menu.owner.binding ~= "fontFace" and menu.owner.binding ~= "incomingFontFace")
        or not menu:IsShown() then return end
    if GameTooltip then GameTooltip:Hide() end
    local preview = menu.fontPreview
    if not preview then
        preview = CreateFrame("Frame", nil, menu, "BackdropTemplate")
        preview:SetFrameStrata("TOOLTIP")
        preview:SetFrameLevel(menu:GetFrameLevel() + 4)
        preview:SetClampedToScreen(true)
        preview:EnableMouse(false)
        W.Backdrop(preview, "menu")
        preview.label = W.Text(preview, "", 14, -12, nil, nil, C.muted)
        preview.label:SetWordWrap(false)
        preview.number = preview:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        preview.number:SetPoint("TOPLEFT", 14, -36)
        preview.number:SetWordWrap(false)
        menu.fontPreview = preview
    end
    local incoming = menu.owner.binding == "incomingFontFace"
    local preset = BD:GetStylePreset(incoming and BD.db.numberStyle == "impact" and "retail" or nil)
    local size = ((incoming and BD.db.incomingFontSize) or BD.db.fontSize or BD.DEFAULTS.fontSize) * preset.fontScale
    BD.SafeSetFont(preview.number, BD.ResolveFontPath(entry.optionId), size, preset.fontFlags, BD.MIN_NUMBER_FONT_SIZE)
    local shadow = preset.shadowOffset
    preview.number:SetShadowOffset(shadow and shadow[1] or 0, shadow and shadow[2] or 0)
    preview.number:SetShadowColor(0, 0, 0, 1)
    preview.number:SetTextColor(unpack(preset.defaultColor))
    preview.number:SetText("12345")
    preview.label:SetWidth(0)
    preview.label:SetText(entry:GetText())
    local width = math.max(120, preview.label:GetStringWidth(), preview.number:GetStringWidth()) + 28
    local screenWidth = UIParent:GetWidth() * UIParent:GetEffectiveScale() / preview:GetEffectiveScale()
    width = math.min(width, math.max(120, screenWidth - 24))
    preview.label:SetWidth(width - 28)
    preview:SetSize(width, 50 + math.max(size, preview.number:GetStringHeight()))
    preview:ClearAllPoints()
    preview:SetPoint("TOPLEFT", entry, "TOPRIGHT", 12, 0)
    preview.owner = entry
    preview:Show()
end

local MENU_ROW, MENU_PAD = 32, 6

local function CreateMenu(root)
    local layer = CreateFrame("Button", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("FULLSCREEN_DIALOG")
    layer:EnableMouse(true)
    layer:EnableMouseWheel(true)
    layer:Hide()
    local menu = CreateFrame("Frame", nil, layer, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(layer:GetFrameLevel() + 2)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:EnableMouseWheel(true)
    W.Backdrop(menu, "menu")
    menu.entries = {}
    menu.layer = layer
    local scroll = CreateFrame("ScrollFrame", nil, menu)
    scroll:SetPoint("TOPLEFT", MENU_PAD, -MENU_PAD)
    scroll:SetPoint("BOTTOMRIGHT", -MENU_PAD - 8, MENU_PAD)
    scroll:EnableMouseWheel(true)
    local child = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(child)
    menu.scroll = scroll
    menu.child = child
    local thumb = CreateFrame("Frame", nil, menu)
    thumb:SetWidth(4)
    W.Paint(thumb, C.edge, 2)
    menu.thumb = thumb
    local function UpdateThumb()
        HideFontPreview(menu)
        local full = child:GetHeight()
        local view = scroll:GetHeight()
        local maximum = math.max(0, full - view)
        if maximum <= 0 or view <= 0 then thumb:Hide(); return end
        local height = math.max(18, view * view / full)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -5, -MENU_PAD - (view - height) * scroll:GetVerticalScroll() / maximum)
        thumb:SetHeight(height)
        thumb:Show()
    end
    local function MouseWheel(_, delta)
        local maximum = math.max(0, child:GetHeight() - scroll:GetHeight())
        scroll:SetVerticalScroll(math.max(0, math.min(maximum, scroll:GetVerticalScroll() - delta * MENU_ROW)))
        UpdateThumb()
    end
    menu.MouseWheel = MouseWheel
    menu.UpdateThumb = UpdateThumb
    layer:SetScript("OnMouseWheel", function() end)
    layer:SetScript("OnClick", function() menu:Hide() end)
    menu:SetScript("OnMouseWheel", MouseWheel)
    scroll:SetScript("OnMouseWheel", MouseWheel)
    scroll:SetScript("OnVerticalScroll", UpdateThumb)
    function menu:Dismiss() self:Hide() end
    menu:SetScript("OnHide", function(self)
        HideFontPreview(self)
        layer:Hide()
        if self.owner then
            self.owner.optionsOpen = nil
            if self.owner.optionsTrailing then W.SetIcon(self.owner.optionsTrailing, "ChevronDown") end
            PaintButton(self.owner)
        end
        self.owner = nil
        if root.transientMenu == self then root.transientMenu = nil end
        root.pageScrollLocked = false
    end)
    return menu
end

local function OpenMenu(control, root)
    if not control:IsEnabled() then return end
    if control.menu and control.menu:IsShown() then control.menu:Hide(); return end
    root:DismissTransient()
    local menu = control.menu or CreateMenu(root)
    control.menu = menu
    menu.layer:SetScale(root:GetScale())
    menu.owner = control
    local options = OptionsFor(control)
    local selected = GetBinding(control.binding)
    for _, entry in ipairs(menu.entries) do entry:Hide() end
    local width = control:GetWidth()
    for index, option in ipairs(options) do
        local entry = menu.entries[index]
        if not entry then
            entry = W.Button(menu.child, "", width - 20, MENU_ROW, nil, "menu")
            entry.optionsRadius = 6
            entry:EnableMouseWheel(true)
            entry:SetScript("OnMouseWheel", menu.MouseWheel)
            local font = entry:GetFontString()
            font:SetPoint("LEFT", 10, 0)
            font:SetPoint("RIGHT", -30, 0)
            entry.check = W.Icon(entry, "Check", 15, GOLD, "OVERLAY")
            entry.check:SetPoint("RIGHT", -10, 0)
            Hook(entry, "OnEnter", function(self) ShowFontPreview(menu, self) end)
            Hook(entry, "OnLeave", function(self) HideFontPreview(menu, self) end)
            Hook(entry, "OnHide", function(self) HideFontPreview(menu, self) end)
            menu.entries[index] = entry
        end
        entry.optionId = option.id
        entry:SetText(OptionDisplay(option))
        entry.check:SetShown(option.id == selected)
        W.SetSelected(entry, option.id == selected)
        local optionId = option.id
        entry:SetScript("OnClick", function()
            menu:Hide()
            if control:IsEnabled() then Changed(root, control.binding, optionId, control.onChanged) end
        end)
        entry:ClearAllPoints()
        entry:SetPoint("TOPLEFT", 0, -(index - 1) * MENU_ROW)
        entry:Show()
        width = math.max(width, W.TextWidth(entry:GetFontString()) + 60)
    end
    -- Clamp long translations while preserving a useful viewport on small UI scales.
    local screenScale = root:GetScale()
    width = math.min(width, math.max(CONTROL_WIDTH, UIParent:GetWidth() / screenScale - 40))
    local fullHeight = math.max(MENU_ROW, #options * MENU_ROW)
    local viewHeight = math.min(fullHeight, 8 * MENU_ROW, math.max(MENU_ROW * 2, UIParent:GetHeight() / screenScale - 80))
    menu:SetSize(width, viewHeight + MENU_PAD * 2)
    menu.child:SetSize(width - MENU_PAD * 2 - 8, fullHeight)
    for _, entry in ipairs(menu.entries) do entry:SetWidth(width - MENU_PAD * 2 - 8) end
    menu:ClearAllPoints()
    local bottom = control:GetBottom()
    if bottom and bottom < viewHeight + 24 then
        menu:SetPoint("BOTTOMRIGHT", control, "TOPRIGHT", 0, 6)
    else
        menu:SetPoint("TOPRIGHT", control, "BOTTOMRIGHT", 0, -6)
    end
    root.transientMenu = menu
    root.pageScrollLocked = true
    control.optionsOpen = true
    if control.optionsTrailing then W.SetIcon(control.optionsTrailing, "ChevronUp") end
    PaintButton(control)
    menu.layer:Show()
    menu:Show()
    menu.scroll:SetVerticalScroll(0)
    -- Keep the current font/choice in view when lists exceed the popup viewport.
    for index, option in ipairs(options) do
        if option.id == selected then
            menu.scroll:SetVerticalScroll(math.min(math.max(0, fullHeight - viewHeight), (index - 1) * MENU_ROW))
            break
        end
    end
    menu.UpdateThumb()
    menu:Raise()
end

local function FormatAmount(number)
    number = tonumber(number) or 0
    if number >= 1000000 and number % 1000000 == 0 then return string.format("%.0fm", number / 1000000) end
    if number >= 1000000 then return string.format("%.1fm", number / 1000000) end
    if number >= 1000 and number % 1000 == 0 then return string.format("%.0fk", number / 1000) end
    if number >= 1000 then return string.format("%.1fk", number / 1000) end
    return tostring(number)
end

local function ParseAmount(text)
    text = string.gsub(string.lower(text or ""), "%s", "")
    if text == "" then return 0 end
    local number, suffix = string.match(text, "^([%d%.]+)([km]?)$")
    number = tonumber(number or text)
    if not number or number ~= number or number == math.huge or number == -math.huge then return nil end
    if suffix == "k" then number = number * 1000 end
    if suffix == "m" then number = number * 1000000 end
    if number == math.huge then return nil end
    return math.floor(math.max(0, number))
end

-- Typed slider values keep digits, one leading minus when the range allows it, and one
-- decimal point on fractional sliders. A comma is read as the decimal point.
local function SanitizeEntry(text, allowNegative, allowDecimal)
    text = string.gsub(text or "", ",", ".")
    local negative = allowNegative and string.sub(text, 1, 1) == "-"
    local clean = string.gsub(text, allowDecimal and "[^%d%.]" or "%D", "")
    local point = allowDecimal and string.find(clean, ".", 1, true)
    if point then
        clean = string.sub(clean, 1, point) .. string.gsub(string.sub(clean, point + 1), "%.", "")
    end
    return (negative and "-" or "") .. clean
end

-- Rounds to the slider's display precision and clamps to its range, but not to its step.
local function ParseEntry(text, minimum, maximum, decimals)
    local number = tonumber(text)
    if not number then return nil end
    local scale = 10 ^ decimals
    number = math.floor(number * scale + 0.5) / scale
    return math.max(minimum, math.min(maximum, number))
end

local function StepDecimals(step)
    local decimals = 0
    while decimals < 4 do
        local scaled = step * 10 ^ decimals
        if math.abs(scaled - math.floor(scaled + 0.5)) < 1e-9 then break end
        decimals = decimals + 1
    end
    return decimals
end

local function CreateValueEntry(root)
    local layer = CreateFrame("Button", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("FULLSCREEN_DIALOG")
    layer:EnableMouse(true)
    layer:EnableMouseWheel(true)
    layer:Hide()
    local popup = CreateFrame("Frame", nil, layer, "BackdropTemplate")
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetFrameLevel(layer:GetFrameLevel() + 2)
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    W.Backdrop(popup, "menu")
    popup.layer = layer
    local input = W.EditBox(popup, 110, 32)
    input:SetPoint("TOPLEFT", 12, -12)
    input:SetMaxLetters(10)
    popup.input = input
    local function PaintInput(focused)
        W.Backdrop(input, focused and "focus" or "control")
    end
    PaintInput(false)
    local apply = W.Button(popup, Localize("Apply"), 76, 32, function() popup:Commit() end)
    apply:SetPoint("TOPRIGHT", -12, -12)
    local range = W.Text(popup, "", 12, -54, nil, nil, MUTED)
    range:SetWordWrap(false)
    popup.range = range
    layer:SetScript("OnMouseWheel", function() end)
    layer:SetScript("OnClick", function() popup:Hide() end)
    input:SetScript("OnTextChanged", function(self, userInput)
        if not userInput or not popup.request then return end
        local text = self:GetText()
        local request = popup.request
        local clean = SanitizeEntry(text, request.minimum < 0, request.decimals > 0)
        if clean == text then return end
        local cursor = self:GetCursorPosition() - (#text - #clean)
        self:SetText(clean)
        self:SetCursorPosition(math.max(0, math.min(#clean, cursor)))
    end)
    input:SetScript("OnEnterPressed", function() popup:Commit() end)
    input:SetScript("OnEscapePressed", function() popup:Hide() end)
    input:SetScript("OnEditFocusGained", function() PaintInput(true) end)
    input:SetScript("OnEditFocusLost", function() PaintInput(false) end)
    function popup:Commit()
        local request = self.request
        local value = request and ParseEntry(input:GetText(), request.minimum, request.maximum, request.decimals)
        self:Hide()
        if value ~= nil then request.apply(value) end
    end
    popup:SetScript("OnHide", function(self)
        layer:Hide()
        input:ClearFocus()
        self.owner, self.request = nil, nil
        if root.transientMenu == self then root.transientMenu = nil end
        root.pageScrollLocked = false
    end)
    return popup
end

local function OpenValueEntry(control, root, request)
    if not control:IsEnabled() then return end
    root:DismissTransient()
    local popup = root.valueEntry or CreateValueEntry(root)
    root.valueEntry = popup
    popup.layer:SetScale(root:GetScale())
    popup.owner, popup.request = control, request
    popup.range:SetText(request.range)
    popup:SetSize(math.max(222, popup.range:GetStringWidth() + 24), 80)
    popup:ClearAllPoints()
    local anchor = control.entryButton
    local bottom = anchor:GetBottom()
    if bottom and bottom < 104 then
        popup:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 6)
    else
        popup:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -6)
    end
    root.transientMenu = popup
    root.pageScrollLocked = true
    popup.layer:Show()
    popup:Show()
    popup:Raise()
    popup.input:SetText(string.format("%." .. request.decimals .. "f", request.value))
    popup.input:SetFocus()
    popup.input:HighlightText()
end

-- Display-mode card artwork, drawn with textures so it needs no extra image files.
local function ArtNumber(parent, text, size, x, y, alpha, color)
    local number = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    number.optionsSmall = size < BD.MIN_FONT_SIZE
    W.SetFont(number, "semibold", size, "OUTLINE")
    number:SetText(text)
    color = color or C.number
    number:SetTextColor(color[1], color[2], color[3], alpha or 1)
    number:SetPoint("BOTTOM", parent, "BOTTOM", x, y)
    return number
end

local ART = {
    nameplates = function(art)
        local bar = CreateFrame("Frame", nil, art)
        bar:SetSize(96, 8); bar:SetPoint("BOTTOM", 0, 18)
        local back = bar:CreateTexture(nil, "ARTWORK"); back:SetAllPoints(); back:SetColorTexture(0, 0, 0, 1)
        local health = bar:CreateTexture(nil, "OVERLAY")
        health:SetPoint("TOPLEFT", 1, -1); health:SetPoint("BOTTOMLEFT", 1, 1); health:SetWidth(60)
        health:SetColorTexture(RGB(C.health))
        ArtNumber(art, "9,120", 14, -58, 32)
        ArtNumber(art, "24,800", 21, 4, 40)
        ArtNumber(art, "3,404", 13, -34, 66, 0.5)
    end,
    -- A screen with two areas: incoming hits on the left, outgoing on the right. The newest
    -- number sits at the bottom; older ones fade as they scroll up.
    screen = function(art)
        local screen = CreateFrame("Frame", nil, art)
        screen:SetSize(176, 74); screen:SetPoint("CENTER")
        W.Paint(screen, C.drawer, 6, C.radio)
        local areas = {
            { side = -1, color = C.incoming, numbers = { "-842", "-1.2k", "-96" } },
            { side = 1, color = C.number, numbers = { "2,410", "918", "4,375" } },
        }
        for _, area in ipairs(areas) do
            local column = CreateFrame("Frame", nil, screen)
            column:SetSize(54, 60); column:SetPoint("CENTER", area.side * 50, 0)
            W.Paint(column, { 0.118, 0.102, 0.078, 1 }, 3)
            for line, text in ipairs(area.numbers) do
                ArtNumber(column, text, 12, 0, 4 + (3 - line) * 17, 0.4 + (line - 1) * 0.3, area.color)
            end
        end
    end,
}
W.ART = ART

-- Switch motion -------------------------------------------------------------------------------

local KNOB_SIZE, KNOB_INSET, SWITCH_DURATION = 16, 4, 0.16
local THUMB_SIZE = 14

local function Mix(from, to, t)
    return { from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t,
        from[3] + (to[3] - from[3]) * t, 1 }
end

local function SwitchFrame(control, x, track, knobColor)
    control.knobX, control.trackColor, control.knobColor = x, track, knobColor
    W.Paint(control, track, 12)
    control.knob:SetVertexColor(RGB(knobColor))
    control.knob:ClearAllPoints()
    control.knob:SetPoint("LEFT", control, "LEFT", x, 0)
end

local function FinishSwitch(control)
    local motion = control.motion
    if not motion then return end
    control.motion = nil
    control:SetScript("OnUpdate", nil)
    SwitchFrame(control, motion.toX, motion.toTrack, motion.toKnob)
end

-- Ease out: quick start, gentle settle.
local function SwitchStep(control, elapsed)
    local motion = control.motion
    if not motion then control:SetScript("OnUpdate", nil); return end
    motion.elapsed = motion.elapsed + (elapsed or 0)
    local t = math.min(1, motion.elapsed / SWITCH_DURATION)
    if t >= 1 then FinishSwitch(control); return end
    local e = 1 - (1 - t) * (1 - t) * (1 - t)
    local x = motion.fromX + (motion.toX - motion.fromX) * e
    SwitchFrame(control, x, Mix(motion.fromTrack, motion.toTrack, e), Mix(motion.fromKnob, motion.toKnob, e))
    control.knobX = x
end

-- A switch: native CheckButton behavior with a painted track and knob. The owner sets OnClick
-- and the checked state, then calls Paint.
function W.Switch(parent)
    local control = CreateFrame("CheckButton", nil, parent)
    control:SetSize(40, 24)
    if control.SetHitRectInsets then control:SetHitRectInsets(-6, -6, -8, -8) end
    control.knob = Circle(control, KNOB_SIZE, C.knobOff, "ARTWORK")
    -- Set the switch to its final look, or slide toward it after a click.
    function control:Paint()
        local on = self:GetChecked() and true or false
        local enabled = self:IsEnabled()
        local over = enabled and self.IsMouseOver and self:IsMouseOver()
        local track = not enabled and (on and C.switchOnDisabled or C.switchDisabled)
            or on and (over and C.accentHover or C.accent) or (over and C.switchOffHover or C.switchOff)
        local knobColor = not enabled and C.knobDisabled or on and C.knobOn or C.knobOff
        local x = on and (40 - KNOB_SIZE - KNOB_INSET) or KNOB_INSET
        local animate = self.animateNext and self.knobX and self.knobX ~= x
            and BD.db and BD.db.settingsAnimations and self:IsVisible()
        self.animateNext = nil
        if self.motion and not animate then
            -- Mid-slide (e.g. hover): keep sliding, but toward the current colors.
            self.motion.toX, self.motion.toTrack, self.motion.toKnob = x, track, knobColor
            return
        end
        if animate then
            self.motion = { elapsed = 0, fromX = self.knobX, toX = x,
                fromTrack = self.trackColor or track, toTrack = track,
                fromKnob = self.knobColor or knobColor, toKnob = knobColor }
            self:SetScript("OnUpdate", SwitchStep)
            return
        end
        SwitchFrame(self, x, track, knobColor)
    end
    control:SetScript("OnHide", FinishSwitch)
    control:SetScript("OnEnter", function(self) self:Paint() end)
    control:SetScript("OnLeave", function(self) self:Paint() end)
    return control
end

-- A painted warning with its icon. Returns the box and its label; the box fits the text.
function W.WarningBox(parent, text, width)
    local box = CreateFrame("Frame", nil, parent)
    box:SetWidth(width)
    W.Backdrop(box, "warning")
    local icon = W.Icon(box, "Warning", 16, C.warningIcon)
    icon:SetPoint("TOPLEFT", 14, -13)
    local label = W.Text(box, text, 40, -12, width - 54, nil, C.warningText)
    box:SetHeight(math.max(18, label:GetStringHeight()) + 24)
    box.icon = icon
    return box, label
end

-- Layout ------------------------------------------------------------------------------------

-- Section cards of compact rows on a scrolling page, two rows a line when the card is wide
-- enough. A row's caption and control share its top line; what the setting does is written across
-- the row under them. A setting that differs from its default has a gold mark that puts it back
-- (so does a right-click), and its card a Reset button. A warning about a setting sits in that
-- setting's card, right under it. Rows added before the first heading share an untitled card; an
-- advert stands on the page itself.

local ACTION_HEIGHT = 46              -- the least a row with an action button takes
local ROW_GAP = 4                     -- over a row's description and over its disabled reason
local ROW_LEFT, ROW_RIGHT = 18, 16    -- a row's inner edges; the changed mark sits in the left one
local VALUE_WIDTH = 56                -- a slider's readout
local CAPTION_GAP = 14                -- between a caption and its control
local HALVES_MIN = 600                -- card width from which rows stand two a line
local CARD_HEADER, CARD_FOOT = 40, 6
local PAGE_TOP, PAGE_BOTTOM = 16, 24
local CARD_SPACE = 14
local WARNING_INSET = 12              -- a warning box's margin inside its card

local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

-- `pageId` and `tabId` name the page for search; `width` is the scroll child's starting width.
function W.NewLayout(parent, root, pageId, tabId, width)
    local PAD_LEFT, PAD_RIGHT = 24, 6
    local layout = { parent = parent, root = root, page = pageId, tab = tabId, x = PAD_LEFT,
        width = math.max(200, (width or parent:GetWidth()) - PAD_LEFT - PAD_RIGHT),
        rows = {}, blocks = {}, cards = {}, sections = {}, changedCount = 0, changedRows = {} }
    parent.optionsLayout = layout

    -- A section: a card with its title and, while something in it differs from the defaults, a
    -- Reset button. Without `text` the card is untitled (rows that come before any heading).
    local function OpenCard(text)
        local card = CreateFrame("Frame", nil, parent)
        card:SetSize(layout.width, CARD_HEADER)
        W.Paint(card, C.card, 10, C.line)
        card.isCard, card.rows, card.rules = true, {}, {}
        if text then
            card.titled = true
            card.title = W.Text(card, W.Title(text), ROW_LEFT, -12, nil, nil, GOLD)
            W.SetFont(card.title, "semibold", 15)
            card.title:SetWordWrap(false)
            local line = W.Line(card, C.line, "ARTWORK")
            line:SetHeight(1)
            line:SetPoint("TOPLEFT", 1, -CARD_HEADER)
            line:SetPoint("TOPRIGHT", -1, -CARD_HEADER)
            card.reset = W.Button(card, Localize("Reset"), 64, 26, function() layout:ResetCard(card) end, "ghost")
            card.reset.optionsRadius = 7
            card.reset:SetPoint("TOPRIGHT", -8, -7)
            card.reset:Hide()
            W.Tooltip(card.reset, Localize("Put this section back to its defaults."))
        end
        layout.card = card
        layout.cards[#layout.cards + 1] = card
        layout.blocks[#layout.blocks + 1] = card
        return card
    end

    -- Where the next row is made: the open section's card, opening an untitled one when needed.
    local function Host()
        return layout.card or OpenCard(nil)
    end

    -- Shown in place of the sections while only changed settings are listed and none is.
    local empty = CreateFrame("Frame", nil, parent)
    W.Paint(empty, C.card, 10, C.line)
    local emptyLabel = W.Text(empty, Localize("Nothing on this page differs from the defaults."), 0, 0, 200, nil, MUTED)
    emptyLabel:ClearAllPoints()
    emptyLabel:SetPoint("CENTER", empty, "CENTER", 0, 0)
    emptyLabel:SetJustifyH("CENTER")
    empty.layoutCaption, empty.layoutKind = emptyLabel, "empty"
    empty:Hide()
    layout.empty = empty

    -- A row joins the open section's card; an advert stands on the page and ends that section.
    function layout:AddRow(row, caption, kind)
        row.layoutCaption, row.layoutKind = caption, kind
        self.rows[#self.rows + 1] = row
        if row:GetParent() == parent then
            self.card = nil
            self.blocks[#self.blocks + 1] = row
        else
            row.layoutCard = self.card
            self.card.rows[#self.card.rows + 1] = row
        end
    end

    -- Rows added inside `build` show only while `predicate()` is true; checked on every reflow.
    -- A card shows while any of its rows does.
    function layout:When(predicate, build)
        local first = #self.rows + 1
        build(self)
        for index = first, #self.rows do
            local row = self.rows[index]
            local previous = row.isVisible
            row.isVisible = function() return predicate() and (not previous or previous()) end
        end
    end

    function layout:Heading(text)
        self.section = text
        return OpenCard(text).title
    end

    -- Small supporting text across a section.
    function layout:Note(text)
        local row = CreateFrame("Frame", nil, Host())
        row:SetSize(self.width, 28)
        local label = W.SetSmall(W.Text(row, text, ROW_LEFT, -10, self.width - ROW_LEFT - ROW_RIGHT, nil, MUTED))
        label.row = row
        self:AddRow(row, label, "note")
        return label
    end

    -- The setting row a warning is about: the nearest control above it in the same card, past
    -- other notes and warnings.
    function layout:WarningTarget()
        for index = #self.rows, 1, -1 do
            local row = self.rows[index]
            if row.layoutCard ~= self.card then return nil end
            if row.layoutKind == "control" then return row end
            if row.layoutKind ~= "note" and row.layoutKind ~= "warning" then return nil end
        end
    end

    -- A warning in the section. `target` is the setting it is about (default: the one above it,
    -- false for none); that setting keeps a line of its own with the warning right under it.
    function layout:Warning(text, target)
        local host = Host()
        if target == nil then target = self:WarningTarget() end
        local row = CreateFrame("Frame", nil, host)
        row:SetSize(self.width, 40)
        local box = CreateFrame("Frame", nil, row)
        box:SetSize(self.width - WARNING_INSET * 2, 40)
        W.Paint(box, C.warning, 8)
        local icon = W.Icon(box, "Warning", 16, C.warningIcon)
        icon:SetPoint("TOPLEFT", 12, -12)
        local label = W.SetSmall(W.Text(box, text, 38, -11, self.width - WARNING_INSET * 2 - 50, nil, C.warningText))
        row.box, row.icon = box, icon
        label.row = row
        row.warningTarget = target or nil
        self:AddRow(row, label, "warning")
        return label
    end

    -- A setting row: the caption on the left of its top line (the control goes on the right), the
    -- description under both and, while the control is disabled, the reason under that.
    function layout:NewRow(label, disabledReason, tip)
        local row = CreateFrame("Frame", nil, Host())
        row:SetSize(self.width, ACTION_HEIGHT)
        row:EnableMouse(true)
        local inner = self.width - ROW_LEFT - ROW_RIGHT
        local caption = W.Text(row, label, ROW_LEFT, -ROW_PAD, nil, nil, TEXT)
        W.SetFont(caption, "medium", 14)
        local text = Evaluate(tip)
        local description = W.SetSmall(W.Text(row, text or "", ROW_LEFT, 0, inner, nil, MUTED))
        description:SetShown(text ~= nil and text ~= "")
        row.layoutDescription, row.descriptionSource = description, tip
        local reason
        if disabledReason then
            reason = W.SetSmall(W.Text(row, Evaluate(disabledReason) or "", ROW_LEFT, 0, inner, nil, C.reasonText))
        end
        row.layoutReason = reason
        self:AddRow(row, caption, "control")
        return row, caption, reason
    end

    -- Tie a control to its setting's default: a gold mark beside the caption while the setting
    -- differs (click it to put the default back), a right-click reset on `targets`, and a tooltip
    -- saying so. A setting without a known default gets none of these.
    local function Bind(control, row, targets)
        function control:IsChanged()
            local default = BindingDefault(self.binding)
            if default == nil then return false end
            return not SameValue(GetBinding(self.binding), default)
        end
        function control:ResetSetting()
            if not self:IsChanged() or (self.IsEnabled and not self:IsEnabled()) then return end
            Changed(root, self.binding, BindingDefault(self.binding), self.onChanged)
        end
        if BindingDefault(control.binding) == nil then return end
        local mark = CreateFrame("Button", nil, row)
        mark:SetSize(16, 16)
        mark.dot = Circle(mark, 6, GOLD, "ARTWORK")
        mark.dot:SetPoint("CENTER")
        mark.icon = W.Icon(mark, "Reset", 13, GOLD, "OVERLAY")
        mark.icon:SetPoint("CENTER")
        mark.icon:Hide()
        mark:SetScript("OnEnter", function(self) self.dot:Hide(); self.icon:Show() end)
        mark:SetScript("OnLeave", function(self) self.dot:Show(); self.icon:Hide() end)
        mark:SetScript("OnClick", function() control:ResetSetting() end)
        mark:Hide()
        W.Tooltip(mark, Localize("Reset to default"))
        row.layoutMark = mark
        local function RightClick(_, button)
            if button == "RightButton" then control:ResetSetting() end
        end
        local function Tip()
            if control:IsChanged() then return Localize("Changed from the default. Right-click to reset.") end
        end
        for _, target in ipairs(targets) do
            Hook(target, "OnMouseUp", RightClick)
            W.Tooltip(target, Tip)
        end
    end

    -- `targets`, when given, are the frames a right-click resets the setting from.
    function layout:Register(control, binding, row, caption, reason, _, tip, enabled, onChanged, disabledReason, targets)
        control.row, control.label, control.reason = row, caption, reason
        row.layoutControl = control
        control.binding, control.isEnabled, control.onChanged = binding, enabled, onChanged
        control.disabledReason = disabledReason
        local meta = { id = BindingId(binding), label = caption:GetText(), tip = Evaluate(tip, control),
            page = pageId, tab = tabId, section = self.section, y = 0 }
        control.searchMeta = meta
        root:RegisterControl(control, meta)
        if targets then Bind(control, row, targets) end
        return control
    end

    function layout:Checkbox(key, label, tip, enabledPredicate, onChanged, disabledReason)
        local row, caption, reason = self:NewRow(label, disabledReason, tip)
        local control = W.Switch(row)
        control.layoutType = "switch"
        -- Clicking anywhere on the row flips the switch.
        Hook(row, "OnMouseUp", function(_, mouseButton)
            if mouseButton == "LeftButton" and control:IsEnabled() then
                control.animateNext = true
                Changed(root, key, not GetBinding(key), onChanged)
            end
        end)
        self:Register(control, key, row, caption, reason, nil, tip, enabledPredicate, onChanged, disabledReason,
            { row, control })
        control:SetScript("OnClick", function(self)
            self.animateNext = true
            if self:IsEnabled() then Changed(root, key, self:GetChecked() and true or false, onChanged) end
            self:Paint()
        end)
        function control:Refresh()
            self:SetChecked(GetBinding(key) and true or false)
            SetAvailable(self)
        end
        control:Refresh()
        return control
    end

    function layout:Slider(key, label, minimum, maximum, step, formatter, enabledPredicate, onChanged, disabledReason)
        local row, caption, reason = self:NewRow(label, disabledReason)
        local control = CreateFrame("Slider", nil, row)
        if control.SetOrientation then control:SetOrientation("HORIZONTAL") end
        control:SetSize(140, 20)
        control:SetMinMaxValues(minimum, maximum)
        control:SetValueStep(step)
        if control.SetObeyStepOnDrag then control:SetObeyStepOnDrag(true) end
        if control.SetHitRectInsets then control:SetHitRectInsets(-4, -4, -8, -8) end
        control:EnableMouseWheel(true)
        if control.SetThumbTexture then
            control:SetThumbTexture(ROUND)
            local thumb = control.GetThumbTexture and control:GetThumbTexture()
            if thumb then thumb:SetSize(THUMB_SIZE, THUMB_SIZE); thumb:SetVertexColor(RGB(C.bright)); NoSnap(thumb) end
            control.thumb = thumb
        end
        local rail = CreateFrame("Frame", nil, control)
        rail:SetHeight(4)
        rail:SetPoint("LEFT", 0, 0); rail:SetPoint("RIGHT", 0, 0)
        if rail.SetFrameLevel and control.GetFrameLevel then rail:SetFrameLevel(math.max(0, control:GetFrameLevel() - 1)) end
        W.Paint(rail, C.switchOff, 2)
        local fill = CreateFrame("Frame", nil, rail)
        fill:SetPoint("TOPLEFT"); fill:SetPoint("BOTTOMLEFT")
        W.Paint(fill, GOLD, 2)
        control.rail, control.fill = rail, fill
        local valueText = W.Text(row, "", 0, 0, VALUE_WIDTH, nil, C.bright)
        W.SetFont(valueText, "medium", 14)
        valueText:ClearAllPoints()
        valueText:SetPoint("RIGHT", row, "TOPRIGHT", -ROW_RIGHT, -(ROW_PAD + CONTROL_HEIGHT / 2))
        valueText:SetJustifyH("RIGHT")
        valueText:SetWordWrap(false)
        control.valueText = valueText
        control.layoutType = "slider"
        self:Register(control, key, row, caption, reason, nil, nil, enabledPredicate, onChanged, disabledReason,
            { row, control })
        local function Normalize(value)
            value = math.max(minimum, math.min(maximum, value))
            local rounded = minimum + math.floor((value - minimum) / step + 0.5) * step
            return math.max(minimum, math.min(maximum, rounded))
        end
        local function Format(value)
            return formatter and formatter(value) or tostring(value)
        end
        -- Clicking the readout types an exact value. It clamps to the range but not the step.
        local entry = CreateFrame("Button", nil, row)
        entry:SetPoint("TOPRIGHT", valueText, "TOPRIGHT", 4, 4)
        local underline = entry:CreateTexture(nil, "ARTWORK")
        underline:SetPoint("BOTTOMLEFT", 4, 2)
        underline:SetPoint("BOTTOMRIGHT", -4, 2)
        underline:SetHeight(1)
        underline:SetColorTexture(RGB(GOLD))
        underline:Hide()
        local function RestEntry()
            valueText:SetTextColor(RGB(control:IsEnabled() and C.bright or C.dim))
            underline:Hide()
        end
        entry:SetScript("OnEnter", function()
            if not control:IsEnabled() then return end
            valueText:SetTextColor(RGB(GOLD))
            underline:Show()
        end)
        entry:SetScript("OnLeave", RestEntry)
        entry:SetScript("OnHide", function()
            RestEntry()
            if root.valueEntry and root.valueEntry.owner == control then root.valueEntry:Hide() end
        end)
        local decimals = StepDecimals(step)
        entry:SetScript("OnClick", function()
            OpenValueEntry(control, root, {
                value = tonumber(GetBinding(key)) or minimum,
                minimum = minimum,
                maximum = maximum,
                decimals = decimals,
                range = string.format(Localize("Range: %s to %s"), Format(minimum), Format(maximum)),
                apply = function(value)
                    if control:IsEnabled() and value ~= GetBinding(key) then
                        Changed(root, key, value, onChanged)
                    end
                end,
            })
        end)
        W.Tooltip(entry, function()
            if control:IsEnabled() then return Localize("Click to type an exact value.") end
            return Evaluate(control.disabledReason, control)
        end)
        control.entryButton = entry
        function control:PaintFill(value)
            local width = self:GetWidth()
            if not width or width <= 0 then return end
            local ratio = maximum > minimum and (math.max(minimum, math.min(maximum, value)) - minimum) / (maximum - minimum) or 0
            self.fill:SetWidth(math.max(4, THUMB_SIZE / 2 + ratio * (width - THUMB_SIZE)))
        end
        local function Display(value)
            valueText:SetText(Format(value))
            entry:SetSize(math.max(24, valueText:GetStringWidth() + 8), valueText:GetStringHeight() + 8)
            control:PaintFill(value)
        end
        function control:Paint()
            local enabled = self:IsEnabled()
            W.Paint(self.fill, enabled and GOLD or C.switchOnDisabled, 2)
            if self.thumb then self.thumb:SetVertexColor(RGB(enabled and C.bright or C.knobDisabled)) end
            valueText:SetTextColor(RGB(enabled and C.bright or C.dim))
        end
        control:SetScript("OnValueChanged", function(self, value)
            if self.refreshing or not self:IsEnabled() then return end
            value = Normalize(value)
            Display(value)
            if value ~= GetBinding(key) then Changed(root, key, value, onChanged) end
        end)
        control:SetScript("OnMouseWheel", function(self, delta)
            if root.pageScrollLocked or not self:IsEnabled() then return end
            self:SetValue(Normalize((tonumber(GetBinding(key)) or minimum) + step * delta))
        end)
        control:SetScript("OnSizeChanged", function(self) self:PaintFill(tonumber(GetBinding(key)) or minimum) end)
        function control:Refresh()
            local value = tonumber(GetBinding(key)) or minimum
            self.refreshing = true
            self:SetValue(Normalize(value))
            self.refreshing = nil
            Display(value)
            SetAvailable(self)
        end
        control:Refresh()
        return control
    end

    function layout:Choice(key, label, options, tip, enabledPredicate, onChanged, disabledReason)
        local row, caption, reason = self:NewRow(label, disabledReason, tip)
        local control = W.Button(row, "", 200, CONTROL_HEIGHT, nil, "flat")
        control.layoutType = "choice"
        local font = control:GetFontString()
        font:SetPoint("LEFT", 12, 0)
        font:SetPoint("RIGHT", -32, 0)
        font:SetJustifyH("LEFT")
        font:SetWordWrap(false)
        control.optionsTrailing = W.Icon(control, "ChevronDown", 16, C.muted, "OVERLAY")
        control.optionsTrailing:SetPoint("RIGHT", -10, 0)
        control.options = options
        self:Register(control, key, row, caption, reason, nil, tip, enabledPredicate, onChanged, disabledReason,
            { row, control })
        control:SetScript("OnClick", function() OpenMenu(control, root) end)
        Hook(control, "OnHide", function() if control.menu then control.menu:Hide() end end)
        control.Paint = PaintButton
        function control:Refresh()
            local value = GetBinding(key)
            local text = tostring(value or "")
            for _, option in ipairs(OptionsFor(self)) do
                if option.id == value then text = OptionDisplay(option); break end
            end
            self:SetText(text)
            SetAvailable(self)
        end
        control:Refresh()
        return control
    end

    local function FocusPaint(self) W.Backdrop(self, "focus") end

    function layout:Input(key, label, tip, onChanged, enabledPredicate, disabledReason)
        local row, caption, reason = self:NewRow(label, disabledReason, tip)
        local control = W.EditBox(row, 120, CONTROL_HEIGHT)
        control:SetMaxLetters(12)
        control:SetNumeric(false)
        control:SetJustifyH("RIGHT")
        control.layoutType = "amount"
        self:Register(control, key, row, caption, reason, nil, tip, enabledPredicate, onChanged, disabledReason,
            { row, control })
        local function Commit(self)
            if self.refreshing or not self:IsEnabled() then return end
            if not self.dirty then return end
            local value = ParseAmount(self:GetText())
            self.dirty = nil
            if value == nil then self:Refresh(); return end
            if value ~= GetBinding(key) then
                Changed(root, key, value, onChanged)
            else
                self:Refresh()
            end
        end
        control:SetScript("OnEnterPressed", function(self) Commit(self); self:ClearFocus() end)
        control:SetScript("OnEscapePressed", function(self)
            self.cancelling = true
            self.dirty = nil
            self:Refresh()
            self:ClearFocus()
            self.cancelling = nil
        end)
        control:SetScript("OnEditFocusGained", FocusPaint)
        control:SetScript("OnEditFocusLost", function(self)
            W.Backdrop(self, "control")
            if not self.cancelling then Commit(self) end
        end)
        control:SetScript("OnTextChanged", function(self, userInput)
            if userInput and not self.refreshing then self.dirty = true end
        end)
        function control:Refresh()
            -- Passive refreshes must not discard a threshold being typed.
            if self.dirty and self:HasFocus() then SetAvailable(self); return end
            self.refreshing = true
            self:SetText(FormatAmount(GetBinding(key)))
            self.dirty = nil
            self.refreshing = nil
            SetAvailable(self)
        end
        control:Refresh()
        return control
    end

    -- A secondary button. Its description, when present, sits to its left.
    function layout:Action(id, label, tip, callback, enabledPredicate, disabledReason)
        local row, caption, reason = self:NewRow(label, disabledReason, tip)
        local control = W.Button(row, label, 160, CONTROL_HEIGHT, function()
            root:DismissTransient()
            if callback then callback() end
            root:Refresh()
        end, "flat")
        local font = control:GetFontString()
        font:ClearAllPoints(); font:SetPoint("LEFT", 14, 0); font:SetPoint("RIGHT", -14, 0)
        font:SetJustifyH("CENTER")
        W.SetFont(font, "medium", 14)
        caption:Hide()
        control.layoutType = "action"
        self:Register(control, id, row, caption, reason, nil, tip, enabledPredicate, nil, disabledReason)
        control.Paint = PaintButton
        function control:Refresh()
            if self.isEnabled then SetAvailable(self) end
            local description = Evaluate(row.descriptionSource, self)
            row.layoutDescription:SetText(description or "")
            row.layoutDescription:SetShown(description ~= nil and description ~= "")
        end
        control:Refresh()
        return control
    end

    -- Free text such as a name, committed on Enter or focus loss (Input parses amounts instead).
    function layout:TextInput(key, label, tip, maxLetters, onChanged, enabledPredicate, disabledReason)
        local row, caption, reason = self:NewRow(label, disabledReason, tip)
        local control = W.EditBox(row, 200, CONTROL_HEIGHT)
        control:SetMaxLetters(maxLetters or 24)
        control:SetNumeric(false)
        control.layoutType = "input"
        self:Register(control, key, row, caption, reason, nil, tip, enabledPredicate, onChanged, disabledReason,
            { row, control })
        local function Commit(self)
            if self.refreshing or not self:IsEnabled() or not self.dirty then return end
            self.dirty = nil
            local value = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if value == "" or value == GetBinding(key) then self:Refresh(); return end
            Changed(root, key, value, onChanged)
        end
        control:SetScript("OnEnterPressed", function(self) Commit(self); self:ClearFocus() end)
        control:SetScript("OnEscapePressed", function(self)
            self.cancelling = true
            self.dirty = nil
            self:Refresh()
            self:ClearFocus()
            self.cancelling = nil
        end)
        control:SetScript("OnEditFocusGained", FocusPaint)
        control:SetScript("OnEditFocusLost", function(self)
            W.Backdrop(self, "control")
            if not self.cancelling then Commit(self) end
        end)
        control:SetScript("OnTextChanged", function(self, userInput)
            if userInput and not self.refreshing then self.dirty = true end
        end)
        function control:Refresh()
            if self.dirty and self:HasFocus() then SetAvailable(self); return end
            self.refreshing = true
            self:SetText(tostring(GetBinding(key) or ""))
            self.dirty = nil
            self.refreshing = nil
            SetAvailable(self)
        end
        control:Refresh()
        return control
    end

    -- Picture cards side by side that pick one value, e.g. the display mode. Each card is
    -- { id, title, body, image, art }; title and body are already localized. `art` (or the
    -- id) names built-in artwork; otherwise `image` is shown.
    local ART_HEIGHT, CARD_TITLE_TOP = 96, 116
    function layout:Cards(key, cards, onChanged)
        local row = CreateFrame("Frame", nil, Host())
        row:SetSize(self.width, 200)
        row.cards = {}
        local titles = {}
        for index, info in ipairs(cards) do
            local card = CreateFrame("Button", nil, row, "BackdropTemplate")
            local art = CreateFrame("Frame", nil, card)
            W.Paint(art, C.sidebar, 8)
            local draw = ART[info.art or info.id]
            if draw then
                draw(art)
            elseif info.image then
                local image = art:CreateTexture(nil, "ARTWORK")
                image:SetPoint("TOPLEFT", 1, -1)
                image:SetPoint("BOTTOMRIGHT", -1, 1)
                pcall(image.SetTexture, image, info.image)
            end
            card.art = art
            card.radio = Circle(card, 16, C.radio, "ARTWORK", 1)
            card.hole = Circle(card, 12, C.window, "ARTWORK", 2)
            card.hole:SetPoint("CENTER", card.radio, "CENTER")
            card.badge = Circle(card, 6, C.knobOn, "ARTWORK", 3)
            card.badge:SetPoint("CENTER", card.radio, "CENTER")
            card.title = W.Text(card, info.title, 40, 0, nil, nil, C.bright)
            W.SetFont(card.title, "semibold", 15)
            card.body = W.SetSmall(W.Text(card, info.body, 16, 0, nil, nil, MUTED))
            card.id = info.id
            card:SetScript("OnClick", function()
                if GetBinding(key) ~= info.id then Changed(root, key, info.id, onChanged) end
            end)
            card:SetScript("OnEnter", function(self) self:Paint() end)
            card:SetScript("OnLeave", function(self) self:Paint() end)
            -- A darker well inside the section card; the chosen one is lit and ringed in gold.
            function card:Paint()
                local selected = self.id == GetBinding(key)
                local over = self.IsMouseOver and self:IsMouseOver()
                local fill = selected and C.cardSelected or over and C.cardHover or C.window
                W.Paint(self, fill, 10, selected and GOLD or C.edge)
                self.radio:SetVertexColor(RGB(selected and GOLD or C.radio))
                self.hole:SetVertexColor(RGB(fill))
                self.hole:SetShown(not selected)
                self.badge:SetShown(selected)
                self.title:SetTextColor(RGB(selected and C.bright or C.text))
            end
            row.cards[index] = card
            titles[index] = info.title
        end
        function row:Refresh()
            for _, card in ipairs(self.cards) do card:Paint() end
        end
        -- Lay the cards out across `width`, `x` in and `y` down the row; returns their height.
        function row:LayoutCards(width, x, y)
            x, y = x or 0, y or 0
            local gap, count = 14, #self.cards
            local cardWidth = math.floor((width - gap * (count - 1)) / count)
            local tallest = 0
            for index, card in ipairs(self.cards) do
                card:ClearAllPoints()
                card:SetPoint("TOPLEFT", self, "TOPLEFT", x + (index - 1) * (cardWidth + gap), -y)
                card:SetWidth(cardWidth)
                card.art:ClearAllPoints()
                card.art:SetPoint("TOPLEFT", 6, -6)
                card.art:SetSize(cardWidth - 12, ART_HEIGHT)
                card.title:SetWidth(cardWidth - 56)
                card.title:ClearAllPoints()
                card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 40, -(ART_HEIGHT + 20))
                card.radio:ClearAllPoints()
                card.radio:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -(ART_HEIGHT + 20))
                card.body:ClearAllPoints()
                card.body:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -(ART_HEIGHT + 28 + card.title:GetStringHeight()))
                card.body:SetWidth(cardWidth - 32)
                tallest = math.max(tallest, ART_HEIGHT + 44 + card.title:GetStringHeight() + card.body:GetStringHeight())
            end
            for _, card in ipairs(self.cards) do card:SetHeight(tallest) end
            return tallest
        end
        row.label = row.cards[1].title
        row.layoutControl, row.binding, row.onChanged = row, key, onChanged
        self:AddRow(row, row.cards[1].title, "cards")
        local meta = { id = BindingId(key), label = table.concat(titles, " / "), page = pageId, tab = tabId,
            section = self.section, y = 0 }
        row.searchMeta = meta
        root:RegisterControl(row, meta)
        local targets = { row }
        for _, card in ipairs(row.cards) do targets[#targets + 1] = card end
        Bind(row, row, targets)
        row:Refresh()
        return row
    end

    -- An advert for a companion addon: a gradient card with the addon's logo, a badge, a headline,
    -- a short pitch, a checklist of features and a call-to-action button. `spec` fields: id (search
    -- id), logo (texture path), logoCoords (optional texcoords), badge, title, body, features (list),
    -- button, onClick, foot, from / to (gradient colors), ring (accent for ring, badge and ticks).
    -- It stands on the page itself, after the sections.
    local PROMO_PAD, PROMO_LOGO, PROMO_GAP, PROMO_RADIUS = 22, 64, 18, 14
    local function PromoText(owner, text, color, role, size)
        local label = W.Text(owner, text, 0, 0, nil, nil, color)
        W.SetFont(label, role, size)
        return label
    end
    function layout:Promo(spec)
        local row = CreateFrame("Frame", nil, parent)
        row:SetWidth(self.width)
        row.spec = spec

        -- With `watermark`, the logo again, large and glowing faintly at the right, like the art of
        -- a banner (for a logo on a dark background: the additive blend drops the dark parts).
        row.watermark = row:CreateTexture(nil, "BORDER")
        row.watermark:SetShown(spec.watermark and true or false)
        row.watermark:SetTexture(spec.logo)
        if spec.logoCoords then row.watermark:SetTexCoord(unpack(spec.logoCoords)) end
        row.watermark:SetBlendMode("ADD")
        row.watermark:SetAlpha(0.16)

        row.logoFrame = CreateFrame("Frame", nil, row)
        row.logoFrame:SetSize(PROMO_LOGO, PROMO_LOGO)
        W.Paint(row.logoFrame, C.drawer, 14, spec.ring)
        row.logo = row.logoFrame:CreateTexture(nil, "ARTWORK")
        row.logo:SetTexture(spec.logo)
        if spec.logoCoords then row.logo:SetTexCoord(unpack(spec.logoCoords)) end
        row.logo:SetPoint("TOPLEFT", 4, -4)
        row.logo:SetPoint("BOTTOMRIGHT", -4, 4)

        row.badge = CreateFrame("Frame", nil, row)
        row.badgeText = PromoText(row.badge, spec.badge or "", C.onAccent, "semibold", 12)
        row.badgeText:ClearAllPoints()
        row.badgeText:SetPoint("CENTER", row.badge, "CENTER", 0, 0)
        row.badgeText:SetWordWrap(false)
        W.Paint(row.badge, spec.ring, 11)

        row.title = PromoText(row, spec.title, C.bright, "semibold", 22)
        row.body = PromoText(row, spec.body, C.navText, "regular", 15)

        row.features = {}
        for _, text in ipairs(spec.features or {}) do
            local feature = {}
            feature.dot = Circle(row, 18, spec.ring, "ARTWORK")
            feature.tick = W.Icon(row, "Check", 11, C.onAccent, "OVERLAY")
            feature.tick:SetPoint("CENTER", feature.dot, "CENTER", 0, 0)
            feature.text = PromoText(row, text, C.text, "medium", 14)
            row.features[#row.features + 1] = feature
        end

        row.button = W.Button(row, spec.button, 180, 36, function()
            root:DismissTransient()
            spec.onClick()
        end, "action")
        row.button.optionsRadius = 10
        -- The button takes the advertised addon's accent instead of this addon's gold.
        local accent = spec.ring
        local function Shade(amount)
            return { math.min(1, accent[1] + amount), math.min(1, accent[2] + amount), math.min(1, accent[3] + amount), 1 }
        end
        row.button.optionsActionFaces = {
            idle = { fill = accent, text = C.onAccent },
            hover = { fill = Shade(0.06), text = C.onAccent },
            down = { fill = Shade(-0.12), text = C.onAccent },
            selected = { fill = Shade(0.06), text = C.onAccent },
        }
        W.PaintAction(row.button, "idle")
        row.foot = W.SetSmall(W.Text(row, spec.foot or "", 0, 0, nil, nil, MUTED))

        -- Lay the card out across `width`; returns its height.
        function row:LayoutPromo(width)
            local textX = PROMO_PAD + PROMO_LOGO + PROMO_GAP
            local textWidth = math.max(160, width - textX - PROMO_PAD)
            self.logoFrame:ClearAllPoints()
            self.logoFrame:SetPoint("TOPLEFT", self, "TOPLEFT", PROMO_PAD, -PROMO_PAD)

            self.badge:SetSize(math.floor(W.TextWidth(self.badgeText) + 22 + 0.5), 22)
            self.badge:ClearAllPoints()
            self.badge:SetPoint("TOPLEFT", self, "TOPLEFT", textX, -PROMO_PAD)
            local y = PROMO_PAD + 22 + 10
            self.title:SetWidth(textWidth)
            self.title:ClearAllPoints()
            self.title:SetPoint("TOPLEFT", self, "TOPLEFT", textX, -y)
            y = y + self.title:GetStringHeight() + 6
            self.body:SetWidth(textWidth)
            self.body:ClearAllPoints()
            self.body:SetPoint("TOPLEFT", self, "TOPLEFT", textX, -y)
            y = math.max(y + self.body:GetStringHeight(), PROMO_PAD + PROMO_LOGO) + 20

            -- Features: two columns when there is room, one otherwise.
            local columns = textWidth >= 440 and 2 or 1
            local columnGap = 18
            local columnWidth = math.floor((textWidth - columnGap * (columns - 1)) / columns)
            local lineTop, lineHeight = y, 0
            for index, feature in ipairs(self.features) do
                local column = (index - 1) % columns
                if column == 0 and index > 1 then
                    lineTop = lineTop + lineHeight + 10
                    lineHeight = 0
                end
                local x = textX + column * (columnWidth + columnGap)
                feature.text:SetWidth(columnWidth - 28)
                local height = math.max(18, feature.text:GetStringHeight())
                feature.dot:ClearAllPoints()
                feature.dot:SetPoint("TOPLEFT", self, "TOPLEFT", x, -lineTop)
                feature.text:ClearAllPoints()
                feature.text:SetPoint("TOPLEFT", self, "TOPLEFT", x + 28, -(lineTop + 1))
                lineHeight = math.max(lineHeight, height)
            end
            if #self.features > 0 then y = lineTop + lineHeight + 22 end

            -- Call to action, with the small print beside it (or under it when narrow).
            local buttonWidth = math.max(170, math.ceil(W.TextWidth(self.button:GetFontString()) + 48))
            self.button:SetSize(buttonWidth, 36)
            self.button:ClearAllPoints()
            self.button:SetPoint("TOPLEFT", self, "TOPLEFT", textX, -y)
            local footWidth = textWidth - buttonWidth - 16
            self.foot:ClearAllPoints()
            if footWidth >= 180 then
                self.foot:SetWidth(footWidth)
                self.foot:SetPoint("LEFT", self.button, "RIGHT", 16, 0)
                y = y + math.max(36, self.foot:GetStringHeight())
            else
                self.foot:SetWidth(textWidth)
                self.foot:SetPoint("TOPLEFT", self, "TOPLEFT", textX, -(y + 36 + 8))
                y = y + 36 + 8 + self.foot:GetStringHeight()
            end
            local height = y + PROMO_PAD

            local art = math.min(height - 24, 180)
            self.watermark:SetSize(art, art)
            self.watermark:ClearAllPoints()
            self.watermark:SetPoint("RIGHT", self, "RIGHT", -18, 0)
            W.PaintGradient(self, spec.from, spec.to, width, PROMO_RADIUS, spec.ring)
            W.Paint(self.badge, spec.ring, 11)
            return height
        end
        function row:Refresh() end

        self:AddRow(row, row.title, "promo")
        local meta = { id = spec.id or "promo", label = spec.title, tip = spec.body, page = pageId, tab = tabId,
            section = self.section, y = 0 }
        root:RegisterControl(row, meta)
        return row
    end

    ---------------------------------------------------------------------------------------------
    -- Placing
    ---------------------------------------------------------------------------------------------

    -- Size a setting row to `width`: the caption and the control on a top line, the description
    -- and any disabled reason across the row under them. `line` is the top line's height where two
    -- rows share a line, so that their captions and descriptions stand level. Returns the row's
    -- height and its own top line's.
    local function PlaceControlRow(row, width, line)
        local caption, control = row.layoutCaption, row.layoutControl
        local description, reason = row.layoutDescription, row.layoutReason
        local kind = control.layoutType
        local inner = width - ROW_LEFT - ROW_RIGHT
        local taken = 40   -- a switch
        if kind == "slider" then
            local track = Clamp(math.floor(width * 0.34), 90, 220)
            control:SetWidth(track)
            taken = track + 8 + VALUE_WIDTH
        elseif kind == "choice" or kind == "input" then
            local field = Clamp(math.floor(width * 0.55), 150, 240)
            control:SetWidth(field)
            taken = field
        elseif kind == "amount" then
            taken = control:GetWidth()
        end
        caption:SetWidth(math.max(1, inner - taken - CAPTION_GAP))
        local own = math.ceil(math.max(CONTROL_HEIGHT, caption:GetStringHeight()))
        line = line or own
        local middle = ROW_PAD + line / 2
        caption:ClearAllPoints()
        caption:SetPoint("LEFT", row, "TOPLEFT", ROW_LEFT, -middle)
        local y = ROW_PAD + line
        if description:IsShown() then
            description:SetWidth(inner)
            description:ClearAllPoints()
            description:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_LEFT, -(y + ROW_GAP))
            y = y + ROW_GAP + description:GetStringHeight()
        end
        if reason and reason:IsShown() then
            reason:SetWidth(inner)
            reason:ClearAllPoints()
            reason:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_LEFT, -(y + ROW_GAP))
            y = y + ROW_GAP + reason:GetStringHeight()
        end
        control:ClearAllPoints()
        if kind == "slider" then
            control:SetPoint("RIGHT", row, "TOPRIGHT", -(ROW_RIGHT + VALUE_WIDTH + 8), -middle)
            control.valueText:ClearAllPoints()
            control.valueText:SetPoint("RIGHT", row, "TOPRIGHT", -ROW_RIGHT, -middle)
            control.valueText:SetWidth(VALUE_WIDTH)
            control:PaintFill(tonumber(control:GetValue()) or 0)
        else
            control:SetPoint("RIGHT", row, "TOPRIGHT", -ROW_RIGHT, -middle)
        end
        if row.layoutMark then
            row.layoutMark:ClearAllPoints()
            row.layoutMark:SetPoint("CENTER", row, "TOPLEFT", ROW_LEFT / 2, -middle)
        end
        return math.ceil(y + ROW_PAD), own
    end

    -- An action row: what the button does on the left, the button on the right. Without a
    -- description the button stands at the left edge instead.
    local function PlaceActionRow(row, width)
        local control, description, reason = row.layoutControl, row.layoutDescription, row.layoutReason
        local inner = width - ROW_LEFT - ROW_RIGHT
        local buttonWidth = math.min(inner, W.FitButton(control, 32, 120))
        control:SetWidth(buttonWidth)
        local textWidth = math.max(1, inner - buttonWidth - CAPTION_GAP)
        local described = description:IsShown()
        local textHeight = 0
        if described then
            description:SetWidth(textWidth)
            textHeight = description:GetStringHeight()
        end
        local reasonHeight = 0
        if reason and reason:IsShown() then
            reason:SetWidth(textWidth)
            reasonHeight = (described and ROW_GAP or 0) + reason:GetStringHeight()
        end
        local block = textHeight + reasonHeight
        local height = math.ceil(math.max(ACTION_HEIGHT, block + ROW_PAD * 2))
        local top = math.floor((height - block) / 2 + 0.5)
        if described then
            description:ClearAllPoints()
            description:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_LEFT, -top)
        end
        if reasonHeight > 0 then
            reason:ClearAllPoints()
            reason:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_LEFT, -(top + block - reason:GetStringHeight()))
        end
        control:ClearAllPoints()
        if block > 0 then
            control:SetPoint("RIGHT", row, "TOPRIGHT", -ROW_RIGHT, -height / 2)
        else
            control:SetPoint("LEFT", row, "TOPLEFT", ROW_LEFT, -height / 2)
        end
        return height
    end

    -- Size any row to `width`; returns the height it needs (a setting row also its top line's).
    -- `attached`: a warning right under the setting it is about.
    local function PlaceRow(row, width, line, attached)
        local kind, caption = row.layoutKind, row.layoutCaption
        if kind == "control" then
            if row.layoutControl.layoutType == "action" then return PlaceActionRow(row, width) end
            return PlaceControlRow(row, width, line)
        elseif kind == "note" then
            caption:SetWidth(math.max(1, width - ROW_LEFT - ROW_RIGHT))
            caption:ClearAllPoints()
            caption:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_LEFT, -10)
            return math.ceil(math.max(16, caption:GetStringHeight()) + 20)
        elseif kind == "warning" then
            local top, inner = attached and 0 or 10, width - WARNING_INSET * 2
            caption:SetWidth(math.max(1, inner - 50))
            local boxHeight = math.ceil(math.max(18, caption:GetStringHeight()) + 22)
            row.box:ClearAllPoints()
            row.box:SetPoint("TOPLEFT", row, "TOPLEFT", WARNING_INSET, -top)
            row.box:SetSize(inner, boxHeight)
            return top + boxHeight + 12
        elseif kind == "cards" then
            local top = ROW_PAD + 2
            local height = row:LayoutCards(width - ROW_LEFT - ROW_RIGHT, ROW_LEFT, top)
            if row.layoutMark then
                row.layoutMark:ClearAllPoints()
                row.layoutMark:SetPoint("CENTER", row, "TOPLEFT", ROW_LEFT / 2, -(top + CARD_TITLE_TOP + 8))
            end
            return top + height + ROW_PAD + 2
        elseif kind == "promo" then
            return row:LayoutPromo(width)
        elseif kind == "empty" then
            caption:SetWidth(math.max(1, width - 32))
            return math.ceil(caption:GetStringHeight() + 60)
        end
        return 0
    end

    -- A setting shares its line with a neighbour unless it is an action or has a warning under it.
    local function Pairable(row, attachedTo)
        return row.layoutKind == "control" and row.layoutControl.layoutType ~= "action" and not attachedTo[row]
    end

    -- The `index`th hairline of a card.
    local function Rule(card, index)
        local rule = card.rules[index]
        if not rule then
            rule = W.Line(card, C.line, "ARTWORK")
            card.rules[index] = rule
        end
        rule:ClearAllPoints()
        rule:Show()
        return rule
    end

    -- Lay a card's visible rows out; returns the card's height.
    local function PlaceCard(card, list, width, attachedTo)
        -- Two settings share a line when the card is wide enough; the last of an odd run keeps to
        -- the left half, and a row with no neighbour at all takes the whole line.
        local pairing = width >= HALVES_MIN
        local lines, index = {}, 1
        while index <= #list do
            local row, other = list[index], list[index + 1]
            local pairable = pairing and Pairable(row, attachedTo)
            if pairable and other and Pairable(other, attachedTo) then
                lines[#lines + 1] = { row, other, halves = true }
                index = index + 2
            else
                local previous = lines[#lines]
                lines[#lines + 1] = { row, halves = pairable and previous and previous.halves or nil }
                index = index + 1
            end
        end
        local y, rules, before = card.titled and CARD_HEADER + 1 or 0, 0, nil
        local half = math.floor(width / 2)
        for number, line in ipairs(lines) do
            local first, second = line[1], line[2]
            local firstWidth = line.halves and half or width
            local target = first.layoutKind == "warning" and first.warningTarget
            local attached = target and attachedTo[target] == first and before == target
            -- Two rows on a line share the taller of their top lines.
            local shared
            if second then
                local _, left = PlaceRow(first, firstWidth)
                local _, right = PlaceRow(second, width - half)
                shared = math.max(left or 0, right or 0)
            end
            local height = (PlaceRow(first, firstWidth, shared, attached))
            if second then height = math.max(height, (PlaceRow(second, width - half, shared))) end
            for column, row in ipairs(line) do
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", card, "TOPLEFT", column == 2 and half or 0, -y)
                row:SetSize(column == 2 and width - half or firstWidth, height)
                row.layoutTop = y
            end
            if number > 1 and not attached then
                rules = rules + 1
                local rule = Rule(card, rules)
                rule:SetHeight(1)
                rule:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -y)
                rule:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -y)
            end
            if second then
                rules = rules + 1
                local rule = Rule(card, rules)
                rule:SetSize(1, math.max(1, height - 18))
                rule:SetPoint("TOPLEFT", card, "TOPLEFT", half, -(y + 9))
            end
            before = not second and first or nil
            y = y + height
        end
        for spare = rules + 1, #card.rules do card.rules[spare]:Hide() end
        if card.titled then
            local reset = W.FitButton(card.reset, 24, 56)
            card.title:SetWidth(math.max(1, width - ROW_LEFT - reset - 24))
        end
        return y + CARD_FOOT
    end

    -- Show each setting's changed mark and each card's Reset as the settings stand. Hidden
    -- settings (a `When` that is false) do not count. Returns how many settings on the page differ
    -- from their defaults, and which rows.
    function layout:UpdateMarks()
        local total, changed = 0, {}
        for _, card in ipairs(self.cards) do
            local count = 0
            for _, row in ipairs(card.rows) do
                local mark = row.layoutMark
                if mark then
                    local differs = (not row.isVisible or row.isVisible()) and row.layoutControl:IsChanged() and true or false
                    mark:SetShown(differs)
                    if differs then
                        count = count + 1
                        changed[row] = true
                    end
                end
            end
            if card.reset then card.reset:SetShown(count > 0) end
            total = total + count
        end
        self.changedCount, self.changedRows = total, changed
        return total, changed
    end

    -- List only the rows in `keep` (row -> true), or everything when nil.
    function layout:SetKeep(keep)
        self.keep = keep
    end

    -- Put every shown setting of a card that differs back to its default, with one refresh.
    function layout:ResetCard(card)
        local list = {}
        for _, row in ipairs(card.rows) do
            if row.layoutMark and (not row.isVisible or row.isVisible()) and row.layoutControl:IsChanged() then
                list[#list + 1] = row.layoutControl
            end
        end
        root:DismissTransient()
        root.holdRefresh = true
        for _, control in ipairs(list) do control:ResetSetting() end
        root.holdRefresh = nil
        if not root.retired then root:Refresh() end
    end

    -- Position every block; returns the page's height. Hidden rows take no space, and a card with
    -- none of its rows showing is hidden. `self.sections` lists the titled cards on show.
    function layout:Reflow()
        self:UpdateMarks()
        local shown, attachedTo = {}, {}
        for _, row in ipairs(self.rows) do
            local visible = not row.isVisible or row.isVisible()
            if visible and self.keep then visible = self.keep[row] and true or false end
            shown[row] = visible
        end
        -- Each shown setting takes the first shown warning about it.
        for _, row in ipairs(self.rows) do
            local target = row.warningTarget
            if target and shown[row] and shown[target] and not attachedTo[target] then attachedTo[target] = row end
        end
        local y, placed, any = PAGE_TOP, false, false
        local sections = {}
        local function Put(block, height, gap)
            if placed then y = y + gap end
            block:ClearAllPoints()
            block:SetPoint("TOPLEFT", parent, "TOPLEFT", self.x, -y)
            block:SetSize(self.width, height)
            local top = y
            y, placed = y + height, true
            return top
        end
        for _, block in ipairs(self.blocks) do
            if block.isCard then
                local list = {}
                for _, row in ipairs(block.rows) do
                    row:SetShown(shown[row])
                    if shown[row] then list[#list + 1] = row end
                end
                block:SetShown(#list > 0)
                if #list > 0 then
                    any = true
                    local top = Put(block, PlaceCard(block, list, self.width, attachedTo), CARD_SPACE)
                    if block.titled then sections[#sections + 1] = { title = block.title:GetText(), top = top } end
                    for _, row in ipairs(list) do
                        local meta = row.layoutControl and row.layoutControl.searchMeta
                        if meta then meta.y = -(top + row.layoutTop) end
                    end
                end
            else
                block:SetShown(shown[block])
                if shown[block] then
                    local top = Put(block, PlaceRow(block, self.width), CARD_SPACE * 2)
                    if block.searchMeta then block.searchMeta.y = -top end
                end
            end
        end
        local nothing = self.keep ~= nil and not any
        empty:SetShown(nothing)
        if nothing then Put(empty, PlaceRow(empty, self.width), CARD_SPACE) end
        self.sections = sections
        parent:SetHeight(math.max(1, y + PAGE_BOTTOM))
        return y + PAGE_BOTTOM
    end

    function layout:Finish()
        if not self.finished then
            self.finished = true
            root.refreshers = root.refreshers or {}
            root.refreshers[#root.refreshers + 1] = function() self:Reflow() end
            -- Resizing the settings window changes the page width: rewrap every row to it.
            -- Reflow only changes the page height, so it cannot retrigger this.
            parent:HookScript("OnSizeChanged", function(_, newWidth)
                local fitted = math.max(200, (newWidth or 0) - PAD_LEFT - PAD_RIGHT)
                if newWidth and newWidth > 0 and math.abs(fitted - self.width) >= 1 then
                    self.width = fitted
                    self:Reflow()
                    if root.LayoutChanged then root:LayoutChanged(self) end
                end
            end)
        end
        return self:Reflow()
    end
    return layout
end
