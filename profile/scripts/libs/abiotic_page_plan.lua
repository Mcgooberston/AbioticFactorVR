-- V147: one tidy set of UEVR pages.
--   Public Page        - the essentials (recentre, seated / height, body, weapons, shield, magazine, resets)
--   HUD & Menus        - everything you see: floating HUD, wrist HUD, hotbar wheel, menus, pointer, PC, keyboard
--   Hands & Weapons    - hand fit, weapon fit, two-hand grip, weapon effects, haptics, tracking
--   Body, Arms & Suits - body, arms and elbows, suit hood
--   (Abiotic VR - Gameplay & Maintenance is shared out: HUD parts to HUD & Menus, the rest to Hands & Weapons)
-- Only where a control is SHOWN moves: every control keeps its id, its handler
-- and its saved value (saved with the page that made it), so nothing resets.
local M={}

M.PERF='afvr_view_perf'
M.HUD='afvr_view_hud'
M.HANDS='afvr_view_hands'
M.BODY='afvr_view_body'
M.MULTI='afvr_view_multi'
M.ADV='afvr_view_adv'

M.plan={
 views={
  -- V251: Performance first (frame rate, features to switch off, the monitor);
  -- Multiplayer on its own; Advanced holds the fine tuning nobody needs to play.
  {id=M.PERF,label='Performance'},
  {id=M.HUD,label='HUD & Menus'},
  {id=M.HANDS,label='Hands & Weapons'},
  {id=M.BODY,label='Body, Arms & Suits'},
  {id=M.MULTI,label='Multiplayer'},
  {id=M.ADV,label='Advanced'},
 },
 rules={
  -- the Public Page keeps its own sections, except the HUD ones
  -- V251: the start page keeps the basics (reset, recentre, turning, seated / height, controllers,
  -- body and feel, weapons, resets); everything else goes to the tab it belongs on
  afvr_v100_start_here={top='keep',default='keep',
   sections={afvr_v111_sec_menus=M.HUD,afvr_v111_sec_wrist=M.HUD,afvr_v228_sec_tablet=M.HUD,afvr_v251_sec_kb=M.HUD,
    afvr_v205_sec_perf=M.PERF,afvr_v251_sec_features=M.PERF,afvr_v251_sec_monitor=M.PERF,
    afvr_v181_sec_share=M.MULTI,
    afvr_v124_sec_shield=M.HANDS,afvr_v129_sec_mag=M.HANDS,afvr_v113_sec_adjust=M.HANDS},
   priorities={afvr_v228_sec_tablet=5,afvr_v111_sec_menus=10,afvr_v111_sec_wrist=20,afvr_v251_sec_kb=57,
    afvr_v205_sec_perf=10,afvr_v251_sec_features=20,afvr_v251_sec_monitor=30,
    afvr_v181_sec_share=10,
    afvr_v113_sec_adjust=5,afvr_v124_sec_shield=6,afvr_v129_sec_mag=7}},
  -- old "Public Controls": pointer / visual / repair to HUD, haptics to Hands & Weapons
  abiotic_jbusfield_v23_2_quick_settings={top='drop',default=M.HUD,priority=40,
   sections={afjb_quick_haptics_tree_v23811=M.HANDS}},
  -- the wrist HUD page (every wrist HUD part, outlines, presets)
  abiotic_jbusfield_hud_v22_arm_wrist_profiles={whole=M.HUD,wrap='WRIST HUD PARTS (placement, visibility, outlines)',priority=30},
  -- the advanced menu pointer page
  abiotic_jbusfield_hud_v23_cleanup_pointer={whole=M.ADV,wrap='MENU POINTER: fine tuning',priority=30},
  -- hands and weapons
  abiotic_v38_29_20_independent_hands={whole=M.HANDS,wrap='HAND FIT (left / right hand position)',priority=10},
  abiotic_jbusfield_hands_v19_per_weapon_melee_ammo_fix={whole=M.ADV,wrap='WEAPON DEFAULTS (melee and ammo counter)',priority=20},
  abiotic_jbusfield_v23_1_per_weapon_calibration={whole=M.ADV,wrap='PER-WEAPON PROFILES (each weapon\'s saved fit)',priority=10},
  -- the old "Dev only - Two-hand grip & Pointing" page
  ['Abiotic VR - Two-hand grip & Pointing']={top=M.HANDS,default=M.HANDS,priority=30,
   sections={afvr_v93_sec_point=M.HUD,afvr_v94_sec_pointer=M.HUD,afvr_v94_sec_pc=M.HUD,afvr_v102_sec_kb=M.HUD},
   priorities={afvr_v93_sec_point=50,afvr_v94_sec_pointer=50,afvr_v94_sec_pc=55,afvr_v102_sec_kb=56}},
  -- the old "Dev only - Body, Arms & Suits" page
  ['Abiotic VR - Body, Arms & Suits']={top=M.BODY,default=M.BODY,priority=10},
  -- V147: the companion's "Gameplay & Maintenance" page: wrist HUD / reticle to HUD & Menus,
  -- melee, reload, weapon behaviour and profiles to Hands & Weapons (its old header text is dropped)
  ['Abiotic VR - Gameplay & Maintenance']={top='drop',default=M.HANDS,priority=40,
   sections={afvr_v38_hud_tree=M.HUD,afvr_v38_reticle_tree=M.HUD},
   priorities={afvr_v38_hud_tree=35,afvr_v38_reticle_tree=58}},
 },
}

function M.apply(configui,log)
 if type(configui.setPagePlan)~='function' then return false end
 configui.setPagePlan(M.plan)
 if log then log('UEVR PAGES: Start Here | Performance | HUD & Menus | Hands & Weapons | Body, Arms & Suits | Multiplayer | Advanced (controls keep their saved values)') end
 return true
end

return M
