-- V93: tidy the mod's UEVR menu pages by folding long flat runs of controls
-- into collapsible sections that start closed.
--
-- What it does NOT do, on purpose:
--  * no control is removed, renamed or moved to another page;
--  * no widget id and no saveFile changes, so every saved value still loads
--    (ConfigUI stores values per page, by widget id);
--  * no handler changes: a section is two extra layout rows (tree_node and
--    tree_pop) around rows that are already there.
--
-- It runs once at script start, on the finished page list, just before the
-- pages are handed to ConfigUI. If anything about a page is not as expected
-- (a control it looks for is missing, a range would cross an existing
-- section), that one section is skipped and the page is left as it was.
local M={}
local function is_node(row)
 local t=row.widgetType
 return t=='tree_node' or t=='tree_node_ptr_id' or t=='tree_node_str_id'
end
-- Depth of every row: how many sections it is inside. A tree_pop row has the
-- depth of the tree_node it closes. nil if the layout is not balanced.
function M.depths(layout)
 local out,depth={},0
 for i,row in ipairs(layout) do
  if type(row)~='table' then return nil end
  if row.widgetType=='tree_pop' then depth=depth-1 end
  if depth<0 then return nil end
  out[i]=depth
  if is_node(row) then depth=depth+1 end
 end
 if depth~=0 then return nil end
 return out
