-- QITF Reload UI button: available on stock UI, disabled under EllesmereUI.
local allFrames = {}
local function mkframe()
  local f = {scripts={}, enabled=true, shown=false}
  function f:SetScript(evt, fn) self.scripts[evt]=fn end
  function f:SetSize(...) end
  function f:SetHeight(...) end
  function f:SetWidth(...) end
  function f:SetPoint(...) end
  function f:ClearAllPoints() end
  function f:SetAllPoints(...) end
  function f:SetColorTexture(...) end
  function f:SetTexture(...) end
  function f:SetVertexColor(...) end
  function f:SetText(text) self.text = text end
  function f:SetTextColor(...) end
  function f:SetChecked(v) self.checked=v end
  function f:GetChecked() return self.checked end
  function f:Enable() self.enabled=true end
  function f:Disable() self.enabled=false end
  function f:SetHitRectInsets(...) end
  function f:SetFrameStrata(...) end
  function f:EnableMouse(...) end
  function f:SetMovable(...) end
  function f:SetClampedToScreen(...) end
  function f:RegisterForDrag(...) end
  function f:SetEffectiveScale(...) end
  function f:GetEffectiveScale() return 1 end
  function f:GetCenter() return 300,300 end
  function f:StartMoving() end
  function f:StopMovingOrSizing() end
  function f:Hide() self.shown=false end
  function f:Show() self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
  function f:IsShown() return self.shown end
  function f:CreateTexture() return mkframe() end
  function f:CreateFontString() return mkframe() end
  allFrames[#allFrames+1]=f
  return f
end
UIParent=mkframe()
function CreateFrame() return mkframe() end
local calls=0
function ReloadUI() calls=calls+1 end
local NS={state={DB={settings={}}},api={}}
local api=NS.api
api.Print=function() end
api.SafeCall=function(fn, ...) if type(fn)=="function" then return fn(...) end end
api.AddonVersion=function() return "0.8-beta.10" end
api.QuestieDBReady=function() return true end
api.GetItemIDFromLink=function() return nil end
assert(loadfile('QuestItemTracker/Core/Settings.lua'))('QuestItemTracker',NS)
assert(loadfile('QuestItemTracker/UI/Theme.lua'))('QuestItemTracker',NS)
assert(loadfile('QuestItemTracker/UI/Options.lua'))('QuestItemTracker',NS)
api.ToggleOptionsPanel()
local reload
for _,frame in ipairs(allFrames) do if frame.text=="Reload UI" then reload=frame; break end end
assert(reload, 'Reload button missing')
assert(reload.enabled, 'Stock UI should have enabled reload button')
for _,frame in ipairs(allFrames) do
  assert(frame.text~='Changes apply on next hover',
    'normal settings footer should not explain when changes apply')
end
reload.scripts.OnClick(reload)
assert(calls==1,'ReloadUI not invoked with stock UI')
_G.EllesmereUI={SpellIDOn=function() end}
api.ToggleOptionsPanel(); api.ToggleOptionsPanel()
assert(not reload.enabled,'EllesmereUI should grey out reload button')
local hint
for _,frame in ipairs(allFrames) do
  if frame.text=='Reload via EllesmereUI' then hint=frame; break end
end
assert(hint,'EllesmereUI handoff should keep its reload hint')
reload.scripts.OnClick(reload) -- Guard even if manually invoked
assert(calls==1,'Reload must not trigger through disabled control')
_G.EllesmereUI=nil
api.ToggleOptionsPanel(); api.ToggleOptionsPanel()
assert(reload.enabled,'Reload button must recover after external UI unload')
assert(hint.text=='','normal settings footer should clear the delegated reload hint')
reload.scripts.OnClick(reload)
assert(calls==2,'ReloadUI must be usable after external UI unload')
print('PASS: reload UI control and external UI handoff')
