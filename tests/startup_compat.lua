-- Regression: unsupported bank events and invalid bank cache must not block startup.
local root='QuestItemTracker/'
local unsupported={BAG_UPDATE_DELAYED=true, PLAYERBANKBAGSLOTS_CHANGED=true, PLAYERBANKSLOTS_CHANGED=true, BANKFRAME_CLOSED=true}
local registered={}
local bootframe=nil
local function makeFrame()
 local f={registered={}}
 function f:RegisterEvent(evt)
   if unsupported[evt] then error('Attempt to register unknown event '..evt) end
   self.registered[evt]=true
   registered[evt]=true
 end
 function f:SetScript(k,fn) self[k]=fn end
 return f
end
CreateFrame=function() local f=makeFrame(); bootframe=f; return f end
SlashCmdList = {}
local ns={}
local files={}
for l in io.lines(root..'QuestItemTracker.toc') do
 if l:match('%.lua$') then files[#files+1]=l end
end
local seen = {}
local failCharacter = true
for _,f in ipairs(files) do
 -- A broken bank snapshot must never prevent core login from completing.
 if f == 'QuestItemTracker.lua' then
   for _,name in ipairs({'InitializeCharacterData','SyncQuestHistory','InstallTooltipHook','StartPinController','CreateMinimapButton','RestoreBankSnapshot','BuildQuestItemIndex'}) do
     ns.api[name] = function()
       seen[name] = (seen[name] or 0) + 1
       if name == 'InitializeCharacterData' and failCharacter then error('simulated character failure') end
       if name == 'RestoreBankSnapshot' then error('simulated corrupted snapshot') end
     end
   end
   ns.api.QuestieDBReady = function() return false end
 end
 local loader,syntaxerr=loadfile(root..f)
 assert(loader,syntaxerr)
 local ok,err=pcall(loader,'QuestItemTracker',ns)
 if not ok then error('Load failed in '..f..': '..tostring(err)) end
end
assert(registered.PLAYER_LOGIN, 'QITF startup never registered PLAYER_LOGIN')
assert(registered.ADDON_LOADED, 'QITF startup never registered ADDON_LOADED')
assert(ns.api.ScanOpenBank and ns.api.CountItemInventory, 'Bank cache functions did not load')
assert(type(bootframe.OnEvent)=='function','Main event handler absent')
print('PASS: TOC loads with optional bank events rejected')
bootframe.OnEvent(bootframe, 'PLAYER_LOGIN')
assert(seen.InitializeCharacterData==1, 'character initialization not attempted')
assert(not seen.CreateMinimapButton and not seen.InstallTooltipHook and not seen.StartPinController
    and not seen.SyncQuestHistory and not seen.RestoreBankSnapshot,
    'failed character initialization must not proceed with unscoped data')
failCharacter = false
bootframe.OnEvent(bootframe, 'PLAYER_LOGIN')
assert(seen.CreateMinimapButton==1, 'minimap creation blocked by bank-cache failure')
assert(seen.InstallTooltipHook==1, 'tooltip initialization blocked by bank-cache failure')
assert(seen.RestoreBankSnapshot==1, 'bank cache restore not attempted')
print('PASS: startup continued despite bank cache failure')