end
-- key: {id='widget id'} or {text='start of a text row label'}.
local function find(layout,key)
 if type(key)~='table' then return nil end
 for i,row in ipairs(layout) do
  if key.id~=nil then
   if row.id==key.id then return i end
  elseif key.text~=nil then
   if row.widgetType=='text' and type(row.label)=='string' and row.label:sub(1,#key.text)==key.text then return i end
  end
 end
 return nil
end
local function has_id(layout,id)
 for _,row in ipairs(layout) do if row.id==id then return true end end
 return false
end
-- Wrap rows from..to (inclusive) in one closed section. Returns true, or
-- false and the reason; the layout is unchanged on false.
function M.wrap(layout,section)
 if type(section)~='table' or type(section.id)~='string' or type(section.label)~='string' then return false,'bad section' end
 if has_id(layout,section.id) then return false,'already present' end
 local depth=M.depths(layout)
 if not depth then return false,'layout not balanced' end
 local a,b=find(layout,section.from),find(layout,section.to)
 if not a then return false,'first row not found' end
 if not b then return false,'last row not found' end
 if b<a then return false,'rows out of order' end
 -- A "same line" row glues the next row to the previous one: keep them together.
 while layout[b+1] and layout[b+1].widgetType=='same_line' and layout[b+2] and not is_node(layout[b+2]) and layout[b+2].widgetType~='tree_pop' do b=b+2 end
 if layout[a-1] and layout[a-1].widgetType=='same_line' then return false,'starts in the middle of a line' end
 if layout[a].widgetType=='tree_pop' or layout[a].widgetType=='same_line' then return false,'cannot start there' end
 local net=0
 for i=a,b do
  if depth[i]<depth[a] then return false,'crosses an existing section' end
  if is_node(layout[i]) then net=net+1 elseif layout[i].widgetType=='tree_pop' then net=net-1 end
 end
 if net~=0 or depth[b]~=depth[a] then return false,'crosses an existing section' end
 table.insert(layout,b+1,{widgetType='tree_pop'})
 table.insert(layout,a,{widgetType='tree_node',id=section.id,label=section.label,initialOpen=false})
 return true
end
-- One page. Works on a copy and only writes it back (into the same table) if
-- every original row is still there, once, in the same order.
function M.apply_panel(panel,spec,log)
 local layout=panel and panel.layout
 if type(layout)~='table' or type(spec)~='table' then return 0,0 end
 if not M.depths(layout) then
  if log then log('MENU SECTIONS: page left as it is (its sections are not balanced) | page='..tostring(panel.panelLabel)) end
  return 0,0
 end
 local copy={}
 for i,row in ipairs(layout) do copy[i]=row end
 local added,skipped=0,0
 for _,section in ipairs(spec.sections or {}) do
  local ok,why=M.wrap(copy,section)
  if ok then added=added+1
  elseif why=='already present' or (section.optional and (why=='first row not found' or why=='last row not found')) then
   -- done on an earlier pass, or rows that another script adds later
  else
   skipped=skipped+1
   if log then log('MENU SECTIONS: section skipped | page='..tostring(panel.panelLabel)..' | section='..tostring(section.label)..' | reason='..tostring(why)) end
  end
 end
 -- Verify before touching the real page.
 local ours={}
 for _,section in ipairs(spec.sections or {}) do ours[section.id]=true end
 local at,good=1,M.depths(copy)~=nil
 if good then
  local i=1
  while i<=#copy do
   local row=copy[i]
   if is_node(row) and ours[row.id] and row~=layout[at] then
    -- one of ours: its tree_pop is checked by the depth test above
   elseif row.widgetType=='tree_pop' and row~=layout[at] then
    -- the pop that belongs to one of ours
   else
    if row~=layout[at] then good=false;break end
    at=at+1
   end
   i=i+1
  end
  if at~=#layout+1 then good=false end
 end
 if not good then
  if log then log('MENU SECTIONS: page left as it is (check failed) | page='..tostring(panel.panelLabel)) end
  return 0,skipped+added
 end
 for i=#layout,1,-1 do layout[i]=nil end
 for i,row in ipairs(copy) do layout[i]=row end
 -- Section titles only (never saved, never looked up): tell two sections
 -- that were given the same title apart.
 for _,row in ipairs(layout) do
  local title=is_node(row) and spec.titles and spec.titles[row.id]
  if title then row.label=title end
 end
 local closed=0
 if spec.close_all then
  for _,row in ipairs(layout) do
   if is_node(row) and row.initialOpen~=false then row.initialOpen=false;closed=closed+1 end
  end
 end
 return added,skipped,closed
end
-- Pages are matched by saveFile, else id, else label.
M.SPEC={
 -- Abiotic VR - Public Controls
 abiotic_jbusfield_v23_2_quick_settings={close_all=true,sections={
  {id='afvr_v93_sec_public_compare',label='COMPARISON (advanced)',from={id='afjb_v382959_original_item_shading'},to={id='afjb_v382959_original_item_shading'}}}},
 -- Advanced - Weapon Defaults
 abiotic_jbusfield_hands_v19_per_weapon_melee_ammo_fix={close_all=true,sections={
  {id='afvr_v93_sec_wd_ranged',label='RIGHT HAND, RANGED WEAPONS & RETICLE',from={text='WEAPONS - '},to={id='afjb_v2385_reset_reticle_scale'}},
  {id='afvr_v93_sec_wd_melee',label='MELEE WEAPONS (normal, hatchet / axe, laser katana)',from={id='afjb_v2_melee_location'},to={id='afjb_v20_reset_laser_katana_rotation'}},
  {id='afvr_v93_sec_wd_maint',label='A BUTTON, FULL RESET & DIAGNOSTICS',from={id='afjb_v3_restore_a'},to={id='afjb_log'}}}},
 -- Advanced - Per-Weapon Profiles
 abiotic_jbusfield_v23_1_weapon_editor_ui={close_all=true},
 -- Wrist HUD
 -- The companion script hands its wrist rows over after the core has built
 -- this page, so those sections are optional on the first pass.
 abiotic_jbusfield_hud_v22_arm_wrist_profiles={close_all=true,
  titles={afjb_v382960_wrist_tools_1='PLACEMENT: WATCH, HOTBAR, COLD / HOT, AMMO',afjb_v382960_wrist_tools_2='WHAT IS SHOWN: PRESETS, PARTS, OUTLINES'},
  sections={
  {id='afvr_v93_sec_wrist_5',label='PRESETS & CONTEXT',from={id='afvr_v384_context_hud'},to={id='afvr_v382_hud_full'},optional=true},
  {id='afvr_v93_sec_wrist_6',label='SHOW / HIDE EACH PART',from={id='afvr_v382_hud_hotbar'},to={id='afvr_v382_hud_subtitles'},optional=true},
  {id='afvr_v93_sec_wrist_7',label='ADJUSTMENT OUTLINES',from={id='afvr_v38_outline_hotbar'},to={id='afvr_v38_outline_subtitles'},optional=true},
  {id='afvr_v93_sec_wrist_about',label='ABOUT THIS PAGE',from={text='V22 moves each LIVE gameplay HUD panel'},to={text='Each component below has its own cyan'}},
  {id='afvr_v93_sec_wrist_1',label='WATCH',from={id='afjb_v382961_snap_watch'},to={id='afjb_v20_reset_watch_face_rotation'}},
  {id='afvr_v93_sec_wrist_2',label='HOTBAR',from={id='afjb_v3_wrist_hotbar'},to={id='afjb_v20_reset_hotbar_scale'}},
  {id='afvr_v93_sec_wrist_3',label='COLD / HOT',from={id='afjb_v5_wrist_temperature'},to={id='afjb_v20_reset_temperature_scale'}},
  {id='afvr_v93_sec_wrist_4',label='AMMO',from={id='afjb_v5_wrist_ammo'},to={id='afjb_v19_reset_ammo'}}}},
 -- Advanced - Menu Pointer
 abiotic_jbusfield_hud_v23_cleanup_pointer={close_all=true,sections={
  {id='afvr_v93_sec_pointer_about',label='ABOUT THIS PAGE',from={text='Body Diagram placement is now'},to={text='The shared W_PlayerHUD_Main stays native'}}}},
 -- Hands - Simple Fit
 abiotic_v38_29_20_independent_hands={close_all=true},
 -- Abiotic VR - Gameplay & Maintenance (no saveFile: matched by label)
 ['Abiotic VR - Gameplay & Maintenance']={close_all=true},
}
function M.spec_for(panel)
 if type(panel)~='table' then return nil end
 if panel.panelLabel and panel.panelLabel:sub(1,11)=='Dev only - ' and M.SPEC[panel.panelLabel:sub(12)] then return M.SPEC[panel.panelLabel:sub(12)] end
 return (panel.saveFile and M.SPEC[panel.saveFile]) or (panel.id and M.SPEC[panel.id]) or (panel.panelLabel and M.SPEC[panel.panelLabel]) or nil
end
-- V100: every tuning page is marked "Dev only"; friends use the one page
-- "Abiotic VR - START HERE". The page keeps its identity (and so its saved
-- values): a page known only by its title gets that title as its id first.
M.DEV='Dev only - '
function M.dev_label(panel)
 if type(panel)~='table' or type(panel.panelLabel)~='string' then return false end
 if panel.panelLabel:sub(1,#M.DEV)==M.DEV or panel.id=='afvr_v100_start_here' then return false end
 if (panel.saveFile==nil or panel.saveFile=='') and (panel.id==nil or panel.id=='') then panel.id=panel.panelLabel end
 panel.panelLabel=M.DEV..panel.panelLabel
 return true
end
function M.apply(panels,log)
 local pages,added,skipped,closed=0,0,0,0
 for _,panel in ipairs(panels or {}) do
  local spec=M.spec_for(panel)
  M.dev_label(panel)
  if spec then
   local ok,a,s,c=pcall(M.apply_panel,panel,spec,log)
   if ok then pages=pages+1;added=added+(a or 0);skipped=skipped+(s or 0);closed=closed+(c or 0)
   elseif log then log('MENU SECTIONS: page left as it is | page='..tostring(panel.panelLabel)..' | error='..tostring(a)) end
  end
 end
 if log then log(string.format('MENU SECTIONS: pages=%d | sections_added=%d | sections_skipped=%d | sections_now_closed_at_start=%d | controls_removed=0 | ids_changed=0',pages,added,skipped,closed)) end
 return added,skipped,closed
end
return M
