Config = {}

Config.ServerName = 'Hailmary RP'

-- What plain text (no /command) does: 'looc' (local out of character), 'ooc' (global) or 'off'
Config.PlainText = 'looc'

-- Proximity ranges in metres (players in another routing bucket never see it)
Config.Range = {
    me = 20.0, ['do'] = 20.0, try = 20.0, roll = 20.0, looc = 20.0, whisper = 3.0, shout = 40.0,
}

-- /me and /do (and /try, /roll) also float above the player's head
Config.Overhead = {
    Enabled = true,
    Duration = 7000,       -- ms
    DrawDistance = 18.0,   -- metres
}

Config.MaxLength = 256      -- characters per message
Config.MessageCooldown = 750 -- ms between any two messages from one player
Config.OOCCooldown = 10     -- seconds between global /ooc messages from one player (admins exempt)
Config.Advert = { Cost = 100, Account = 'bank', Cooldown = 60 }

-- ACE permission for staff commands (/staff, /announce, /clearall, /toggleooc) and for seeing /report.
-- server.cfg already has: add_ace group.admin hmrp.admin allow
Config.StaffAce = 'hmrp.admin'

-- Chat window when closed: 'auto' (shows on new messages, fades after FadeAfter ms), 'always' or 'off'.
-- Players can change their own with /chatmode (saved per player).
Config.DefaultMode = 'auto'
Config.FadeAfter = 10000

-- Suggestions shown while typing
Config.Suggestions = {
    { '/me', 'Describe what your character does', { { 'action', 'e.g. opens the car door' } } },
    { '/do', 'Describe the scene or the result of an action', { { 'description', 'e.g. The door is locked' } } },
    { '/try', 'Attempt an action: 50% chance it succeeds', { { 'action', 'e.g. pick the lock' } } },
    { '/roll', 'Roll dice for everyone nearby', { { 'dice', 'Sides (default 6), or e.g. 2d20' } } },
    { '/whisper', 'Say something very quietly (3 m)', { { 'message', '' } } },
    { '/shout', 'Shout something (40 m)', { { 'message', '' } } },
    { '/looc', 'Local out of character chat (20 m)', { { 'message', '' } } },
    { '/ooc', 'Global out of character chat', { { 'message', '' } } },
    { '/pm', 'Private out of character message', { { 'id', 'Player ID' }, { 'message', '' } } },
    { '/r', 'Reply to your last private message', { { 'message', '' } } },
    { '/ad', 'Post an advert to everyone ($' .. Config.Advert.Cost .. ')', { { 'message', '' } } },
    { '/report', 'Send a report to online staff', { { 'message', 'What happened' } } },
    { '/clear', 'Clear your chat' },
    { '/chatmode', 'Chat window when closed: auto, always or off', { { 'mode', 'auto / always / off' } } },
}
Config.StaffSuggestions = {
    { '/staff', 'Staff-only chat', { { 'message', '' } } },
    { '/announce', 'Server announcement to everyone', { { 'message', '' } } },
    { '/clearall', 'Clear chat for everyone' },
    { '/toggleooc', 'Turn global /ooc on or off' },
}
