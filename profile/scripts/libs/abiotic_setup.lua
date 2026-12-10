-- V296: first-time setup - a short guided walk through the few choices every player has to
-- make, at the top of "Start Here". Pure logic: the steps and what each answer sets (as
-- {id of an existing setting on the page, value} pairs, or a named action the adapter does).
-- Nothing here is new behaviour: each answer presses a control that already exists.
local M={}
M.VERSION='V296'
M.STEPS={
 {key='stance',text='STEP 1 of 4 - HOW YOU PLAY. Get into the position you will play in, stand (or sit) up straight and look straight ahead. Then choose:',
  a={label='I play STANDING',set={{'afvr_v107_seated',false}},act={'recentre','standing'}},
  b={label='I play SEATED',set={{'afvr_v107_seated',true}},act={'recentre','standing'}}},
 {key='turn',text='STEP 2 of 4 - TURNING with the right stick:',
  a={label='Turn in STEPS (easiest on the stomach)',set={{'afvr_v100_snap',true}}},
  b={label='Turn SMOOTHLY',set={{'afvr_v100_snap',false}}}},
 {key='menus',text='STEP 3 of 4 - MENUS. How do you want to use the game\'s menus?',
  a={label='POINT and click with my right hand',set={{'afvr_v199_pointer',true}}},
  b={label='STICKS and buttons, like a gamepad',set={{'afvr_v199_pointer',false}}}},
 {key='picture',text='STEP 4 of 4 - PICTURE. You can change this any time under Performance.',
  a={label='SHARPER picture (needs a strong PC)',set={{'afvr_v205_graphics',2}}},
  b={label='SMOOTHER: more frames per second',set={{'afvr_v205_graphics',4}}}},
}
M.DONE_TEXT='Setup done. Everything can be changed below and on the other tabs. Close this menu and play.'
M.AGAIN='Run the first-time setup again'
-- state: {step=1..#STEPS+1, done=bool}. Missing / damaged state = start at step 1.
function M.state(s)
 if type(s)~='table' then s={} end
 local step=math.floor(tonumber(s.step) or 1)
 if step<1 then step=1 end
 if step>#M.STEPS+1 then step=#M.STEPS+1 end
 return {step=step,done=s.done==true or step>#M.STEPS,answers=type(s.answers)=='table' and s.answers or {}}
end
-- what the page shows now: text, label_a, label_b (labels nil when done)
function M.view(s)
 s=M.state(s)
 if s.done then return M.DONE_TEXT,nil,nil end
 local st=M.STEPS[s.step]
 return st.text,st.a.label,st.b.label
end
-- the player pressed A or B: returns the new state, the settings to press, the actions to do
function M.answer(s,which)
 s=M.state(s)
 if s.done then return s,{},{} end
 local st=M.STEPS[s.step]
 local choice=(which=='b') and st.b or st.a
 s.answers[st.key]=(which=='b') and 'b' or 'a'
 s.step=s.step+1
 s.done=s.step>#M.STEPS
 return s,choice.set or {},choice.act or {}
end
function M.restart() return {step=1,done=false,answers={}} end
return M
