-- Property-based checks of the EXISTING recommendation hierarchy.
-- This only tests decisions; it never performs any inventory action.
local seed=tonumber(os.getenv("QIT_STRESS_SEED")) or 20261128
math.randomseed(seed + 17)
local completed, repeatable={}, {}
local function safe(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return a,b,c,d end
end
C_QuestLog={
    IsRepeatableQuest=function(id) return repeatable[id]==true end,
    IsQuestReplayable=function(id) return repeatable[id]==true end,
}
QuestDB={specialFlags=function(id) return repeatable[id] and 1 or 0 end}
local ns={
    state={DB={quests={},items={}},itemQuestIndex={}},
    constants={REQUIRED_DB_CONTRACT=4},
    api={
        Print=function() end, SafeCall=safe, Now=function()return "now" end,
        QuestTitle=function(id) return "Quest "..id end,
        IsQuestCompleted=function(id) return completed[id]==true end,
        IsTrivialQuest=function() return false end,
        IsRepeatableQuest=function(q) return q and q.repeatable==true end,
    },
}
ns.LibQuestieDB={Quest=QuestDB}
assert(loadfile("QuestItemTracker/Core/QuestData.lua"))("QuestItemTracker",ns)
local assess=assert(ns.api.AssessItemRetention)
local sources={"database objective","database quest starter","database event item reference",
    "database quest reward","database source item","database provided item","database spell item"}
local function normal(source)
    return source~="database event item reference" and source~="database quest reward"
end
local assertions=0
local function expect(got,want,reason,case)
    assert(got==want,"retention case "..case..": "..reason
        ..", wanted "..want..", received "..tostring(got))
    assertions=assertions+1
end

-- Exact reference cases: completed normal use may be deleted; adding a
-- single future, repeatable, active or uncertain use changes that decision.
local q=1
ns.state.DB.quests={[q]={status="completed"}}
completed={[q]=true}
repeatable={}
local original={[q]={sources={["database objective"]=true}}}
local kind=select(3,assess(original,{}))
expect(kind,"delete","completed known objective",0)
local future={[q]=original[q],[2]={sources={["database objective"]=true}}}
ns.state.DB.quests[2]={status="abandoned"}
expect(select(3,assess(future,{})),"keep","future use overrides deletion",0)
completed[2]=true
repeatable[2]=true
expect(select(3,assess(future,{})),"keep","completed repeatable overrides deletion",0)
repeatable[2]=nil
local event={[q]=original[q],[3]={sources={["database event item reference"]=true}}}
expect(select(3,assess(event,{})),"review","uncertain event overrides deletion",0)
local active={[q]=original[q],[4]={sources={["database source item"]=true}}}
expect(select(3,assess(active,{[4]={questID=4}})),"needed",
    "active requirement overrides all completed status",0)

-- Broad randomized mixes: an active normal use must ALWAYS dominate other
-- relations, and a completed item cannot become safe when future use is added.
for iteration=1,1250 do
    completed,repeatable={},{}
    ns.state.DB.quests={}
    local matches,activeMap={},{}
    local hasActiveUse,hasRepeatableUse=false,false
    for i=1,5 do
        local id=iteration*10+i
        local source=sources[math.random(#sources)]
        local done=math.random(1,3)==1
        local isRepeat=math.random(1,7)==1
        local isActive=math.random(1,4)==1
        completed[id]=done
        repeatable[id]=isRepeat
        ns.state.DB.quests[id]={status=isActive and "active"
            or (done and "completed" or "abandoned")}
        matches[id]={sources={[source]=true}}
        if isActive then activeMap[id]={questID=id,repeatable=isRepeat} end
        if normal(source) then
            if isActive and source~="database quest starter" then
                hasActiveUse=true
            end
            if isRepeat then hasRepeatableUse=true end
        end
    end
    local ok,_,_,decision=pcall(assess,matches,activeMap)
    assert(ok,"assess crashed on case "..iteration)
    if hasActiveUse then expect(decision,"needed","active objective priority",iteration)
    elseif hasRepeatableUse then expect(decision,"keep","repeatable preservation",iteration) end

    -- Add an independent confirmed active use: no previous item history or
    -- event/reference should cancel the NEEDED decision.
    local extra=iteration*10+6
    matches[extra]={sources={["database objective"]=true}}
    activeMap[extra]={questID=extra}
    ns.state.DB.quests[extra]={status="active"}
    expect(select(3,assess(matches,activeMap)),"needed","adding active use",iteration)
    matches[extra]=nil
    activeMap[extra]=nil
    ns.state.DB.quests[extra]=nil

    -- For any scenario currently marked safe, adding a future known use
    -- MUST prevent the safe-to-delete claim.
    if decision=="delete" then
        matches[extra]={sources={["database objective"]=true}}
        completed[extra]=false
        ns.state.DB.quests[extra]={status="abandoned"}
        expect(select(3,assess(matches,activeMap)),"keep","adding future use",iteration)
    end
end
print("RETENTION STRESS PASS: "..assertions
    .." invariants (seed "..seed..")")
