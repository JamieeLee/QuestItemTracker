-- QITF v0.8 regression: a closed bank is unknown, not empty.
_G.C_Item=nil
_G.GetItemInfo=function()return nil end
local bankOpen=false
_G.BankFrame={IsShown=function()return bankOpen end}
_G.NUM_BAG_SLOTS=4
_G.NUM_BANKBAGSLOTS=7
_G.BANK_CONTAINER=-1
local contents={[0]={{id=4894,count=3},{id=12,count=9}},[-1]={{id=4894,count=2}}}
_G.C_Container={
 GetContainerNumSlots=function(b)return contents[b] and #contents[b] or 0 end,
 GetContainerItemID=function(b,slot)return contents[b] and contents[b][slot] and contents[b][slot].id end,
 GetContainerItemInfo=function(b,slot)
  local item=contents[b] and contents[b][slot]
  return item and {stackCount=item.count}
 end,
}
local namespace={state={DB={activeCharacterKey='Realm::QA'},CHARACTER_DATA={}},api={SafeCall=function(fn,...)
 if type(fn)~='function' then return nil end
 local ok,a,b,c=pcall(fn,...)
 if ok then return a,b,c end
end}}
assert(loadfile("QuestItemTracker/Core/Inventory.lua"))("QuestItemTracker",namespace)
local count=namespace.api.CountItemInventory
local carried,bank,known=count(4894)
assert(carried==3 and bank==0 and known==false,
 'closed bank must report contents as unknown')
bankOpen=true
carried,bank,known=count(4894)
assert(carried==3 and bank==2 and known==true,
 'open bank must separately return carried and banked stacks')
contents[0][1].count=1
carried,bank,known=count(4894)
assert(carried==1 and bank==2 and known==true,
 'carried count must update independently from the bank')
-- Unknown stack amounts must be marked unknown, even with a valid item ID.
local partial,reliable
for _,invalid in ipairs({0,-1,1.5,math.huge}) do
 contents[0][1].count=invalid
 partial,_,_,_,_,reliable=count(4894)
 assert(partial==0 and not reliable,
  'invalid stack metadata became a known quantity: '..tostring(invalid))
end
contents[0][1].count=nil
partial,_,_,_,_,reliable=count(4894)
assert(partial==0 and not reliable,'missing stack metadata was assumed one')
contents[0][1].count=7
partial,_,_,_,_,reliable=count(4894)
assert(partial==7 and reliable,'stack count did not recover after valid metadata')
local originalSlots=C_Container.GetContainerNumSlots
C_Container.GetContainerNumSlots=function(bag)
 if bag==2 then return nil end
 return originalSlots(bag)
end
partial,_,_,_,_,reliable=count(4894)
assert(not reliable,'unknown inventory bag availability must not claim complete totals')
C_Container.GetContainerNumSlots=originalSlots
partial,_,_,_,_,reliable=count(4894)
assert(partial==7 and reliable,'normal inventory scan did not recover')
-- Reject outrageous or nonfinite slot counts without attempting a huge loop.
for _,invalid in ipairs({math.huge,1000000000,-1,1.5}) do
 C_Container.GetContainerNumSlots=function(bag)
  if bag==2 then return invalid end
  return originalSlots(bag)
 end
 partial,_,_,_,_,reliable=count(4894)
 assert(not reliable,'invalid container slot count accepted: '..tostring(invalid))
end
C_Container.GetContainerNumSlots=originalSlots
local oldIDs=C_Container.GetContainerItemID
C_Container.GetContainerItemID=function(bag,slot)
 if bag==0 and slot==2 then error('transient item-slot API failure') end
 return oldIDs(bag,slot)
end
partial,_,_,_,_,reliable=count(4894)
assert(not reliable,'failed item-slot read treated as empty')
C_Container.GetContainerItemID=function(bag,slot)
 if bag==0 and slot==2 then return math.huge end
 return oldIDs(bag,slot)
end
partial,_,_,_,_,reliable=count(4894)
assert(not reliable,'invalid slot item ID treated as empty')
C_Container.GetContainerItemID=oldIDs
partial,_,_,_,_,reliable=count(4894)
assert(partial==7 and reliable,'item-slot read did not recover')
_G.C_Container=nil
carried,bank,known,_,_,reliable=count(4894)
assert(carried==0 and bank==0 and not known and not reliable,
 'missing container API must not report known quantities')
print('INVENTORY QUANTITIES TESTS PASSED')
