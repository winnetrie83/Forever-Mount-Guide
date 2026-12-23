local _, NS = ...
local db, win, scan, render, toggle, panel, switch, mount, content, scroll, preview, fallback, progress, viewButton, right, left
local function L(key,english) return type(_G[key])=="string" and _G[key]~="" and not _G[key]:find("%%") and _G[key] or english end
local entries, visible, rows = {}, {}, {}
local selected, offset = nil,0
local filters, checks, menu, filterButton, track, thumb = {}, {}
local function accepted(e)
    if filters[e.state]==false or filters[e.cat]==false then return false end
    if filters.fav and not db.saved[e.id] then return false end
    return (filters.Alliance~=false and e.team~="Horde") or
           (filters.Horde~=false and e.team~="Alliance")
end
local states={L("ALL","All"),L("NOT_COLLECTED","Not Collected"),L("COLLECTED","Collected"),"Unknown","Favorites"}
local types={"All Sources","Vendor","PvP","Reputation","Drop","Class","Legacy","Bundle","Unconfirmed","Journal"}

local info,query,heading,detail,star,portrait,summary,range,model
local gold="|cffffcf70"
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l=pcall(fn,...)
    if ok then return a,b,c,d,e,f,g,h,i,j,k,l end
end
local extra,listed={},{}
local showHidden=true
local function validMount(id,name,spell,hidden,owned,returned)
    return type(name)=="string" and name:find("%S") and type(spell)=="number" and spell>0
        and (not returned or returned==id)
end
local QUESTION=134400
local failures={}
local function applyArt(e)
    local mode=db and db.previewFallback and db.previewFallback[e.id]
    local known=e.id>=3120 and e.id<=3124 and (not GetBuildInfo or GetBuildInfo()=="1.60.1")
    e.rawIcon,e.rawDisplay=e.icon,e.display
    e.placeholder=failures[e.id] or mode==true or (mode==nil and known)
        or not e.display or e.display<=0 or e.icon==QUESTION or e.icon==""
    if e.placeholder then e.icon=QUESTION e.display=nil end
end
local function failed(id)
    if failures[id] then return end
    failures[id]=true
    C_Timer.After(0,function()
        if win and win:IsVisible() then scan() end
    end)
end
local function setIcon(tex,e)
    local ok,result=pcall(tex.SetTexture,tex,e.icon)
    if not ok or result==false then
        tex:SetTexture(QUESTION)
        if not e.placeholder then failed(e.id) end
    end
end
local function restriction(locked,faction,guide)
    if locked==true and faction==0 then return "Horde","Horde only" end
    if locked==true and faction==1 then return "Alliance","Alliance only" end
    if locked==false then return "Both","No faction lock" end
    if guide=="Alliance" or guide=="Horde" then return guide,guide.." (guide)" end
    return "Unknown","Faction unknown"
