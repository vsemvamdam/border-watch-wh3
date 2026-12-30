"""Offline checks for campaign events, filtering and navigation."""
from pathlib import Path
import re
from lupa.lua51 import LuaRuntime
src=(Path(__file__).resolve().parents[1]/"src/bw_border_watch.lua").read_text("utf8")
env=r'''
local function list(t) return {num_items=function()return #t end,item_at=function(_,n)return t[n+1] end} end
function region(name)
    return {name=function()return name end,chars={},neighbours={},
    adjacent_region_list=function(self)return list(self.neighbours) end,
    characters_in_region=function(self)return list(self.chars) end}
end
function char(id,opts)
    opts=opts or {}
    return {get_forename=function()return 'general'..id end,cqi=function()return id end,faction=function()return {war=not opts.peace,name=function()return "Army"..id end}end,
    valid=not (opts.garrison or opts.hero),is_at_sea=function()return opts.sea end,
    is_visible_to_faction=function(_,who)assert(who=="me") return not opts.hidden end,
    is_hidden_from_faction_in_garrison=function(_,who)assert(who=="me")return opts.underground end,
    is_besieging=function()return opts.siege or false end}
end
a,b,c,d=region("West"),region("East"),region("North"),region("South")
a.neighbours={b,c} b.neighbours={c,a} c.neighbours={d}
a.chars={char(1),char(2,{hidden=true}),char(3,{peace=true}),char(4,{hero=true}),char(5,{garrison=true}),
         char(6,{sea=true}),char(7,{underground=true})}
b.chars={char(8,{siege=true})}
c.chars={char(9),char(10),char(9)}
d.chars={char(11)}
local faction={name=function()return 'me'end,at_war_with=function(_,f)return f.war end,region_list=function()return list({a,b})end}
mine={faction=function()return faction end}
other={faction=function()return {name=function()return "else"end}end}
actions,btns,listeners,timers,errors={},{},{},{},{}
function ModLog(msg) errors[#errors+1]=msg end
function find_uicomponent(parent,k,...)if k=='hud_campaign' then return {} elseif k=='bw_label' then return parent end return btns[k] end
common={get_localised_string=function(k) if string.find(k,"ice_court") then return locale end return (k:gsub("^regions_onscreen_",""):gsub("^factions_screen_name_","")) end}
core={add_listener=function(_,key,evt,test,cb)listeners[evt]={test,cb}end,
 get_ui_root=function()return {} end,
 get_or_create_component=function(_,key,layout,parent)
    assert(layout=='ui/border_watch/'..key..'.twui.xml')
    if not btns[key] then btns[key]={SetStateText=function(o,x)o.txt=x end,
       SetTooltipText=function(o,t,src,all)assert(src=="" and all) o.tip=t end, SetVisible=function(o,v)o.show=v end}end
    return btns[key]
 end}
turn=true
cm={is_local_players_turn=function()return turn end,is_multiplayer=function()return mp end,
    get_local_faction_name=function()return "me" end, get_local_faction=function()return faction end,
    char_is_mobile_general_with_army=function(_,c)return c.valid end, get_campaign_name=function()return camp end,
    add_first_tick_callback=function(_,cb)start=cb end,
    callback=function(_,cb,t)timers[#timers+1]=cb end,
    scroll_camera_to_character=function(_,f,id,t)assert(f=="me") actions[#actions+1]=id end}
function flush()local t=timers timers={} for _,f in ipairs(t)do f()end assert(#errors==0,errors[1])end
function trigger(e,p)local l=listeners[e] if l and (l[1]==true or l[1](p)) then l[2](p)end end
function jump(g,evt)trigger(evt or "ComponentLClickUp",{string="bw_"..g})flush()end
'''
tests=r'''
start() flush()
if mp or camp=="wh3_main_prologue" then assert(next(btns)==nil and next(listeners)==nil) return end
local h,e=btns.bw_home,btns.bw_edge
assert(h.show and e.show)
assert(h.tip:find("Army1") and h.tip:find("Army8") and h.tip:find("%(2%)"))
assert(e.tip:find("Army9") and e.tip:find("Army10") and not e.tip:find("Army11") and e.tip:find("%(2%)"))
assert(h.txt:find("2 !") and e.txt:find("2") and not e.txt:find("!"))
jump("other") assert(#actions==0)
jump("home") assert(actions[1]==8)
jump("home") assert(actions[2]==1)
jump("home") assert(actions[3]==8)
jump("home","ComponentRClickUp") assert(actions[4]==1)
jump("edge","ComponentRClickUp") assert(actions[5]==10)
jump("edge") assert(actions[6]==9)
trigger("ContextTriggerEvent",{string="bw_previous_bw_edge"})
trigger("ComponentRClickUp",{string="bw_edge"})
flush() assert(#actions==7 and actions[7]==10)
trigger("ContextTriggerEvent",{string="bw_previous_bw_edge"})
flush() assert(#actions==8 and actions[8]==9)
c.chars={char(10,{hidden=true})} jump("edge") assert(#actions==8 and e.tip:find("%(0%)"))
a.chars={} b.chars={} trigger("CharacterFinishedMovingEvent",{})trigger("CharacterFinishedMovingEvent",{})assert(#timers==1)
flush() assert(h.tip:find("%(0%)"))
trigger("FactionTurnEnd",other)assert(e.show)
turn=false trigger("FactionTurnEnd",mine) assert(not e.show and not h.show)
jump("home")assert(#actions==8)
a.chars={char(41)} turn=true trigger("FactionTurnStart",mine) flush() assert(h.show and h.tip:find("Army41"))
c.chars={} for i=60,75 do table.insert(c.chars,char(i)) end
jump("edge","ComponentMouseOn") assert(e.tip:find("%(16%)") and e.tip:find("%+ 9") and not e.tip:find("Army67"))
for i=60,75 do jump("edge") assert(actions[#actions]==i and e.tip:find("> North  —  Army"..i)) end
c.chars={} a.chars={char(5,{peace=true})} trigger("PositiveDiplomaticEvent",{})flush()assert(h.tip:find("%(0%)"))
'''
languages=re.findall(r'^ \["([^"]+)"\] = \{"([^"]+)"',src,re.M)
assert len(languages)==13
for loc,txt in languages+[('modded','Home'),('MP',None),('Prologue',None)]:
    vm=LuaRuntime()
    vm.globals().locale=loc
    vm.globals().mp=loc=='MP'
    vm.globals().camp='wh3_main_prologue' if loc=='Prologue' else 'main_warhammer'
    vm.execute(env)
    vm.execute(src)
    vm.execute(tests)
    if txt: assert vm.globals().btns.bw_home.txt.startswith(txt)
    print(loc, 'OK')
print('PASS')
