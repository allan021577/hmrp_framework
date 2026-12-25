-- Let the pause map zoom in further, so the postal numbers on it are easy to read
CreateThread(function()
    SetMapZoomDataLevel(0, 0.96, 0.9, 0.08, 0.0, 0.0)
    SetMapZoomDataLevel(1, 1.6, 0.9, 0.08, 0.0, 0.0)
    SetMapZoomDataLevel(2, 8.6, 0.9, 0.08, 0.0, 0.0)
    SetMapZoomDataLevel(3, 12.3, 0.9, 0.08, 0.0, 0.0)
    SetMapZoomDataLevel(4, 22.3, 0.9, 0.08, 0.0, 0.0)
end)

-- The vector minimap is blanked (stream/*.ydd), so the radar must stay at a zoom where it draws
-- the map textures; closer than that it shows nothing (see-through). The game resets the zoom,
-- so it is set every frame. Lower = closer: 1100 is the closest that still shows the textures.
local RADAR_ZOOM = 1100
CreateThread(function()
    while true do
        SetRadarZoom(RADAR_ZOOM)
        Wait(0)
    end
end)
