// Hailmary RP loading screen settings. Edit and restart the server.
window.LS_CONFIG = {
  serverName: 'Hailmary',
  serverTag: 'RP',
  tagline: 'Serious roleplay in San Andreas',
  logo: 'logo.webp',              // html/logo.webp (swap the file to change it)
  accent: '#ff2bd6',              // neon magenta, from the logo

  // Links shown at the bottom (text only: players can't click out of the game)
  links: [
    { icon: 'discord', label: 'discord.gg/yourinvite' },
    { icon: 'globe',   label: 'hailmaryrp.com' },
  ],

  // Background slides. Put .jpg/.png/.webp files in html/media and list them here
  // (e.g. 'media/bg1.jpg'). Empty = the animated background on its own.
  backgrounds: [],
  slideSeconds: 9,
  // Or one looping video: 'media/bg.webm' (overrides backgrounds)
  video: '',

  // Music: put .mp3/.ogg files you have the rights to in html/media and list them.
  // Space pauses, arrows change volume.
  music: [],
  volume: 0.25,
  shuffle: true,

  tips: [
    'Press F3 for the radial menu: vehicle controls, your ID, walk styles and more.',
    'Hold Left Alt to use the third eye on people, vehicles and objects.',
    'Your phone is on F1. Call services, text friends and have the valet bring your car.',
    'Plain chat is local OOC. Use /me and /do to roleplay what your character does.',
    'Nearest postal shows on your HUD. Use /postal 123 to set a waypoint to one.',
    'Park in a garage to keep your car safe. Keys come with every car you buy.',
    'Parts wear as you drive. Visit Cruisin Craftsman or Sandy Shores Motors for repairs.',
    'Your bank card works at every ATM. Pay bills and invoices in the banking app.',
    'Need staff? Use /report and describe what happened.',
    'Value your life. Act as you would if this were real.',
  ],
  tipSeconds: 7,

  // Staff team card, shown in this order. avatar: an image in html/media/staff (square works
  // best), or '' to show initials. role: one of the roles in roleColors (sets the tag colour).
  // position: optional extra title shown next to the role, e.g. 'Head of Support' (or '').
  // More than 4 members scroll automatically.
  staff: [
    { name: 'Staff Name', role: 'Owner',                         position: '', avatar: '' },
    { name: 'Staff Name', role: 'Community Manager',             position: '', avatar: '' },
    { name: 'Staff Name', role: 'Chief Administrator',           position: '', avatar: '' },
    { name: 'Staff Name', role: 'Assistant Chief Administrator', position: '', avatar: '' },
    { name: 'Staff Name', role: 'Senior Administrator',          position: '', avatar: '' },
    { name: 'Staff Name', role: 'Administrator',                 position: '', avatar: '' },
    { name: 'Staff Name', role: 'Junior Administrator',          position: '', avatar: '' },
  ],
  roleColors: {
    'Owner': '#ffc83d',
    'Community Manager': '#ff2bd6',
    'Chief Administrator': '#ff4d6d',
    'Assistant Chief Administrator': '#ff8a3d',
    'Senior Administrator': '#a66bff',
    'Administrator': '#22e5ff',
    'Junior Administrator': '#34d399',
  },

  rules: [
    'No random deathmatch or vehicle deathmatch',
    'Value your life in every situation',
    'No metagaming or powergaming',
    'Stay in character in local chat',
    'Respect staff and other players',
  ],

  keybinds: [
    ['F1', 'Phone'],
    ['F3', 'Radial menu'],
    ['L-Alt', 'Interact (hold)'],
    ['TAB', 'Inventory'],
    ['T', 'Chat'],
    ['N', 'Push to talk'],
    ['F5', 'Postal map'],
    ['L', 'Lock vehicle'],
    ['B', 'Seatbelt'],
    ['X', 'Hands up'],
  ],
};
