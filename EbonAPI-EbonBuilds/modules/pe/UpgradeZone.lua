EbonBuilds=EbonBuilds or{}
EbonBuilds.Pe=EbonBuilds.Pe or{}
EbonBuilds.Pe.UpgradeZone=EbonBuilds.Pe.UpgradeZone or{}

local UpgradeZone=EbonBuilds.Pe.UpgradeZone

local format,floor,max,tonumber,type=string.format,math.floor,math.max,tonumber,type

local WIDTH=180
local HEIGHT=330
local REAGENT=36
local TILE_SIZE=44
local TILE_GAP=8
local NAME_WIDTH=WIDTH-TILE_SIZE-TILE_GAP
local GAP=6
local BUTTON_PAD=8
local NAME_LINES=2
local BAG=255
local MAX_TIER=4
local REPLY_DELAY=5
local NAME_DELAY=0.5
local NAME_TRIES=20
local MILLION=1000000
local NONE={none=true}
local ROMAN={"I","II","III","IV"}
local GREEN="|cff20ff20"
local RED="|cffff2020"
local CLOSE="|r"
local ELLIPSIS="..."

UpgradeZone.WIDTH=WIDTH
UpgradeZone.HEIGHT=HEIGHT

local state={quotes={},pending=false,el=nil,zone=nil,missing=false,nameTries=0}

local function T(key)
local L=EbonBuilds.L
local value=L and L[key]
if type(value)~="string"then
return key
end
return value
end

local createKit=EbonBuilds.MakeKit

local function tierOf(link)
if not link then
return 0
end
local id=tonumber(link:match("item:(%d+)"))
return id and floor(id/1000000)or 0
end

local function pieceLink()
return state.slot and GetInventoryItemLink("player",state.slot)or nil
end

local nameScan

local function itemName(id)
local name=GetItemInfo(id)
if not name then
if not nameScan then
nameScan=CreateFrame("GameTooltip","EbonBuildsUpgradeScan",UIParent,"GameTooltipTemplate")
end
nameScan:SetOwner(UIParent,"ANCHOR_NONE")
nameScan:SetHyperlink("item:"..id)
nameScan:Hide()
state.missing=true
end
return name
end

local function tokenLabel(id)
local name=itemName(id)or T("AFF_UPG_MARKS")
local icon=GetItemIcon(id)
if icon then
return"|T"..icon..":16:16:0:0|t "..name
end
return name
end

local function nameParts(link)
local name,_,quality=GetItemInfo(link)
if not name then
state.missing=true
end
local colour=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
return name or link,colour and colour.hex or""
end

local function painted(text,prefix)
if prefix==""then
return text
end
return prefix..text..CLOSE
end

