Install
-------
Copy l4d2_csgo_movement.vpk into:
  Left 4 Dead 2/left4dead2/addons/

Enable it in the main menu Add-ons list, then start a campaign (listen server).
Console should print: [CSGO Movement] active
Chat: !csgo

What changed in 1.1
-------------------
Air spin-jumps were still L4D2: the survivor air move barely redirects, so
turning while holding A/D felt late and sticky. The jump crop also used 3D
speed, so the upward jump itself ate horizontal speed.

Now, in the air, survivors run Source AirAccelerate exactly:
  sv_airaccelerate 12
  wish cap 30
  accel uses the full wish speed (up to 250); the cap only limits how much
  of that 30 you do not already have along the key direction
The cap is NOT multiplied. A bigger cap is surf, not CS:GO. L4D2 samples
the mouse at 30 tick instead of 64, so a very fast spin is a little coarser
than matchmaking CS:GO, but the redirect itself is no longer L4D2's dead air.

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
ruleset. Air strafe uses the real 30 wish cap; it is not scaled up.
