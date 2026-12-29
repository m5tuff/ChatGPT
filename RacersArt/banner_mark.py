"""Official Godot press-kit icon. See GODOT-LOGO.md for attribution."""
from pathlib import Path
from PIL import Image

def stamp(canvas, cx, cy, width):
    mask = Image.open(Path(__file__).with_name('godot_mark.png')).getchannel('A')
    mask = mask.crop(mask.getbbox())
    height = round(width*mask.height/mask.width)
    canvas.paste('white', (cx-width//2, cy-height//2, cx-width//2+width, cy-height//2+height),
                 mask.resize((width,height), Image.Resampling.LANCZOS))
