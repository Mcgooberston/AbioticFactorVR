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
-- V298: an outline that LASTS (a worn Player Tracker: no 10 s end). The game switched it on
-- once; we took the switch off their hidden body, so nothing told us it was still wanted and
-- our copy's outline ended after 10 s - only the parts we never hide (their backpack) stayed
-- outlined. Those parts are the witness: every POLL seconds the runtime looks for a part of
-- theirs that is not hidden and not a copy and that the game has outlined in this colour.
-- o: kept per player {number=, until=, seen=}. witness: true / false. Returns
-- 'extend' (keep every copy outlined: set its end to o.until), 'end' (the witness was there
-- and is gone: the game ended it - end now), or nil (no witness ever: the 10 s rule stands).
M.POLL=1.0
function M.watch(o,witness,now,seconds)
    seconds=seconds or M.SECONDS
    if witness then
        o.seen=true;o.until_=now+seconds
        return 'extend'
    end
    if o.seen then o.seen=nil;o.until_=now;return 'end' end
    return nil
end
-- Their own body comes back (they stopped sending, switch off): an outline the
-- GAME is showing on the copy moves back to the body; the game ends it there.
-- One we put on ourselves is not moved: nothing would ever take it off.
function M.give_back(h,twin_on,twin_key)
    return twin_key~=nil and twin_on==true and h.outline_twin==nil
end
return M
