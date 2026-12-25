Install
-------
Copy l4d2_csgo_movement.vpk into:
  Left 4 Dead 2/left4dead2/addons/

Enable it in the main menu Add-ons list, then start a campaign (listen server).
Console should print: [CSGO Movement] active
Chat: !csgo

What changed in 1.2
-------------------
Jump-peeks still could not come back. CS:GO spends the 30 wish cap once
per command. At 64 tick that is about 1920 units/second of air redirect.
L4D2 is 30 tick, so the same cap only bought about half of that, and the
arc died before you could swing out and return.

The cap is now multiplied by dt*64. One server frame has the same turn
budget as a 64-tick CS:GO frame. Acceleration stays 12 * wish speed * dt,
so holding one direction does not turn into surf. A/D is read from both
the button mask and m_nButtons.

On the ground, the script asks the engine to drop sv_friction and
sv_accelerate, then applies CS:GO itself: friction 5.2, stopspeed 80,
accelerate 5.5. Old sideways speed bleeds off instead of smearing, and you
are not hard-clamped by the stamina maxspeed (that clamp is what felt like
mud). Stamina still squares into the wish speed and still cuts jump height.

If the engine refuses those cvars, friction is put back so infected do not
ice-skate. Air strafe stays on. Ground then only bleeds the sideways
leftover while you hold a direction. !csgo ground shows which one you got.

Bunnyhop crop is horizontal only, and it runs before the jump impulse.
1.1x of run speed (250, or 260 on adrenaline, duck x0.34). !csgo bhop
turns the crop off.

Left alone: ladders, noclip, waist-deep water, incapacitated, ledge hang,
smoker/hunter/charger/jockey pins.

Chat
----
!csgo
!csgo on
!csgo off
!csgo bhop
!csgo ground
!csgo limp

If nothing loads (another addon replaced director_base_addon.nut), add this
line to the existing scripts/vscripts/director_base_addon.nut:

IncludeScript("csgo_movement")

Or in console, as host:

script_execute csgo_movement

Source note
-----------
Workshop items 3682269827 and 3760744116 ("march 15") are not publicly
downloadable. This is not a copy of that Lua. It is Valve's CS:GO movement
ruleset. The 30 wish cap is scaled by dt*64 so 30-tick jump-peeks turn
like 64-tick CS:GO. It is not a surf airaccel.
