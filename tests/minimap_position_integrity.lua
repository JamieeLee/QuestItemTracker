-- Regression: malicious/corrupted saved minimap offsets never produce NaN frame positions.
local settings={minimapX=math.huge,minimapY=math.huge}
local ns={state={DB={settings=settings}},api={SafeCall=function(fn,...)
  if type(fn)~='function' then return nil end
  local ok,a,b,c=pcall(fn,...);if ok then return a,b,c end
 end,ToggleOptionsPanel=function()end}}
local button
local function Frame()
 local f={scripts={}}
 function f:SetSize()end
 function f:SetFrameStrata()end
 function f:RegisterForClicks()end
 function f:RegisterForDrag()end
 function f:SetMovable()end
 function f:CreateTexture() return Frame() end
 function f:SetPoint(...) self.point={...} end
 function f:SetTexture()end
 function f:SetScript(k,v)self.scripts[k]=v end
 function f:ClearAllPoints()end
 return f
end
CreateFrame=function()button=Frame();return button end
Minimap={GetWidth=function()return 140 end,GetHeight=function()return 140 end}
assert(loadfile('QuestItemTracker/UI/Minimap.lua'))('QuestItemTracker',ns)
ns.api.CreateMinimapButton()
assert(button and button.point,'button position not set')
local x,y=button.point[4],button.point[5]
assert(x==x and y==y and math.abs(x)<1000 and math.abs(y)<1000 and (x*x+y*y)>4000,
  'invalid saved offset poisoned minimap: '..tostring(x)..','..tostring(y))
print('PASS: malformed minimap offsets fall back to a finite rim position')
