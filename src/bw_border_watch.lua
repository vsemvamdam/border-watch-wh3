-- Border Watch | campaign HUD, single player
local strings = {
 -- Each locale uses the faction name displayed by the base game as its identifier.
 ["The Ice Court"] = {"Home","Border","Enemy armies in your regions","Enemy armies in adjacent regions","None in sight","Siege","Left / right click to visit the next / previous army","Only visible enemies. Distance is not attack range."},
 ["Ледяной Двор"] = {"В землях","У границ","Вражеские армии в ваших регионах","Вражеские армии в соседних регионах","Врагов не видно","Осада","ЛКМ — к следующей армии, ПКМ — к предыдущей","Только видимые враги. Соседство не означает, что армия может атаковать."},
 ["Der Eishof"] = {"Im Reich","Grenze","Feindliche Armeen in Euren Regionen","Feindliche Armeen in Nachbarregionen","Keine in Sicht","Belagerung","Linksklick / Rechtsklick für nächste / vorige Armee","Nur sichtbare Feinde. Keine Berechnung der Angriffsreichweite."},
 ["La Cour de Givre"] = {"Chez vous","Frontière","Armées ennemies dans vos régions","Armées ennemies dans les régions voisines","Aucune en vue","Siège","Clic gauche / droit pour voir l’armée suivante / précédente","Ennemis visibles uniquement. La portée d’attaque peut varier."},
 ["La Corte di Ghiaccio"] = {"In patria","Confine","Armate nemiche nelle tue regioni","Armate nemiche nelle regioni adiacenti","Nessuna in vista","Assedio","Clic sinistro / destro per l’armata successiva / precedente","Solo nemici visibili. Non indica il raggio di attacco."},
 ["La Corte de Hielo"] = {"Interior","Frontera","Ejércitos enemigos en tus regiones","Ejércitos enemigos en regiones adyacentes","Ninguno a la vista","Asedio","Clic izquierdo / derecho para ir al ejército siguiente / anterior","Solo enemigos visibles. No indica el alcance de ataque."},
 ["Lodowy Dwór"] = {"U siebie","Granica","Wrogie armie w twoich regionach","Wrogie armie w sąsiednich regionach","Brak wrogów w zasięgu wzroku","Oblężenie","LPM / PPM przechodzi do następnej / poprzedniej armii","Tylko widoczni wrogowie. Nie wskazuje zasięgu ataku."},
 ["Corte Gélida"] = {"Em casa","Fronteira","Exércitos inimigos nas suas regiões","Exércitos inimigos nas regiões vizinhas","Nenhum à vista","Cerco","Clique esquerdo / direito para ir ao próximo exército / ao anterior","Apenas inimigos visíveis. Não indica alcance de ataque."},
 ["Ledový dvůr"] = {"Doma","Hranice","Nepřátelské armády ve tvých regionech","Nepřátelské armády v sousedních regionech","Žádná na dohled","Obléhání","Levé / pravé tlačítko pro další / předchozí armádu","Pouze viditelní nepřátelé. Nejde o dosah útoku."},
 ["Buz Sarayı"] = {"İçeride","Sınırda","Bölgelerindeki düşman orduları","Komşu bölgelerdeki düşman orduları","Görünürde düşman yok","Kuşatma","Sonraki / önceki ordu için sol / sağ tık","Yalnızca görünür düşmanlar. Saldırı menzilini göstermez."},
 ["冰雪王廷"] = {"境内","邻区","我方地区内的敌军","相邻地区内的敌军","未发现敌军","围城","左键查看下一支军队，右键查看上一支军队","仅显示可见的敌军。相邻不代表在攻击范围内。"},
 ["寒冰王宮"] = {"境內","鄰區","我方地區內的敵軍","相鄰地區內的敵軍","未發現敵軍","圍城","左鍵查看下一支軍隊，右鍵查看上一支軍隊","僅顯示可見的敵軍。相鄰不代表在攻擊範圍內。"},
 ["얼음 궁정"] = {"영토 내","국경","아군 지역 내 적 군단","인접 지역 내 적 군단","보이는 적 없음","공성전","좌클릭 / 우클릭으로 다음 / 이전 군단 보기","시야 내의 적만 표시합니다. 공격 가능 범위가 아닙니다."}
}
local ui = {"bw_home","bw_edge"}
local lang, player, last, queued, enabled, warned
local function safe(fn)
    local ok, err = pcall(fn)
    if not ok and not warned then
        warned = true
        ModLog("[Border Watch] "..tostring(err))
    end
end
local function loc(prefix, key)
    local s = common.get_localised_string(prefix..key)
    return (s and s~="" and s~=prefix..key) and s or key
end

-- Read only the player’s regions and one ring of neighbours. Keep scalar data
-- between events so a battle or faction change cannot leave stale game objects.
local function scan()
    local f = cm:get_local_faction()
    local lists = {{},{}}
    local owned, seen, visited = f:region_list(), {}, {}
    local function visit(r, group)
        local region = r:name()
        if visited[region] then return end
        visited[region] = true
        local chars = r:characters_in_region()
        for j=0,chars:num_items()-1 do
            local c = chars:item_at(j)
            if cm:char_is_mobile_general_with_army(c) and not c:is_at_sea()
               and c:is_visible_to_faction(player) and not c:is_hidden_from_faction_in_garrison(player)
               and f:at_war_with(c:faction()) and not seen[c:cqi()] then
                seen[c:cqi()] = true
                local namekey=c:get_forename()
                local lord=namekey and namekey~="" and common.get_localised_string(namekey) or ""
                table.insert(lists[group], {id=c:cqi(), siege=c:is_besieging(), lord=lord~=namekey and lord or "",
                    place=loc("regions_onscreen_",region), enemy=loc("factions_screen_name_",c:faction():name())})
            end
        end
    end
    for i=0,owned:num_items()-1 do visit(owned:item_at(i),1) end
    for i=0,owned:num_items()-1 do
        local adj=owned:item_at(i):adjacent_region_list()
        for j=0,adj:num_items()-1 do visit(adj:item_at(j),2) end
    end
    for _,list in ipairs(lists) do
        table.sort(list,function(a,b)
            if a.siege~=b.siege then return a.siege end
            if a.place~=b.place then return a.place<b.place end
            return a.id<b.id
        end)
    end
    return lists
