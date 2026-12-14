-- QITF-owned information panels. These are ordinary Frames, deliberately NOT
-- GameTooltip children; UI skins and item-tooltip refreshes must not own them.
local _, NS = ...
assert(NS.state)
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall)
local NewThemeRefresh = assert(api.NewThemeRefresh)

local function Solid(texture, r, g, b, a)
    if type(texture.SetColorTexture) == "function" then
        texture:SetColorTexture(r, g, b, a)
    elseif type(texture.SetTexture) == "function" then
        texture:SetTexture(r, g, b, a)
    end
end

local function NewPanel(name, width, interactive)
    if type(CreateFrame) ~= "function" or not UIParent then return nil end
    local frame = CreateFrame("Frame", name, UIParent)
    if not frame or type(frame.CreateFontString) ~= "function" then return nil end
    width = width or 320
    frame:SetSize(width, 35)
    frame:SetFrameStrata("TOOLTIP")
    frame:SetFrameLevel(500)
    frame:EnableMouse(interactive == true)
    if type(frame.SetClampedToScreen) == "function" then
        frame:SetClampedToScreen(true)
    end

    local stockTextures = {}
    local backdropOk = false
    if type(frame.SetBackdrop) == "function" then
        backdropOk = pcall(frame.SetBackdrop, frame, {
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 14,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
    end
    if backdropOk then
        if type(frame.SetBackdropColor) == "function" then
            frame:SetBackdropColor(0.04, 0.04, 0.04, 0.97)
        end
        if type(frame.SetBackdropBorderColor) == "function" then
            frame:SetBackdropBorderColor(0.65, 0.55, 0.38, 0.92)
        end
    else
        local texture = frame:CreateTexture(nil, "BACKGROUND")
        texture:SetAllPoints(frame)
        Solid(texture, 0.04, 0.04, 0.04, 0.96)
        stockTextures[#stockTextures + 1] = texture
    end

    -- Both QITF panels use the same aged-gold outline. Keep the turn-in
    -- details bubble thinner than the Shift-pinned parent panel, so the
    -- subordinate box visually belongs to it without competing for focus.
    -- These ARTWORK textures receive no mouse input or tooltip skin hooks.
    do
        local thickness = interactive and 2 or 1
        local function BorderEdge(startPoint, endPoint, x1, y1, x2, y2, horizontal)
            local edge = frame:CreateTexture(nil, "ARTWORK")
            edge:SetPoint(startPoint, frame, startPoint, x1, y1)
            edge:SetPoint(endPoint, frame, endPoint, x2, y2)
            if horizontal then edge:SetHeight(thickness) else edge:SetWidth(thickness) end
            Solid(edge, 0.63, 0.47, 0.26, 0.9)
            stockTextures[#stockTextures + 1] = edge
        end
        BorderEdge("TOPLEFT", "TOPRIGHT", 2, -2, -2, -2, true)
        BorderEdge("BOTTOMLEFT", "BOTTOMRIGHT", 2, 2, -2, 2, true)
        BorderEdge("TOPLEFT", "BOTTOMLEFT", 2, -2, 2, 2, false)
        BorderEdge("TOPRIGHT", "BOTTOMRIGHT", -2, -2, -2, 2, false)
    end

    local panel = { frame = frame, width = width, labels = {}, hitFrames = {} }
    panel.RefreshTheme = NewThemeRefresh(frame, function(visible)
        if backdropOk then
            SafeCall(frame.SetBackdropColor, frame, 0.04, 0.04, 0.04, visible and 0.97 or 0)
            SafeCall(frame.SetBackdropBorderColor, frame, 0.65, 0.55, 0.38, visible and 0.92 or 0)
        end
        for _, texture in ipairs(stockTextures) do
            if visible then texture:Show() else texture:Hide() end
        end
    end)
    function panel:Render(lines, interactiveRows, onEnter, onLeave)
        local widest = self.width - 24
        local offsets = {}
        local native = _G and _G.GameTooltipTextLeft2
        for i, line in ipairs(lines) do
            local label = self.labels[i] or frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            self.labels[i] = label
            if native and native.GetFont and label.SetFont then
                local font, size, flags = SafeCall(native.GetFont, native)
                if font and size then SafeCall(label.SetFont, label, font, size, flags) end
            end
            label:SetWidth(0)
            local offset = 0
            if line.alignPrefix then
                label:SetText(line.alignPrefix .. "M")
                local full = tonumber(SafeCall(label.GetStringWidth, label)) or 0
                label:SetText("M")
                offset = math.max(0, full - (tonumber(SafeCall(label.GetStringWidth, label)) or 0))
            end
            offsets[i] = offset
            label:SetText(line.text or "")
            widest = math.max(widest, offset + (tonumber(SafeCall(label.GetStringWidth, label)) or 0))
        end
        local width = math.max(self.width, widest + 28)
        local screen = UIParent and tonumber(SafeCall(UIParent.GetWidth, UIParent))
        if screen and screen > 48 then width = math.min(width, screen - 32) end
        local y = 12
        frame.qitLines = {}
        for i, line in ipairs(lines) do
            local label = self.labels[i]
            if not label then
                label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                self.labels[i] = label
            end
            label:ClearAllPoints()
            label:SetPoint("TOPLEFT", frame, "TOPLEFT", 12 + offsets[i], -y)
            label:SetWidth(math.max(1, width - 24 - offsets[i]))
            if type(label.SetJustifyH) == "function" then label:SetJustifyH("LEFT") end
            if type(label.SetJustifyV) == "function" then label:SetJustifyV("TOP") end
            if type(label.SetWordWrap) == "function" then label:SetWordWrap(true) end
            if type(label.SetTextColor) == "function" then
                label:SetTextColor(line.r or 1, line.g or 0.82, line.b or 0, 1)
            end
            label:SetText(line.text or "")
            label:Show()
            frame.qitLines[i] = line.text or ""
            local height = tonumber(SafeCall(label.GetStringHeight, label)) or 15
            if height < 15 then height = 15 end
            -- For custom panel text this row's hit box follows the measured
            -- font height rather than guessing GameTooltipTextLeftN indices.
            local row = interactiveRows and interactiveRows[i]
            local hit = self.hitFrames[i]
            if row then
                if not hit then
                    hit = CreateFrame("Frame", nil, frame)
                    hit:EnableMouse(true)
                    self.hitFrames[i] = hit
                end
                hit:ClearAllPoints()
                hit:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -y)
                hit:SetSize(width - 24, height)
                hit:SetScript("OnEnter", function() if onEnter then onEnter(row) end end)
                hit:SetScript("OnLeave", function() if onLeave then onLeave(row) end end)
                hit:Show()
            elseif hit then
                hit:Hide()
            end
            y = y + height + 2
        end
        for i = #lines + 1, #self.labels do
            self.labels[i]:Hide()
            if self.hitFrames[i] then self.hitFrames[i]:Hide() end
        end
        frame:SetSize(width, y + 11)
    end
    frame:Hide()
    return panel
end

api.NewInfoPanel = NewPanel