end
local function read()
    local api=C_MountJournal or {}
    local ids=call(api.GetMountIDs) or {}
    if type(ids)~="table" then ids={} end
    local seen,handled={},{}
    local suppressed,invalid,repeated=0,0,0
    listed={}
    entries={}
    local count,missing,unknown=0,0,0
    local function add(id,g)
        if type(id)~="number" or id<=0 then invalid=invalid+1 return end
        if handled[id] then return end
        handled[id]=true
        local name,spell,icon,_,usable,sourceType,_,locked,faction,hidden,owned,returned=call(api.GetMountInfoByID,id)
        if type(name)~="string" then name=nil end
        if not g and not validMount(id,name,spell,hidden,owned,returned) then invalid=invalid+1 return end
        local restricted=not g and hidden and owned~=true
        if restricted then
            suppressed=suppressed+1
            if not showHidden then return end
        end
        if type(icon)~="string" and (type(icon)~="number" or icon<=0) then icon=nil end
        if g and spell and spell~=g[2] then name,owned,icon=nil,nil,nil end
        local display,description,src=call(api.GetMountInfoExtraByID,id)
        if type(src)~="string" then src=nil end
        if type(display)~="number" then display=nil end
        if not name or name=="" then
            owned,src,display,description,locked,faction,hidden,usable,sourceType=nil,nil,nil,nil,nil,nil,nil,nil,nil
        end
        if type(description)~="string" then description="" end
        if type(sourceType)~="number" then sourceType=nil end
        local state=owned==true and 3 or owned==false and 2 or 4
        if state==3 then count=count+1 elseif state==2 then missing=missing+1 else unknown=unknown+1 end
        if g and spell and spell~=g[2] then spell=g[2] end
        local team,factionText=restriction(locked,faction,g and g[5])
        local e={id=id,name=(name and name~="" and name) or g[3],spell=spell or (g and g[2]),
            cat=g and g[4] or "Journal",team=team,level=g and g[6] or 0,note=g and g[7] or "",
            src=src or "",display=display,icon=icon or QUESTION,state=state,
            factionText=factionText,description=description,hidden=hidden==true,
            usable=usable,sourceType=sourceType}
        applyArt(e)
        if restricted then
            e.cat="Unconfirmed"
            e.note="Availability is unconfirmed."
        end
        e.search=string.lower(table.concat({e.name,g and g[3] or "",e.cat,team,e.factionText,e.description,e.hidden and "hidden" or "",e.note,e.src,tostring(id),tostring(e.spell or "")}," "))
        if not g and not e.src:find("%S") then e.search=e.search.." nosource" end
        entries[#entries+1]=e
        seen[id]=true
    end
    for _,g in ipairs(NS.guide) do add(g[1],g) end
    local journal,overlap={},0
    for _,id in ipairs(ids) do
        if journal[id] then repeated=repeated+1
        else
            journal[id]=true
            if seen[id] then overlap=overlap+1 end
            add(id)
        end
    end
    for id in pairs(handled) do listed[id]=true end
    for id in pairs(extra) do add(id) end
    local names={}
    for _,e in ipairs(entries) do names[e.name]=(names[e.name] or 0)+1 end
    for _,e in ipairs(entries) do e.duplicate=names[e.name]>1 end
    table.sort(entries,function(a,b)
        if a.state~=b.state then return (a.state==3 and 1 or a.state)<(b.state==3 and 1 or b.state) end
        if a.name==b.name then return a.id<b.id end
        return a.name<b.name
    end)
    summary:SetText(("%s  %d / %d  (%d%%)"):format(states[3],count,#entries,math.floor(100*count/math.max(1,#entries)+.5)))
    progress:SetWidth(math.max(.01,300*count/math.max(1,#entries)))
    NS.breakdown=("built-in %d, overlap %d, duplicates %d, invalid %d, hidden extras %d (%s)"):format(#NS.guide,overlap,repeated,invalid,suppressed,showHidden and "shown" or "excluded")
    NS.stats=("IDs %d / guide %d / collected %d / missing %d / unknown %d"):format(#ids,#entries,count,missing,unknown)
end
local function label(parent,x,y,w,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    f:SetPoint("TOPLEFT",x,-y)
    f:SetWidth(w)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    return f
end
local function button(p,x,y,w,t,fn)
    local b=CreateFrame("Button",nil,p,"UIPanelButtonTemplate")
    b:SetSize(w,24)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetText(t)
    b:SetScript("OnClick",fn)
    return b
end
local function box(p,x,y,w,h,r,g,b)
    local t=p:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetColorTexture(r,g,b,1)
    return t
end
local function combat() return InCombatLockdown and InCombatLockdown() end
-- Hide only the underlying 3D widgets. An opaque texture alone does not
-- isolate two overlapping models in clients with a shared depth buffer.
local suppressed={}
local nativeButton
local function restoreModels()
    for f in pairs(suppressed) do
        if not (combat() and call(f.IsProtected,f)) then
            suppressed[f]=nil
            call(f.Show,f)
        end
    end
end
local function suppress(f,depth)
    if not f or f==win or depth>6 or (combat() and call(f.IsProtected,f)) then return end
    local kind=call(f.GetObjectType,f)
    if kind=="ModelScene" or kind=="PlayerModel" or kind=="Model" or kind=="DressUpModel" then
        if f:IsShown() and pcall(f.Hide,f) then suppressed[f]=true end
    elseif f.GetChildren then
        for _,child in ipairs({f:GetChildren()}) do suppress(child,depth+1) end
    end
end
local function nativeControls(active)
    if active and not fallback and panel and not nativeButton then
        local b=panel.MountButton or _G.MountJournalMountButton
        if type(b)=="table" and b.IsShown and b:IsShown() and not combat() and not call(b.IsProtected,b) then
            if pcall(b.Hide,b) then nativeButton=b end
        end
    elseif not active and nativeButton and not combat() then
        call(nativeButton.Show,nativeButton)
        nativeButton=nil
    end
end
local function updateLayers()
    if panel and win:IsVisible() and preview:IsShown() then suppress(panel,0)
    else restoreModels() end
end
local function useNative(e)
    if fallback or not panel or not e or e.state~=3 or combat() or not MountJournal_SelectByMountID then return false end
    local display=panel.MountDisplay
    local name=(display and (display.Name or display.name)) or _G.MountJournalMountDisplayName
    if type(name)~="table" or not name.GetText then return false end
    if name:GetText()~=e.name then call(MountJournal_SelectByMountID,e.id) end
    return name:GetText()==e.name
end
-- Camera state belongs to this preview only. Never change Blizzard's camera.
local cam,bar,zoomText={},nil,nil
local function clamp(v,limit) return math.max(-limit,math.min(limit,v)) end
local function applyCamera()
    if not cam.id then return end
    local ratio=cam.fit/cam.zoom
    if cam.distance then
        call(model.SetCameraDistance,model,cam.distance*ratio)
    elseif cam.ready then
        call(model.SetModelScale,model,cam.scale/ratio)
    end
    call(model.SetFacing,model,cam.angle)
    call(model.SetPitch,model,cam.pitch)
    call(model.SetViewTranslation,model,cam.x,cam.y)
    zoomText:SetText(("%d%%"):format(math.floor(cam.zoom*100+.5)))
end
local function resetView()
    cam.zoom,cam.angle,cam.pitch,cam.x,cam.y,cam.drag=1,.65,0,0,0,nil
    applyCamera()
end
local function calibrate()
    if not cam.id or cam.ready or cam.busy then return end
    cam.busy=true
    cam.scale=call(model.GetModelScale,model) or 1
    if model.SetCameraDistance and model.MakeCurrentCameraCustom then
        call(model.MakeCurrentCameraCustom,model)
        local d=call(model.GetCameraDistance,model)
        if type(d)=="number" and d>.01 and d<10000 then cam.distance=d end
    end
    cam.busy=false
    cam.ready=true
    applyCamera()
end
local function loadPreview(e)
    model:Show()
    if cam.id==e.id and cam.display==e.display then applyCamera() return end
    local previous=cam.distance
    cam={}
    if previous then call(model.SetCameraDistance,model,previous) end
    if model.ClearModel then model:ClearModel() end
    call(model.SetViewTranslation,model,0,0)
    call(model.SetModelScale,model,1)
    cam={id=e.id,display=e.display,fit=e.id==3130 and 1.65 or 1}
    resetView()
    local current=cam
    local ok,result=pcall(model.SetDisplayInfo,model,e.display)
    if not ok or result==false then failed(e.id) return end
    if type(model.GetModelFileID)=="function" then
        C_Timer.After(5,function()
            if current~=cam or selected~=e.id or not win:IsVisible() then return end
            local success,file=pcall(model.GetModelFileID,model)
            if success and (file==nil or file==0) then failed(e.id) end
        end)
    end
    -- Cached models can be ready synchronously, others signal OnModelLoaded.
    if C_Timer and C_Timer.After then
        C_Timer.After(.15,function()
            if current==cam and not cam.ready and call(model.GetModelFileID,model) then calibrate() end
        end)
        C_Timer.After(1,function() if current==cam then calibrate() end end)
    end
end
local function layoutPreview()
    local full=not right:IsShown()
    preview:SetHeight(full and 600 or 420)
    if model then model:SetHeight(full and 504 or 324) end
    viewButton:SetText(full and "Show Info" or "Full View")
    if cam.id then cam.y=clamp(cam.y,full and 225 or 145) applyCamera() end
end
local function bindControls(m)
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m:SetScript("OnMouseWheel",function(_,d)
        if not cam.id then return end
        cam.zoom=math.max(.35,math.min(3.5,cam.zoom*1.12^d))
        applyCamera()
    end)
    local function stop(self) cam.drag=nil self:SetScript("OnUpdate",nil) end
    m:SetScript("OnMouseDown",function(self,key)
        if not cam.id then return end
        if key=="MiddleButton" then stop(self) resetView() return end
        if key~="LeftButton" and key~="RightButton" then return end
        cam.drag=key
        local x,y=GetCursorPosition()
        local a,p,u,v=cam.angle,cam.pitch,cam.x,cam.y
        self:SetScript("OnUpdate",function(me)
            if not cam.drag or not IsMouseButtonDown(cam.drag) then stop(me) return end
            local mx,my=GetCursorPosition()
            local scale=me:GetEffectiveScale()
            local dx,dy=(mx-x)/scale,(my-y)/scale
            if cam.drag=="LeftButton" then
                cam.angle=a+dx*.013
                cam.pitch=(p-dy*.013+math.pi)%(2*math.pi)-math.pi
            else
                cam.x=clamp(u+dx,210)
                cam.y=clamp(v+dy,right:IsShown() and 145 or 225)
            end
            applyCamera()
        end)
    end)
    m:SetScript("OnMouseUp",stop)
    m:SetScript("OnHide",stop)
    call(m.SetScript,m,"OnModelLoaded",function()
        if not cam.id or cam.busy then return end
        if cam.ready then applyCamera() else calibrate() end
    end)
end
local function journalDetails(e)
    local lines={}
    if e.hidden then lines[#lines+1]="Hidden by WoW for this character." end
    if e.note~="" then lines[#lines+1]=e.note end
    if e.src:find("%S") then lines[#lines+1]=gold.."Mount Journal|r\n"..e.src
    elseif e.note=="" then lines[#lines+1]="No source listed in the Mount Journal." end
    if e.state==3 then
        local usable,why=call(C_MountJournal and C_MountJournal.GetMountUsabilityByID,e.id,true)
        if type(usable)~="boolean" then usable=e.usable end
        if usable==true then lines[#lines+1]="Usable now."
        elseif usable==false then
            lines[#lines+1]="Currently unusable."..(type(why)=="string" and (" "..why) or "")
        end
    elseif e.state==4 then lines[#lines+1]="Collection status unavailable." end
    lines[#lines+1]="Mount ID "..e.id..(e.spell and ("  •  Spell ID "..tostring(e.spell)) or "")
    if e.description:find("%S") and e.description~=e.src then lines[#lines+1]=e.description end
    return table.concat(lines,"\n")
end
local function showEntry(e)
    selected=e and e.id
    mount:SetEnabled(e~=nil and e.state==3 and not combat())
    star:SetShown(e~=nil)
    local custom=e and model and e.display and e.display>0
    if not custom then restoreModels() end
    local native=not custom and e and not e.placeholder and useNative(e)
    NS.question:SetShown(e~=nil and not custom and not native)
    if not custom or cam.id~=e.id then right:Show() end
    preview:SetShown(not native)
    bar:SetShown(custom or false)
    viewButton:SetShown(custom or native or false)
    if not custom then
        cam={}
        if model then model:Hide() end
    end
    layoutPreview()
    updateLayers()
    portrait:SetShown(e~=nil)
    heading:SetText(e and e.name or "No matching mounts")
    detail:SetText("")
    info:SetText("")
    if e then
        setIcon(portrait,e)
        star:SetText(db.saved[e.id] and "Remove Favorite" or "Add Favorite")
        info:SetText(states[e.state].."  •  "..e.cat.."  •  "..e.factionText..(e.level>0 and "  •  Level "..e.level or ""))
        detail:SetText(journalDetails(e))
        if custom then loadPreview(e) end
    end
    content:SetHeight(math.max(94,detail:GetStringHeight()+8))
    scroll:SetVerticalScroll(0)
end
local function draw()
    local limit=math.max(0,#visible-#rows)
    offset=math.max(0,math.min(offset,limit))
    track:SetShown(limit>0)
    local height=math.max(28,456*#rows/math.max(#rows,#visible))
    thumb:SetHeight(height)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP",track,"TOP",0,-(456-height)*offset/math.max(1,limit))
    for i,b in ipairs(rows) do
        local e=visible[i+offset]
        b.entry=e
        b:SetShown(e~=nil)
        if e then
            b.bg:SetShown(selected==e.id)
            setIcon(b.pic,e)
            b.pic:SetDesaturated(e.state==2)
            b.lock:SetShown(e.state==2)
            b.title:SetText((db.saved[e.id] and "|cffffdf65* |r" or "")..e.name..(e.duplicate and (" #"..e.id) or ""))
            b.title:SetTextColor(1,.82,.22)
            b.sub:SetText((e.state==3 and "|cff78e399" or "|cffc5bfb4")..states[e.state].."|r  •  "..e.cat)
        end
    end
    range:SetText(("%d / %d"):format(#visible,#entries))
end
render=function(reset)
    if reset then selected=nil offset=0 end
    local q=string.lower(query:GetText() or "")
    local current
    visible={}
    for _,e in ipairs(entries) do
        if accepted(e) and e.search:find(q,1,true) then
            visible[#visible+1]=e
            if selected==e.id then current=e end
        end
    end
    showEntry(current or visible[math.min(offset+1,math.max(1,#visible-#rows+1))])
    draw()
end
scan=function() read() render(false) end
local function pane(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent)
    f:SetPoint("TOPLEFT",x,-y)
    f:SetSize(w,h)
    f:EnableMouse(true)
    box(f,0,0,w,h,.32,.23,.12)
    box(f,1,1,w-2,h-2,.055,.041,.035):SetDrawLayer("BORDER")
    return f
end
local function build()
    win=CreateFrame("Frame","ForeverMountGuideFrame",UIParent)
    win:Hide()
    win:SetSize(800,600)
    left=pane(win,0,0,322,600)
    summary=label(left,12,10,202,"GameFontNormal")
    box(left,11,30,300,4,.20,.14,.08)
    progress=box(left,11,30,1,4,.82,.57,.15)
    progress:SetDrawLayer("ARTWORK")
    query=CreateFrame("EditBox",nil,left,"InputBoxTemplate")
    query:SetSize(207,25)
    query:SetPoint("TOPLEFT",17,-39)
    query:SetAutoFocus(false)
    query:SetMaxLetters(80)
    local hint=label(left,20,45,190,"GameFontDisableSmall")
    hint:SetText("Search mounts, NPCs or zones")
    query:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
    query:SetScript("OnEnterPressed",function(s) s:ClearFocus() end)
    local function refreshChecks()
        local active=0
        for key,b in pairs(checks) do
            b:SetChecked((key=="fav" and filters.fav==true) or (key~="fav" and filters[key]~=false))
            if filters[key]~=nil then active=active+1 end
        end
        filterButton:SetText(active==0 and "Filter" or ("Filter (%d)"):format(active))
    end
    local function reset()
        filters={}
        query:SetText("")
        query:ClearFocus()
        refreshChecks()
        render(true)
    end
    filterButton=button(left,232,39,82,"Filter",function()
        query:ClearFocus()
        menu:SetShown(not menu:IsShown())
    end)
    local arrow=filterButton:CreateTexture(nil,"OVERLAY")
    arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    arrow:SetSize(12,12)
    arrow:SetPoint("RIGHT",-5,0)
    menu=pane(left,6,66,310,310)
    menu:SetFrameStrata("DIALOG")
    menu:SetFrameLevel(180)
    menu:Hide()
    menu:EnableMouseWheel(true)
    menu:SetScript("OnMouseWheel",function() end)
    menu:SetScript("OnUpdate",function(self)
        if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() and not filterButton:IsMouseOver() then self:Hide() end
    end)
    local function check(key,title,x,y)
        local b=CreateFrame("CheckButton",nil,menu,"UICheckButtonTemplate")
        checks[key]=b
        b:SetPoint("TOPLEFT",x,-y)
        b:SetSize(25,25)
        b:SetHitRectInsets(0,-115,0,0)
        label(b,26,6,120,"GameFontHighlightSmall"):SetText(title)
        b:SetScript("OnClick",function(self)
            if key=="fav" then filters.fav=self:GetChecked() or nil
            elseif self:GetChecked() then filters[key]=nil
            else filters[key]=false end
            refreshChecks()
            render(true)
        end)
    end
    label(menu,13,12,134,"GameFontNormal"):SetText("Collection")
    check(3,states[3],8,33)
    check(2,states[2],8,59)
    check(4,states[4],8,85)
    check("fav","Favorites Only",8,111)
    label(menu,13,156,135,"GameFontNormal"):SetText("Faction")
    check("Alliance","Alliance",8,176)
    check("Horde","Horde",8,202)
    label(menu,164,12,137,"GameFontNormal"):SetText("Sources")
    for i=2,#types do check(types[i],types[i],159,33+(i-2)*26) end
    button(menu,10,274,140,L("RESET","Reset"),reset)
    button(menu,159,274,140,L("DONE","Done"),function() menu:Hide() end)
    refreshChecks()
    range=label(left,217,10,90,"GameFontHighlightSmall")
    range:SetJustifyH("RIGHT")
    track=CreateFrame("Button",nil,left)
    track:SetSize(15,456)
    track:SetPoint("TOPRIGHT",-5,-74)
    box(track,0,0,15,456,.14,.10,.065)
    thumb=track:CreateTexture(nil,"ARTWORK")
    thumb:SetWidth(11)
    thumb:SetColorTexture(.69,.50,.23,1)
    local function drag(self)
        if not IsMouseButtonDown("LeftButton") then self:SetScript("OnUpdate",nil) return end
        local _,y=GetCursorPosition()
        local h=thumb:GetHeight()
        local pos=(self:GetTop()-y/self:GetEffectiveScale()-self.grab)/(456-h)
        offset=math.floor(pos*(#visible-#rows)+.5)
        draw()
    end
    track:SetScript("OnMouseDown",function(self,key)
        if key~="LeftButton" then return end
        local _,y=GetCursorPosition()
        local d=thumb:GetTop()-y/self:GetEffectiveScale()
        self.grab=(d>=0 and d<=thumb:GetHeight()) and d or thumb:GetHeight()/2
        self:SetScript("OnUpdate",drag)
    end)
    track:SetScript("OnHide",function(self) self:SetScript("OnUpdate",nil) end)
    left:EnableMouseWheel(true)
    left:SetScript("OnMouseWheel",function(_,d)
        GameTooltip:Hide()
        offset=offset-d
        draw()
    end)
    for i=1,9 do
        local b=CreateFrame("Button",nil,left)
        rows[i]=b
        b:SetPoint("TOPLEFT",6,-73-(i-1)*51)
        b:SetSize(292,49)
        box(b,0,0,292,49,.091,.072,.054)
        b.bg=box(b,0,0,292,49,.32,.21,.066)
        b.bg:SetDrawLayer("BORDER")
        b.pic=b:CreateTexture(nil,"ARTWORK")
        b.pic:SetPoint("LEFT",5,0)
        b.pic:SetSize(40,40)
        b.lock=b:CreateTexture(nil,"OVERLAY")
        b.lock:SetPoint("BOTTOMRIGHT",b.pic,"BOTTOMRIGHT",2,-2)
        b.lock:SetSize(16,16)
        b.lock:SetTexture("Interface\\PetBattles\\PetBattle-LockIcon")
        b.title=label(b,54,8,233,"GameFontNormal")
        b.title:SetWordWrap(false)
        b.sub=label(b,54,29,235,"GameFontHighlightSmall")
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        b:SetScript("OnClick",function(self) showEntry(self.entry) draw() end)
        b:SetScript("OnEnter",function(self)
            if not self.entry then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(self.entry.name)
            GameTooltip:AddLine(self.entry.factionText.."  •  Mount ID "..self.entry.id,1,.82,.22,true)
            if self.entry.hidden then GameTooltip:AddLine("Hidden for this character",.9,.65,.3,true) end
            GameTooltip:AddLine(self.entry.note~="" and self.entry.note or self.entry.src,1,1,1,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    box(left,10,543,302,1,.29,.21,.11)
    mount=button(left,10,565,146,L("MOUNT","Mount"),function()
        if not combat() and selected then
            local _,_,_,active=call(C_MountJournal.GetMountInfoByID,selected)
            if active then Dismount() else call(C_MountJournal.SummonByID,selected) end
        end
    end)
    NS.back=button(left,161,565,151,"Close",function() toggle(false) end)
    preview=pane(win,326,0,474,420)
    local bg=preview:CreateTexture(nil,"ARTWORK")
    bg:SetAllPoints()
    NS.backdrop=bg
    local shadow=preview:CreateTexture(nil,"ARTWORK",nil,2)
    shadow:SetAllPoints()
    shadow:SetColorTexture(.07,.022,.005,.18)
    local strip=preview:CreateTexture(nil,"ARTWORK",nil,3)
    strip:SetPoint("TOPLEFT",1,-1)
    strip:SetPoint("TOPRIGHT",-1,-1)
    strip:SetHeight(59)
    strip:SetColorTexture(.04,.012,.003,.55)

    NS.question=preview:CreateTexture(nil,"ARTWORK")
    NS.question:SetSize(96,96)
    NS.question:SetPoint("TOP",0,-172)
    NS.question:SetTexture(QUESTION)
    NS.question:Hide()
    portrait=preview:CreateTexture(nil,"OVERLAY")
    portrait:SetSize(39,39)
    portrait:SetPoint("TOPLEFT",18,-18)
    heading=label(preview,68,24,392,"GameFontNormalLarge")
    local ok,m=pcall(CreateFrame,"PlayerModel",nil,preview)
    if ok and m and m.SetDisplayInfo then
        model=m
        call(m.UseModelCenterToTransform,m,true)
        m:SetSize(466,350)
        m:SetPoint("TOP",0,-62)
        bindControls(m)
    end
    bar=CreateFrame("Frame",nil,preview)
    bar:SetSize(464,29)
    bar:SetPoint("BOTTOM",0,3)
    zoomText=label(bar,6,8,47,"GameFontNormalSmall")
    label(bar,51,8,218,"GameFontHighlightSmall"):SetText("Wheel: zoom   L: rotate   R: pan")
    button(bar,262,2,100,"Reset View",resetView)
    right=pane(win,326,420,474,180)
    viewButton=button(win,0,0,98,"Full View",function()
        right:SetShown(not right:IsShown())
        layoutPreview()
    end)
    viewButton:ClearAllPoints()
    viewButton:SetPoint("BOTTOMRIGHT",preview,"BOTTOMRIGHT",-8,6)
    viewButton:SetFrameLevel(win:GetFrameLevel()+15)
    info=label(right,13,12,451,"GameFontNormal")
    scroll=CreateFrame("ScrollFrame",nil,right,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",14,-39)
    scroll:SetSize(428,94)
    content=CreateFrame("Frame",nil,scroll)
    content:SetSize(424,94)
    scroll:SetScrollChild(content)
    detail=label(content,0,0,419)
    detail:SetSpacing(2)
    star=button(right,311,145,151,"Add Favorite",function()
        if selected then db.saved[selected]=not db.saved[selected] or nil render(false) end
    end)
    label(right,13,152,290,"GameFontDisableSmall"):SetText("Prices and requirements may vary.")
    query:SetScript("OnTextChanged",function(self)
        hint:SetShown(self:GetText()=="")
        render(true)
    end)
    win:SetScript("OnHide",function() menu:Hide() query:ClearFocus() restoreModels() nativeControls(false) end)
    local elapsed=0
    win:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>.5 then
            elapsed=0
            if preview:IsShown() and panel then
                for f in pairs(suppressed) do
                    if f:IsShown() and not combat() then call(f.Hide,f) end
                end
            end
        end
    end)
end
-- Reuse the client's loaded artwork and atlas coordinates without changing it.
local function setBackground()
    local bg=NS.backdrop
    local host=panel and panel.MountDisplay
    local best,area=nil,0
    local function consider(t)
        if type(t)~="table" or not t.GetTexture or not t.GetTexCoord then return end
        local w,h=call(t.GetWidth,t),call(t.GetHeight,t)
        if w and h and w>150 and h>135 and w*h>area and call(t.GetTexture,t) then
            best,area=t,w*h
        end
    end
    if type(host)=="table" then
        consider(host.Background) consider(host.BG)
        if host.GetRegions then for _,r in ipairs({host:GetRegions()}) do consider(r) end end
    end
    if best then
        local atlas=call(best.GetAtlas,best)
        if atlas and bg.SetAtlas then bg:SetAtlas(atlas,false) return end
        bg:SetTexture(best:GetTexture())
        bg:SetTexCoord(best:GetTexCoord())
    else
        bg:SetTexture("Interface\\PetBattles\\MountJournal-BG")
        bg:SetTexCoord(.015,.765,.015,.97)
        if not call(bg.GetTexture,bg) then
            bg:SetTexture("Interface\\QuestFrame\\QuestBG")
            bg:SetTexCoord(0,.58,0,.72)
        end
    end
end
-- Bounded, session-local discovery. Never touch the native journal filters.
local cursor,limit,busy,found=0,10000,false,0
local scanState="idle"
local function scanStatus()
    return ("%s %d/%d, extra IDs %d"):format(scanState,cursor,limit,found)
end
local function discover(reset)
    if reset then cursor,found,extra,scanState=0,0,{},"idle" end
    if busy or cursor>=limit or scanState=="unsupported" then return end
    local lookup=C_MountJournal and C_MountJournal.GetMountInfoByID
    if type(lookup)~="function" then scanState="unsupported" return end

    busy=true
    scanState="scanning"
    local function step()
        if not (win and win:IsVisible()) then busy=false scanState="paused" return end
        if combat() then scanState="paused" C_Timer.After(.5,step) return end
        scanState="scanning"
        local started=debugprofilestop and debugprofilestop()
        local before=found
        for i=1,96 do
            cursor=cursor+1
            local id=cursor
            if not listed[id] then
                local name,spell,_,_,_,_,_,_,_,hidden,owned,returned=call(lookup,id)
                if validMount(id,name,spell,hidden,owned,returned) then
                    extra[id]=true
                    found=found+1
                end
            end
            if cursor>=limit then break end
            if started and i%32==0 and debugprofilestop()-started>=1 then break end
        end
        if cursor>=limit then
            busy=false
            scanState="done"
            scan()
        else
            C_Timer.After(0,step)
            if found>before then scan() end
        end
    end
    C_Timer.After(0,step)
end
local function displayGuide(standalone)
    if not win then build() end
    fallback=standalone
    NS.back:SetShown(standalone)
    mount:SetWidth(standalone and 146 or 302)
    win:Hide()
    win:ClearAllPoints()
    win:SetParent(standalone and UIParent or panel)
    win:SetFrameStrata(standalone and "DIALOG" or panel:GetFrameStrata())

    win:SetFrameLevel(standalone and 50 or panel:GetFrameLevel()+35)
    if win.SetToplevel then win:SetToplevel(standalone) end
    if standalone then
        win:SetScale(math.min(1,UIParent:GetWidth()/810,UIParent:GetHeight()/610))
        win:SetPoint("CENTER")
    else
        local host=CollectionsJournal or panel
        local w,h=host:GetWidth(),host:GetHeight()
        if w<300 or h<250 then host=panel w,h=host:GetWidth(),host:GetHeight() end
        local top=host==panel and 0 or h*.106
        local scale=math.min(w*.975/800,(h-top-h*.014)/600)
        if scale<=0 then return end
        win:SetScale(scale*host:GetEffectiveScale()/panel:GetEffectiveScale())
        win:SetPoint("TOP",host,"TOP",0,-top/scale)
    end
    menu:SetFrameLevel(win:GetFrameLevel()+60)
    setBackground()
    win:Show()
    nativeControls(true)
    scan()
    discover()
end
local function sync()
    if not panel or not panel:IsVisible() then return end
    switch:Show()
    switch:SetText(db.integrated and "Blizzard View" or "Mount Guide")
    if db.integrated then displayGuide(false)
    elseif win then win:Hide() end
end
local function attach()
    if panel or not db or combat() or not _G.MountJournal then return end
    panel=_G.MountJournal
    switch=button(panel,0,0,126,"Mount Guide",function() toggle(not db.integrated) end)
    switch:ClearAllPoints()
    switch:SetPoint("TOPRIGHT",CollectionsJournal or panel,"TOPRIGHT",-22,CollectionsJournal and -37 or -3)
    switch:SetFrameLevel(panel:GetFrameLevel()+55)
    panel:HookScript("OnShow",sync)
    sync()
end
toggle=function(enable)
    if fallback and win and win:IsShown() then win:Hide() fallback=false if panel and panel:IsVisible() then sync() end return end
    if combat() then print("Mount Guide: switch views after combat.") return end
    if not enable then db.integrated=false sync() return end
    db.integrated=true
    attach()
    if not panel or not panel:IsVisible() then call(ToggleCollectionsJournal,1) end
    attach()
    if panel and panel:IsVisible() then sync()
    else displayGuide(true) end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","ADDON_LOADED","NEW_MOUNT_ADDED","COMPANION_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED"}) do
    call(events.RegisterEvent,events,event)
end
local pending=false
events:SetScript("OnEvent",function(_,event,name)
    if (event=="ADDON_LOADED" and name=="ForeverMountGuide") or event=="PLAYER_LOGIN" then
        ForeverMountGuideDB=ForeverMountGuideDB or {}
        db=ForeverMountGuideDB
        db.saved=db.saved or {}
        showHidden=db.showHidden~=false
        if db.integrated==nil then db.integrated=true end
    end
    if event=="PLAYER_REGEN_ENABLED" and (not win or not win:IsVisible()) then restoreModels() nativeControls(false) end
    if not db then return end
    if not panel then attach() end
    if win and win:IsVisible() and event~="ADDON_LOADED" and not pending then
        pending=true
        C_Timer.After(.35,function() pending=false if win:IsVisible() then scan() end end)
    end
end)
SLASH_FOREVERMOUNTGUIDE1="/fmg"
SLASH_FOREVERMOUNTGUIDE2="/mountgids"
SlashCmdList.FOREVERMOUNTGUIDE=function(msg)
    if msg=="preview" then
        if not win or not win:IsVisible() or not selected then print("Select a mount first.") return end
        db.previewFallback=db.previewFallback or {}
        for _,e in ipairs(entries) do
            if e.id==selected then
                failures[e.id]=nil
                db.previewFallback[e.id]=not e.placeholder
                break
            end
        end
        scan()
    elseif msg=="hidden" then
        showHidden=not showHidden
        db.showHidden=showHidden
        if win and win:IsVisible() then scan() end
        print("FMG hidden mounts",showHidden and "included" or "excluded")
    elseif msg=="debug" then
        for _,e in ipairs(entries) do
            if e.id==selected then
                print("FMG",e.name,e.id,e.factionText,"hidden",tostring(e.hidden),"icon",tostring(e.rawIcon),"display",tostring(e.rawDisplay),"source type",tostring(e.sourceType))
            end
        end
        print("FMG",NS.breakdown or "Open Mounts first")
        print("FMG 1.5.0-beta.4",scanStatus(),NS.stats or "Open Mounts first","panel",tostring(panel~=nil),"embedded",tostring(win and win:IsVisible() and not fallback),"native model",tostring(preview and win:IsVisible() and not preview:IsShown()))
    elseif msg=="window" then displayGuide(true)
    elseif msg=="off" then db.integrated=false if win then win:Hide() end fallback=false sync()
    elseif msg=="refresh" and win and win:IsVisible() then failures={} discover(true) scan()
    else toggle(true) end
end
