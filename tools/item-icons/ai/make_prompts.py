"""Build PROMPTS.md and prompts.txt from subjects.json with one shared style, so the set matches."""
import json, os
here = os.path.dirname(os.path.abspath(__file__))
S = json.load(open(os.path.join(here, 'subjects.json')))
STYLE = ("Photorealistic studio product photograph of {s}. Only the item described, as one compact arrangement, centered, filling about 80% of a square frame, "
         "three-quarter view from slightly above, soft diffused studio lighting with gentle natural reflections, sharp focus, "
         "true-to-life materials and textures, high detail. Isolated on a plain flat light grey background (#D9D9D9), "
         "nothing else in the frame. {text}No hands, no watermark. Square 1:1 image.")
TEXTED = {k for k, v in S.items() if 'the words' in v or 'the text' in v}
def prompt(k):
    return STYLE.format(s=S[k], text='' if k in TEXTED else 'No text, no logos, no brand names. ')
with open(os.path.join(here, 'prompts.txt'), 'w') as f:
    for k in S: f.write(f'{k}\t{prompt(k)}\n')
with open(os.path.join(here, 'PROMPTS.md'), 'w') as f:
    f.write('# Inventory icon prompts\n\nGenerate each image square (1:1), save it as `<item>.png` (or .jpg / .webp) in `tools/item-icons/ai/input/`, '
            'then run `python3 process.py`. The item name is the file name.\n\n'
            'Cards with printed words: if the text comes out misspelled, regenerate or keep the current icon for that item.\n\n')
    for k in S: f.write(f'## {k}\n\n```\n{prompt(k)}\n```\n\n')
print(len(S), 'prompts')
