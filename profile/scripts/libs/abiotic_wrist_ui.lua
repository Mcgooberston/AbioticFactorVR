local M={}
local function wrist_id(id)
    if not id then return false end
    if id:find('watch',1,true) then return true end
    if id:match('^afjb_') then
        return id:find('hotbar',1,true) or id:find('temperature',1,true) or id:find('ammo',1,true)
            or id:find('body_',1,true) or id=='afjb_v19_reset_ammo' or id=='afjb_quick_hud_opacity'
    end
    return id=='afvr_v33_reset_hud' or id=='afvr_v384_context_hud' or id=='afvr_v386_context_hud_mode'
        or id=='afvr_v381_context_ammo' or id:match('^afvr_v382_hud_') or id:match('^afvr_v38_outline_')
end
function M.consolidate(panels,json,log)
    local prior=M.destination
    for _,p in ipairs(panels) do
        if p.id=='abiotic_jbusfield_hud_v22_arm_wrist_profiles' then M.destination=p;p.panelLabel='Wrist HUD' end
    end
    local destination=M.destination;if not destination then return end
    local path=destination.saveFile..'.json'
    local function read(file) local ok,v=pcall(json.load_file,file);return ok and type(v)=='table' and v or {} end
    local target=json and read(path) or {};local changed=false
    local existing={};for _,row in ipairs(destination.layout) do if row.id then existing[row.id]=true end end
    local add={};local count=0
    for _,p in ipairs(panels) do
        if p~=destination then
            local source=json and read((p.saveFile or p.id or p.panelLabel or "configui")..'.json') or {}
            local kept={};local skippingQuick=false;local skippingPhysical=false;local skippingLegacy=false
            for _,row in ipairs(p.layout or {}) do
                if row.id=='afjb_quick_wrist_tree' then skippingQuick=true end
                if row.widgetType=='tree_node' and row.label and row.label:find('WRIST HUD',1,true) and row.id~='afjb_quick_wrist_tree' then skippingPhysical=true end
                if row.widgetType=='text' and row.label and row.label:find('WATCH - body',1,true) then skippingLegacy=true end
                if row.id=='afjb_v3_restore_a' then skippingLegacy=false end
                if wrist_id(row.id) then
                    -- Quick mirrors are redundant; canonical controls already
                    -- exist. Context/preset functions are retained on Wrist HUD.
                    if not row.id:match('^afjb_quick_') or row.id=='afjb_quick_hud_opacity' then
                        if not existing[row.id] then
                            existing[row.id]=true;add[#add+1]=row;count=count+1
                            if target[row.id]==nil and source[row.id]~=nil then target[row.id]=source[row.id];changed=true end
                        end
                    end
                elseif not skippingQuick and not skippingPhysical and not skippingLegacy then kept[#kept+1]=row end
                if row.widgetType=='tree_pop' then skippingQuick=false;skippingPhysical=false end
            end
            p.layout=kept
        end
    end
    if count>0 then
        M.sequence=(M.sequence or 0)+1
        destination.layout[#destination.layout+1]={widgetType='tree_node',id='afjb_v382960_wrist_tools_'..(M.sequence or 1),label='WATCH / VISIBILITY / PRESETS',initialOpen=false}
        for _,row in ipairs(add) do destination.layout[#destination.layout+1]=row end
        destination.layout[#destination.layout+1]={widgetType='tree_pop'}
    end
    if changed and json then
        local backup='abiotic_v38_29_60_wrist_ui_before_move.json'
        local found,saved=pcall(json.load_file,backup)
        local ok,result=true,nil
        if not found or type(saved)~='table' then ok,result=pcall(json.dump_file,backup,read(path),4) end
        if ok and result~=false then
            ok,result=pcall(json.dump_file,path,target,4)
            if not ok or result==false then log('WRIST UI: settings migration save failed') end
        else log('WRIST UI: backup failed; saved file unchanged') end
    end
    if prior and count>0 then require('libs/configui').updatePanel(destination) end
    log('WRIST UI: consolidated controls='..count..'; page=Wrist HUD')
end
return M
