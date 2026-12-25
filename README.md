# L4D2 CS:GO Movement

Left 4 Dead 2 VScript addon. Survivor air strafe uses CS:GO AirAccelerate (accel 12). The 30 wish cap is scaled by `dt * 64` so a 30-tick server can jump-peek like 64-tick CS:GO. Ground uses friction 5.2 and accelerate 5.5 when the engine releases those cvars.

Prebuilt addon: [`l4d2_csgo_movement.vpk`](l4d2_csgo_movement.vpk)

Copy that file to `Left 4 Dead 2/left4dead2/addons/`, enable it, start a listen server. Chat: `!csgo`

## Rebuild

```bash
python pack_vpk.py addon l4d2_csgo_movement.vpk
```

## Commands

- `!csgo` status
- `!csgo on` / `!csgo off`
- `!csgo bhop` toggle the 1.1x horizontal speed crop
- `!csgo ground` toggle scripted ground
- `!csgo limp` cap speed at 150 under 40 HP

See [addon/README.txt](addon/README.txt).
