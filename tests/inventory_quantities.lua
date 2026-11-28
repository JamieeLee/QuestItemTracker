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
-- A missing stackCount is unknown, never silently one item.
contents[0][1].count=7
local fullInfo=C_Container.GetContainerItemInfo
C_Container.GetContainerItemInfo=function(b,slot)
 if b==0 and slot==1 then return nil end
 return fullInfo(b,slot)
end
carried,bank=count(4894)
assert(carried==nil,'incomplete stack metadata must not guess a carried quantity')
-- Prefer the client-provided inventory total when available, excluding bank.
_G.C_Item={GetItemCount=function(id,includeBank)
 assert(id==4894 and includeBank==false,'fallback must exclude bank')
 return 7
end}
carried,bank=count(4894)
assert(carried==7,'native item-count fallback must recover a verified carried total')
_G.C_Item=nil
_G.C_Container=nil
carried,bank,known=count(4894)
assert(carried==nil and known==false,
 'missing container API must not pretend an unknown carried count is zero')
print('INVENTORY QUANTITIES TESTS PASSED')
