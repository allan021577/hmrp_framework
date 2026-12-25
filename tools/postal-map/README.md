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

Then copy `out/map.jpg`, `out/postals.json` and `out/streets.json` (made by `streets.py`, below) to `hmrp-postals/html/` and regenerate
`shared/postals.lua` from `postals.json` (one `{ 'code', x, y },` line per postal).

## Pause map and minimap textures (hmrp-postalmap)

`gen.py` also writes `out/land.npz`. Then:

```sh
pip install etcpak
python3 streets.py roads.npz out/postals.json out/streets.json        # street name placements (also used by the F5 map)
python3 tiles.py roads.npz out/land.npz out/postals.json out/streets.json tiles/ raw/zones.json   # 6 tiles of 3072 px + a 128 px overview
# gen.py and tiles.py share ocean.py (water) and terrain.py (land: relief from road heights + ground cover by district; cached in out/terrain.npz, delete it after changing terrain.py)
python3 build_ytd.py tiles/ ../../resources/[hmrp]/hmrp-postalmap/stream out/stream/
```

`build_ytd.py` uses the existing `minimap_*.ytd` files only as a layout (one DXT5 texture per file),
replaces all their pixels, and writes the new files to `out/stream/`. Copy those back into
`hmrp-postalmap/stream/`. The game's texture grid is fixed: 2 columns x 3 rows of 3072 px
(`minimap_ROW_COL`), covering x -4140 to 4860 and y -5100 to 8400 (1.465 m per pixel).

Tuning in `gen.py`:
- spacing: `r = np.clip(520 - ..., 170, 520)`: 170 m apart in dense streets, up to 520 m in the countryside
- numbering: 300 m bands from south to north, west to east inside a band, starting at 100
- colours of land, water and road types near `# base image`

Changing the spacing or numbering changes every code: do it before players learn them.
