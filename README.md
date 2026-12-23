# Last Beam

A screen saver for LG webOS TVs with
[Glasshouse](https://github.com/rorygallagher2024/glasshouse): deep, dark water
with the last of the daylight reaching down into it. It goes with the
[Abyss](https://github.com/razas-mvp/glasshouse-abyss) launcher.

![Last Beam: rays of teal light reaching down into black water, with small flakes drifting through them](preview.jpg)

- The beam is a bundle of rays that gather, part and go out. It drifts from side
  to side over about three and a half minutes, and leans as it goes.
- Now and then a second, fainter beam shows on the other side.
- Flakes sink slowly through the water and light up inside the beam.
- Every four minutes the light fades out, rests a few seconds in the dark, and
  comes back somewhere else.

It is mostly black, nothing stays in one place, and every start is at another
point in the cycle, to be kind to OLED panels. It has no sound and does not use
the network. At 65% brightness and below it draws a dimmer picture for dark
rooms.

## Installing

Last Beam is written for webOS 4 and later. In the Glasshouse dashboard open
**Screensaver → Community screen savers → Install from a GitHub link or .zip
URL** and give it `https://github.com/razas-mvp/glasshouse-last-beam`. Then pick
**Last Beam** in the list.

Or copy it over SSH:

```
ssh root@<tv-ip> mkdir -p /var/lib/tvweb/screensavers/last-beam
scp saver.json main.qml noise.png preview.jpg root@<tv-ip>:/var/lib/tvweb/screensavers/last-beam/
```

After a change, pick it again in the dashboard: Glasshouse runs a copy.

## Working on it

- `main.qml` is all of it. One shader draws the light at 960×540, scaled to the
  screen; another places 770 flakes in a single mesh. The JavaScript only moves
  the clock on, 30 times a second. The speeds and strengths are in `move()`.
- `noise.png` is the seamless noise the rays are made from, drawn by
  `node tools/noise.js`.
- `tools/preview.py` runs it on a computer, or photographs it with
  `--shot out.png 700` (seconds in); `--dim` shows the dim picture. It needs
  Qt 5: `pip install PyQt5`.
- `tools/build.sh` runs Glasshouse's own check, from `../glasshouse`, and packs
  `dist/last-beam-<version>.zip` for a release. Raise `version` in `saver.json`
  with each one.

## License

MIT
