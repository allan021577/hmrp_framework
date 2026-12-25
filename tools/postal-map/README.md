# Postal map generator

Builds `resources/[hmrp]/hmrp-postals` data from GTA V's vehicle road network:
`html/map.jpg` (the map image), `html/postals.json` (postals and district labels, for the map screen)
and `shared/postals.lua` (postals, for the Lua scripts).

Road and district data come from the public GTA V data dumps
(https://github.com/DurtyFree/gta-v-data-dumps: `nodes.zip` and `zones.json`).

```sh
pip install numpy scipy pillow
# download nodes.zip and zones.json from the repository above, unzip nodes.zip
python3 extract.py nodes.json roads.npz
python3 gen.py roads.npz zones.json out/
```

Then copy `out/map.jpg` and `out/postals.json` to `hmrp-postals/html/` and regenerate
`shared/postals.lua` from `postals.json` (one `{ 'code', x, y },` line per postal).

Tuning in `gen.py`:
- spacing: `r = np.clip(520 - ..., 170, 520)`: 170 m apart in dense streets, up to 520 m in the countryside
- numbering: 300 m bands from south to north, west to east inside a band, starting at 100
- colours of land, water and road types near `# base image`

Changing the spacing or numbering changes every code: do it before players learn them.
