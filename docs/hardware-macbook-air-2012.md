# MacBook Air 2012 (MacBookAir5,1 and MacBookAir5,2)

Igor Linux detects these models by their DMI name. Other computers are not changed.

- `igor-macbook-power.service` runs at boot, when the charger is connected or
  removed, and when the power mode changes. On battery it lets the audio and
  management controllers sleep, groups disk writes every 15 seconds, and turns
  off the NMI watchdog. Unsaved system data can be up to 15 seconds old after a
  sudden power loss.
- power-profiles-daemon has no driver for this processor. On battery, Power
  saving therefore turns Turbo Boost off (1.7 GHz maximum) and Balanced keeps it.
- Automatic game detection is off. The Game mode switch still works by hand.
- After 2 idle minutes on battery the display dims, and after 10 it sleeps, unless
  Keep awake is on.
- New installs use Broadcom's `wl` Wi-Fi driver (`broadcom-wl-dkms`). On an existing
  install, run `sudo pacman -S --needed broadcom-wl-dkms linux-zen-headers linux-lts-headers`
  and restart. The card is then named `wlp2s0`; if a saved network does not connect, forget it
  and join again.
- 2.4 GHz was faster than 5 GHz in testing, so joining a network that has both saves
  2.4 GHz for it. The first join may reconnect once. Networks with only 5 GHz or a weak
  2.4 GHz signal are left alone, and so is a band you set yourself. To choose 5 GHz, run
  `nmcli connection modify "NETWORK" 802-11-wireless.band a`.
- New installs include `libva-intel-driver`, which decodes H.264 video on the graphics chip,
  and `vlc-plugin-ffmpeg`, which VLC needs to play H.264. On an existing install, run
  `sudo pacman -S --needed libva-intel-driver vlc-plugin-ffmpeg` and restart Brave and VLC.
  This chip cannot decode VP9 or AV1.
- Previous values return when the charger is connected.
- F1/F2 change the display and F5/F6 the keyboard light. The lowest
  display level turns the screen light off; press F2 to turn it back on.

Undo the current changes with `sudo /usr/lib/spectrumos/macbook-power restore`.
Turn the profile off permanently with
`sudo systemctl mask igor-macbook-power.service igor-macbook-power.path`.