local function fitName(fs,name,prefix)
local words={}
for word in name:gmatch("%S+")do
words[#words+1]=word
end
fs:SetText("Ag")
local limit=fs:GetStringHeight()*NAME_LINES+1
for count=#words,1,-1 do
local shown=table.concat(words," ",1,count)
if count<#words then
shown=shown..ELLIPSIS
end
fs:SetText(painted(shown,prefix))
if fs:GetStringHeight()<=limit then
return painted(shown,prefix)
end
end
return painted(ELLIPSIS,prefix)
end

local function spendText(quote)
local base=quote.tokenId%MILLION
local left,seen,parts=quote.needed,0,{}
for bracket=quote.bracket,MAX_TIER do
local token=base+MILLION*bracket
local have=GetItemCount(token,true)or 0
seen=seen+have
local take=math.min(left,have)
if take>0 then
parts[#parts+1]=take.." "..tokenLabel(token)
left=left-take
end
end
if left>0 or seen~=quote.held then
return format(T("AFF_UPG_SPEND_FALLBACK"),quote.needed,tokenLabel(quote.tokenId))
end
return table.concat(parts,", ")
end

local function tierLabel(tier)
local quote=state.quotes[tier]
return quote and quote.label or format(T("AFF_UPG_TIER"),tier)
end

local function tierItems(current)
local items={}
for tier=1,MAX_TIER do
items[tier]={id=tier,text=ROMAN[tier],reached=tier<=current}
end
return items
end

local function setText(element,text)
if element.spec.text~=text then
element.spec.text=text
element:Refresh()
end
end

local function show(element,flag)
if flag then
element:Show()
else
element:Hide()
end
end

local function place(key,kind,spec,x,y)
local element=createKit(kind,state.zone,spec)
element:SetPoint("TOPLEFT",state.zone,"TOPLEFT",x,-y)
state.el[key]=element
return element
end

local refresh

local function quoteTimeout()
local link=pieceLink()
if not link then
return
end
for tier=tierOf(link)+1,MAX_TIER do
if state.quotes[tier]==nil then
state.result=T("AFF_UPG_NO_REPLY")
refresh()
return
end
end
end

local function upgradeTimeout()
if state.pending then
state.pending=false
state.result=T("AFF_UPG_NO_REPLY")
refresh()
end
end

local function requestQuotes()
state.quotes={}
local link=pieceLink()
if not link then
return
end
local current=tierOf(link)
for tier=current+1,MAX_TIER do
EbonAPI.Actions.QueryLegendaryUpgrade(BAG,state.slot-1,tier)
end
if current<MAX_TIER then
state.quoteTimer=state.quoteTimer or EbonBuilds.Timer.New("UpgradeZone quotes")
EbonBuilds.Timer.Arm(state.quoteTimer,REPLY_DELAY,quoteTimeout)
end
end

local function onQuoteReply(payload)
local link=pieceLink()
if type(payload)~="table"or not link then
return
end
if payload.none then
for tier=tierOf(link)+1,MAX_TIER do
if state.quotes[tier]==nil then
state.quotes[tier]=NONE
end
end
else
local tier=tonumber(payload.bracket)
local piece=tonumber(link:match("item:(%d+)"))
if tier and piece and payload.nextEntry%MILLION==piece%MILLION then
state.quotes[tier]=payload
end
end
refresh()
end

local function sendUpgrade(slot,target)
if state.pending or state.slot~=slot then
return
end
local sent=EbonAPI.Actions.UpgradeLegendary(BAG,slot-1,target)
if not(sent and sent.sent)then
state.result=T("AFF_UPG_NO_REPLY")
refresh()
return
end
state.pending=true
state.result=nil
state.upgradeTimer=state.upgradeTimer or EbonBuilds.Timer.New("UpgradeZone upgrade")
EbonBuilds.Timer.Arm(state.upgradeTimer,REPLY_DELAY,upgradeTimeout)
refresh()
end

local function onUpgradeReply(payload)
if not state.pending then
return
end
state.pending=false
EbonBuilds.Timer.Cancel(state.upgradeTimer)
if type(payload)=="table"and payload.ok then
state.result=T("AFF_UPG_DONE")
requestQuotes()
elseif type(payload)=="table"and payload.pattern=="anvilTooFar"then
state.result=RED..T("AFF_UPG_TOO_FAR")..CLOSE
else
state.result=type(payload)=="table"and payload.reason or T("AFF_UPG_FAILED")
end
refresh()
end

local function engrave()
local slot=state.slot
local target=state.target
local quote=target and state.quotes[target]
if state.pending or not slot or not quote or quote.none or quote.held<quote.needed then
return
end
local text=format(EbonAPI.Extraction.PeText("Upgrade this item to %s?\n\nIt will consume %s. Enchantments, gems and its affix are kept."),tierLabel(target),spendText(quote))
EbonBuilds.api:Confirm(text,function()
sendUpgrade(slot,target)
end)
end

local function onChoice(id)
if id>tierOf(pieceLink())then
state.target=id
end
refresh()
end

local function onEquipmentChanged()
if state.slot then
requestQuotes()
end
refresh()
end

local function scheduleNames()
if not state.missing then
state.nameTries=0
return
end
if state.nameTries>=NAME_TRIES then
return
end
state.nameTries=state.nameTries+1
state.nameTimer=state.nameTimer or EbonBuilds.Timer.New("UpgradeZone names")
EbonBuilds.Timer.Arm(state.nameTimer,NAME_DELAY,refresh)
end

local function countText(quote)
if quote.held>=quote.needed then
return GREEN..quote.held.."/"..quote.needed..CLOSE
end
return(quote.held>0 and GREEN or RED)..quote.held..CLOSE..RED.."/"..quote.needed..CLOSE
end

local function refusal()
return RED..T("AFF_UPG_NOT_UPGRADABLE")..CLOSE
end

local function blocked(current)
if current>=MAX_TIER then
return false
end
for tier=current+1,MAX_TIER do
local quote=state.quotes[tier]
if not(quote and quote.none)then
return false
end
end
return true
end

local function markTexts(current)
local texts={}
for tier=1,MAX_TIER do
local quote=state.quotes[tier]
if tier<=current or(quote and quote.none)then
texts[tier]=""
elseif not quote then
texts[tier]="..."
else
texts[tier]=countText(quote)
end
end
return texts
end

local function layout()
local el=state.el
local zone=state.zone
local y=0

local function down(element,gap,x)
if not element:IsShown()then
return
end
element:ClearAllPoints()
element:SetPoint("TOPLEFT",zone,"TOPLEFT",x or 0,-y)
y=y+element:GetHeight()+gap
end

down(el.title,GAP)
down(el.empty,GAP)

if el.tile:IsShown()then
el.tile:ClearAllPoints()
el.tile:SetPoint("TOPLEFT",zone,"TOPLEFT",0,-y)
el.name:ClearAllPoints()
el.name:SetPoint("LEFT",el.tile,"RIGHT",TILE_GAP,0)
y=y+max(TILE_SIZE,el.name:GetHeight())+GAP
end

down(el.choice,GAP)

if el.choice:IsShown()then
local texts=markTexts(tierOf(pieceLink()))
local each=floor((WIDTH-EbonAPI.Bricks.value("widgets.choice.segment.gap")*3)/4)
local visible=false
for tier=1,MAX_TIER do
local mark=el.marks[tier]
setText(mark,texts[tier])
mark:ClearAllPoints()
mark:SetPoint("TOPLEFT",el.choice,"BOTTOMLEFT",(tier-1)*(each+EbonAPI.Bricks.value("widgets.choice.segment.gap")),-4)
show(mark,texts[tier]~="")
visible=visible or texts[tier]~=""
end
if visible then
y=y+el.marks[1]:GetHeight()+GAP
end
else
for tier=1,MAX_TIER do
show(el.marks[tier],false)
end
end

down(el.tierName,GAP)
down(el.max,GAP)
if el.reagent:IsShown()then
el.reagent:ClearAllPoints()
el.reagent:SetPoint("TOPLEFT",zone,"TOPLEFT",0,-y)
el.mark:ClearAllPoints()
el.mark:SetPoint("LEFT",el.reagent,"RIGHT",TILE_GAP,0)
y=y+max(REAGENT,el.mark:GetHeight())+GAP
end

down(el.button,GAP)
down(el.state,GAP)
end

refresh=function()
local el=state.el
if not el then
return
end

state.missing=false
local link=pieceLink()
local current=tierOf(link)
local piece=link~=nil

show(el.empty,not piece)
show(el.tile,piece)
show(el.name,piece)
show(el.choice,piece)

if not piece then
state.target=nil
show(el.tierName,false)
show(el.max,false)
show(el.reagent,false)
show(el.mark,false)
show(el.button,false)
show(el.state,false)
layout()
scheduleNames()
return
end

el.tile.spec.icon=GetInventoryItemTexture("player",state.slot)
el.tile:Refresh()
local name,prefix=nameParts(link)
el.name.spec.text=fitName(el.name.text,name,prefix)
el.name:Refresh()
el.choice:SetItems(tierItems(current))

if current>=MAX_TIER then
state.target=nil
elseif not state.target or state.target<=current then
state.target=current+1
end
el.choice:SetValue(state.target or current)

local locked=blocked(current)
if current>=MAX_TIER or locked then
show(el.choice,not locked)
show(el.tierName,false)
show(el.reagent,false)
show(el.mark,false)
show(el.button,false)
show(el.max,not locked)
local text=state.result or(locked and refusal())or""
setText(el.state,text)
show(el.state,text~="")
layout()
scheduleNames()
return
end

local target=state.target
local quote=state.quotes[target]
local label=tierLabel(target)
local arrived=quote~=nil and not quote.none
local payable=arrived and quote.held>=quote.needed

show(el.max,false)
show(el.tierName,true)
show(el.button,true)
show(el.reagent,arrived)
show(el.mark,arrived)
setText(el.tierName,label)

local markName
if arrived then
markName=itemName(quote.tokenId)or T("AFF_UPG_MARKS")
el.reagent.spec.icon=GetItemIcon(quote.tokenId)
el.reagent.spec.count=countText(quote)
el.reagent.tokenId=quote.tokenId
el.reagent:Refresh()
setText(el.mark,markName)
end

local full=format(T("AFF_UPG_BUTTON"),label)
setText(el.button,full)
if el.button:TextWidth()>WIDTH-2*BUTTON_PAD then
setText(el.button,EbonBuilds.TextOr("AFF_UPG_BUTTON_SHORT",full))
end
el.button.spec.disabled=state.pending or not payable
el.button:Refresh()

local text=""
if state.result then
text=state.result
elseif quote and quote.none then
text=refusal()
elseif not arrived then
text=T("AFF_UPG_LOADING")
elseif not payable then
text=RED..format(T("AFF_UPG_MISSING"),quote.needed-quote.held,markName)..CLOSE
elseif EbonAPI.Toolbelt.Owned("anvil")~=true then
text=T("AFF_UPG_AVAILABLE")
end
setText(el.state,text)
show(el.state,text~="")
layout()
scheduleNames()
end

function UpgradeZone.Create(parent)
if state.zone then
return state.zone
end

state.zone=CreateFrame("Frame",nil,parent)
state.zone:SetWidth(WIDTH)
state.zone:SetHeight(HEIGHT)
state.el={}

place("title","heading",{text=T("AFF_UPG_TITLE"),width=WIDTH},0,0)
place("empty","text",{text=T("AFF_UPG_EMPTY"),width=WIDTH},0,0)
place("tile","icon",{size=TILE_SIZE,icon="Interface\\Icons\\INV_Misc_QuestionMark"},0,0)
place("name","text",{text="",width=NAME_WIDTH},TILE_SIZE+TILE_GAP,0)
place("choice","choice",{shape="segment",items=tierItems(0),onChange=onChoice},0,0)
state.el.choice:SetWidth(WIDTH)
state.el.marks={}
local gap=EbonAPI.Bricks.value("widgets.choice.segment.gap")
local each=floor((WIDTH-gap*3)/4)
for tier=1,MAX_TIER do
local mark=createKit("text",state.zone,{text="",width=each})
mark.text:SetJustifyH("CENTER")
mark:SetPoint("TOPLEFT",state.el.choice,"BOTTOMLEFT",(tier-1)*(each+gap),-4)
state.el.marks[tier]=mark
end
place("tierName","text",{text="",width=WIDTH,color="heading"},0,0)
place("reagent","icon",{size=REAGENT,icon="Interface\\Icons\\INV_Misc_QuestionMark",count=""},0,0)
place("mark","text",{text="",width=WIDTH-REAGENT-TILE_GAP},0,0)
place("button","button",{text="",width=WIDTH,disabled=true,onClick=engrave},0,0)
place("max","text",{text=T("AFF_UPG_MAX"),width=WIDTH},0,0)
place("state","text",{text="",width=WIDTH},0,0)

state.el.tierName.text:SetJustifyH("CENTER")
state.el.max.text:SetJustifyH("CENTER")
state.el.state.text:SetJustifyH("CENTER")

state.el.reagent:HookScript("OnEnter",function(self)
if self.tokenId then
GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
GameTooltip:SetHyperlink("item:"..self.tokenId)
GameTooltip:Show()
end
end)
state.el.reagent:HookScript("OnLeave",function()
GameTooltip:Hide()
end)
state.el.tile:EnableMouse(true)
state.el.tile:HookScript("OnEnter",function(self)
if state.slot and GetInventoryItemLink("player",state.slot)then
GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
GameTooltip:SetInventoryItem("player",state.slot)
GameTooltip:Show()
end
end)
state.el.tile:HookScript("OnLeave",function()
GameTooltip:Hide()
end)

local events=CreateFrame("Frame",nil,state.zone)
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:SetScript("OnEvent",onEquipmentChanged)

EbonAPI.Decoders.subscribe(516,onQuoteReply)
EbonAPI.Decoders.subscribe(517,onUpgradeReply)
EbonAPI:On("AFFIXES_CHANGED",function()
refresh()
end)

refresh()
return state.zone
end

function UpgradeZone.SetSlot(slot)
state.slot=slot
state.target=nil
state.result=nil
requestQuotes()
refresh()
end

function UpgradeZone.Refresh()
refresh()
end