end

local function radar()
    return find_uicomponent(core:get_ui_root(),"hud_campaign","radar_things","radar_parent")
end
local function tip(g,list)
    local lines = {lang[g+2].."  ("..#list..")"}
    if #list==0 then table.insert(lines,lang[5]) end
    -- Keep the selected army in view even on a crowded front.
    local first=1
    for i,one in ipairs(list) do
        if one.id==last[g] then
            first=math.max(1,math.min(i-3,#list-6))
            break
        end
    end
    local final=math.min(#list,first+6)
    if first>1 then table.insert(lines,"...  +"..(first-1)) end
    for i=first,final do
        local one=list[i]
        local tag = one.siege and ("["..lang[6].."] ") or ""
        local prefix = last[g]==one.id and "> " or ""
        local who=one.lord~="" and (" ("..one.lord..")") or ""
        table.insert(lines,prefix..tag..one.place.."  —  "..one.enemy..who)
    end
    if #list>final then table.insert(lines,"+ "..(#list-final).."  ...") end
    if #list>0 then table.insert(lines,"\n"..lang[7]) end
    if g==2 then table.insert(lines,lang[8]) end
    return table.concat(lines,"\n")
end

local function refresh(group,step)
    local parent=radar()
    if not parent or not enabled or not cm:is_local_players_turn() then return end
    local lists=scan()
    if group and #lists[group]>0 then
        local list=lists[group]
        local prev=step==1 and 0 or 1
        for i,one in ipairs(list) do
            if one.id==last[group] then prev=i break end
        end
        local one=list[(prev+step-1)%#list+1]
        last[group]=one.id
        cm:scroll_camera_to_character(player,one.id,0.45)
    end
    for g,key in ipairs(ui) do
        local button=core:get_or_create_component(key,"ui/border_watch/"..key..".twui.xml",parent)
        local count=#lists[g]
        local num=tostring(count)
        if count>0 then
            if g==1 and lists[g][1].siege then num=num.." !" end
            num=(g==1 and "[[col:red]]" or "[[col:yellow]]")..num.."[[/col]]"
        end
        find_uicomponent(button,"bw_label"):SetStateText(lang[g].."  "..num)
        button:SetTooltipText(tip(g,lists[g]),"",true)
        button:SetVisible(true)
    end
end
local function delayed()
    if not enabled or queued then return end
    queued=true
    cm:callback(function() queued=false safe(refresh) end,0.25)
end
local function disable()
    enabled=false
    local parent=radar()
    if parent then
        for _,id in ipairs(ui) do
            local b=find_uicomponent(parent,id)
            if b then b:SetVisible(false) end
        end
    end
end

cm:add_first_tick_callback(function()
    if cm:is_multiplayer() or cm:get_campaign_name()=="wh3_main_prologue" then return end
    player=cm:get_local_faction_name()
    if not player then return end
    lang=strings[common.get_localised_string("factions_screen_name_wh3_main_ksl_the_ice_court")] or strings["The Ice Court"]
    last,enabled={},cm:is_local_players_turn()
    local function listen(event,condition,action)
        core:add_listener("bw_watch_"..event,event,condition,action,true)
    end
    local function ours(ctx) return ctx:faction():name()==player end
    listen("FactionTurnStart",ours,function() last,enabled={},true delayed() end)
    listen("FactionTurnEnd",ours,function() safe(disable) end)
    for _,event in ipairs({"CharacterFinishedMovingEvent","CharacterCompletedBattle","RegionFactionChangeEvent",
        "CharacterConvalescedOrKilled","CharacterCreated","CharacterEntersGarrison","CharacterLeavesGarrison",
        "PositiveDiplomaticEvent","NegativeDiplomaticEvent","PanelClosedCampaign"}) do
        listen(event,true,delayed)
    end
    local function button_id(ctx)
        local id=ctx.string
        if id==ui[1] or id==ui[2] then return id end
        if ctx.component then
            local c=UIComponent(ctx.component)
            if c then
                id=c:Id()
                if id=="bw_label" then id=UIComponent(c:Parent()):Id() end
                if id==ui[1] or id==ui[2] then return id end
            end
        end
    end
    local function match(ctx) return button_id(ctx)~=nil end
    local function jump(ctx,step)
        safe(function() refresh(button_id(ctx)==ui[1] and 1 or 2,step) end)
    end
    listen("ComponentLClickUp",match,function(ctx) jump(ctx,1) end)
    -- Some HUD layouts send only the context command. If both events fire,
    -- advance just once for the same physical click.
    local pending
    local function previous(group)
        if pending==group then return end
        pending=group
        cm:callback(function() pending=nil end,0.08)
        safe(function() refresh(group,-1) end)
    end
    listen("ComponentRClickUp",match,function(ctx) previous(button_id(ctx)==ui[1] and 1 or 2) end)
    listen("ContextTriggerEvent",function(ctx)
        return ctx.string=="bw_previous_bw_home" or ctx.string=="bw_previous_bw_edge"
    end,function(ctx) previous(ctx.string=="bw_previous_bw_home" and 1 or 2) end)
    listen("ComponentMouseOn",match,function() safe(refresh) end)
    delayed()
    cm:callback(function() safe(refresh) end,2)
end)
