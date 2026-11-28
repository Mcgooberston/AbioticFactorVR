-- V224: where the game's see-through-walls outline goes for another VR player.
-- Their own body is hidden here and a copy with VR arms stands in. The game's
-- outline (Employee Locator; the outline on a player you look at) is drawn in
-- a pass of its own, so the hidden body still showed as an outline in the
-- game's pose next to the copy. This decides, per hidden part and per frame,
-- what to switch; the runtime does the switching. No engine calls here.
local M={SECONDS=10} -- how long the game's locator outline lasts (ToggleOutlineOverlay(1, 10.0))
-- h: our record for one hidden part (fields outline_twin, outline_until).
-- original_on / twin_on: the game's outline switch on the hidden part / on its copy.
-- twin_key: the copy's identity, nil when there is no copy.
-- Returns nil (nothing to do) or {original_off=, twin_on=, twin_off=, how=}.
function M.step(h,original_on,twin_on,twin_key,now,seconds)
    seconds=seconds or M.SECONDS
    if original_on then
        local act={original_off=true,how='game'}
        -- the game switches the copies on itself (they hang on the body like
        -- clothes). One it left out, or one we already look after, is ours.
        if twin_key~=nil and (not twin_on or h.outline_twin==twin_key) then
            act.twin_on=true;act.how='ours'
            h.outline_twin=twin_key;h.outline_until=now+seconds
        end
        return act
    end
    if h.outline_until and now>=h.outline_until then
        local act=nil
        if twin_key~=nil and h.outline_twin==twin_key then act={twin_off=true,how='ours ended'} end
        h.outline_until=nil;h.outline_twin=nil
        return act
    end
    return nil
end
-- Their own body comes back (they stopped sending, switch off): an outline the
-- GAME is showing on the copy moves back to the body; the game ends it there.
-- One we put on ourselves is not moved: nothing would ever take it off.
function M.give_back(h,twin_on,twin_key)
    return twin_key~=nil and twin_on==true and h.outline_twin==nil
end
return M
