"""Generate placeholder artwork for Battle Builders.

Run from the project root:  python3 tools/make_placeholder_art.py

These are simple, project-owned placeholder graphics so the game is playable
before real artwork is chosen. They are meant to be replaced.
"""
from PIL import Image, ImageDraw
import random, os

TILE = 32
# Resolve the assets folder relative to this script, so it works anywhere.
ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")

def speckle(draw, x0, y0, colors, n, seed):
    rnd = random.Random(seed)
    for _ in range(n):
        px = x0 + rnd.randrange(TILE)
        py = y0 + rnd.randrange(TILE)
        draw.point((px, py), fill=rnd.choice(colors))

# ---------------------------------------------------------------- tileset
# One row of 32x32 tiles. Column order matters: the TileSet resource
# references each tile by its atlas coordinate (column, row).
#   0 grass   1 soil   2 stone   3 path   4 water
tiles = [
    ("grass", (86, 148, 73),  [(104, 168, 88), (74, 132, 64), (120, 180, 96)]),
    ("soil",  (134, 101, 68), [(150, 115, 80), (118, 88, 58),  (160, 126, 90)]),
    ("stone", (124, 128, 136),[(142, 146, 154),(106, 110, 118),(156, 160, 168)]),
    ("path",  (178, 162, 130),[(192, 176, 144),(162, 147, 117),(200, 186, 156)]),
    ("water", (72, 126, 180), [(92, 146, 200), (60, 110, 162), (104, 158, 210)]),
]

img = Image.new("RGBA", (TILE * len(tiles), TILE), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for i, (name, base, spots) in enumerate(tiles):
    x0 = i * TILE
    d.rectangle([x0, 0, x0 + TILE - 1, TILE - 1], fill=base)
    speckle(d, x0, 0, spots, 70, i * 17 + 3)
img.save(os.path.join(ROOT, "environments", "terrain_tiles.png"))

# ------------------------------------------------------------ tree & rock
# Objects the player gathers from. Drawn slightly taller than a tile so they
# read as standing up in a top-down view.
tree = Image.new("RGBA", (32, 40), (0, 0, 0, 0))
d = ImageDraw.Draw(tree)
d.rectangle([13, 24, 18, 38], fill=(104, 74, 48))        # trunk
d.ellipse([2, 2, 29, 29], fill=(58, 118, 58))            # canopy
d.ellipse([6, 5, 6 + 14, 5 + 14], fill=(76, 142, 70))  # highlight
speckle(d, 0, 0, [(48, 102, 48), (88, 156, 80)], 40, 91)
tree.save(os.path.join(ROOT, "environments", "tree.png"))

rock = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(rock)
d.polygon([(4, 28), (8, 12), (16, 5), (25, 11), (28, 28)], fill=(132, 136, 144))
d.polygon([(8, 12), (16, 5), (19, 14), (11, 18)], fill=(158, 162, 170))
speckle(d, 0, 0, [(112, 116, 124), (170, 174, 182)], 25, 55)
rock.save(os.path.join(ROOT, "environments", "rock.png"))

# ------------------------------------------------------------ the player
# A 4-frame strip per direction, stacked as rows:
#   row 0 down, row 1 up, row 2 side (flipped in code for left)
# Frame 0 is the idle pose; frames 1-3 are the walk cycle.
FW, FH = 24, 32
SKIN = (240, 198, 160)
SHIRT = (74, 124, 196)
PANTS = (62, 66, 92)
HAIR = (96, 64, 40)
BOOT = (82, 56, 36)

def body(d, ox, bob, legs, facing):
    """Draw one character frame. `bob` lifts the body, `legs` offsets the feet."""
    cy = 6 + bob
    # legs
    d.rectangle([ox + 8 - legs, cy + 16, ox + 10 - legs, cy + 22], fill=PANTS)
    d.rectangle([ox + 13 + legs, cy + 16, ox + 15 + legs, cy + 22], fill=PANTS)
    d.rectangle([ox + 8 - legs, cy + 22, ox + 10 - legs, cy + 24], fill=BOOT)
    d.rectangle([ox + 13 + legs, cy + 22, ox + 15 + legs, cy + 24], fill=BOOT)
    # torso
    d.rectangle([ox + 7, cy + 9, ox + 16, cy + 17], fill=SHIRT)
    # arms
    d.rectangle([ox + 5, cy + 10, ox + 6, cy + 16], fill=SKIN)
    d.rectangle([ox + 17, cy + 10, ox + 18, cy + 16], fill=SKIN)
    # head
    d.ellipse([ox + 6, cy - 1, ox + 17, cy + 10], fill=SKIN)
    if facing == "down":
        d.rectangle([ox + 6, cy - 1, ox + 17, cy + 3], fill=HAIR)
        d.point((ox + 9, cy + 5), fill=(40, 40, 50))
        d.point((ox + 14, cy + 5), fill=(40, 40, 50))
    elif facing == "up":
        d.ellipse([ox + 6, cy - 1, ox + 17, cy + 7], fill=HAIR)
    else:  # side
        d.rectangle([ox + 6, cy - 1, ox + 17, cy + 3], fill=HAIR)
        d.rectangle([ox + 6, cy - 1, ox + 10, cy + 7], fill=HAIR)
        d.point((ox + 14, cy + 5), fill=(40, 40, 50))

sheet = Image.new("RGBA", (FW * 4, FH * 3), (0, 0, 0, 0))
d = ImageDraw.Draw(sheet)
# walk cycle: idle, step-left, pass, step-right
poses = [(0, 0), (1, 2), (0, 0), (1, -2)]
for row, facing in enumerate(["down", "up", "side"]):
    layer = Image.new("RGBA", (FW * 4, FH), (0, 0, 0, 0))
    dl = ImageDraw.Draw(layer)
    for col, (bob, legs) in enumerate(poses):
        body(dl, col * FW, -bob, legs, facing)
    sheet.paste(layer, (0, row * FH), layer)
sheet.save(os.path.join(ROOT, "characters", "player.png"))

print("placeholder art written")

# ------------------------------------------------------------- game icon
PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
icon = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
d = ImageDraw.Draw(icon)
d.rounded_rectangle([4, 4, 123, 123], radius=22, fill=(86, 148, 73))
for row, y in enumerate([74, 90, 106]):          # a little stone wall
    offset = 0 if row % 2 == 0 else 14
    for x in range(20 - offset, 112, 28):
        d.rounded_rectangle([x, y, x + 24, y + 13], radius=3, fill=(150, 154, 162))
d.rectangle([60, 40, 68, 74], fill=(122, 86, 54))  # hammer handle
d.rounded_rectangle([38, 22, 90, 44], radius=5, fill=(196, 200, 208))
icon.save(os.path.join(PROJECT, "icon.png"))
print("icon written")

# ------------------------------------------------------- touch controls
# Drawn at 4x and scaled down, so the circles have smooth edges even
# though the rest of the game is pixel art.
UI = os.path.join(ROOT, "ui")
os.makedirs(UI, exist_ok=True)
SS = 4


def circle(size, fill, outline=None, width=0, name=""):
    """A soft round UI piece, supersampled so the edge is not jagged."""
    big = Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
    dd = ImageDraw.Draw(big)
    inset = SS
    dd.ellipse([inset, inset, size * SS - inset, size * SS - inset],
               fill=fill, outline=outline, width=width * SS)
    small = big.resize((size, size), Image.LANCZOS)
    small.save(os.path.join(UI, name))


# The joystick itself needs no artwork: Godot's VirtualJoystick node is
# drawn from four StyleBoxes, which are set on the node in
# scenes/ui/touch_controls.tscn.

# Action buttons. Two sizes: a big primary one and smaller secondary ones.
circle(132, (255, 255, 255, 70), (255, 255, 255, 170), 3, "button_large.png")
circle(104, (255, 255, 255, 60), (255, 255, 255, 150), 3, "button_small.png")
# The pressed state is brighter, so a child can see the tap register.
circle(132, (255, 255, 255, 140), (255, 255, 255, 230), 3, "button_large_pressed.png")
circle(104, (255, 255, 255, 130), (255, 255, 255, 220), 3, "button_small_pressed.png")

print("touch control art written")

# ------------------------------------------------------- resource icons
# Small 16x16 icons for the HUD. Each ResourceType points at its icon, so
# a new picture only needs a new file, not a code change.
#
# Emoji are not used for these: the web build's built-in font has no emoji,
# so they would show up as empty boxes in the browser.
def icon16(name, draw_fn):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(im))
    im.save(os.path.join(UI, name))


def draw_wood(d):
    d.rounded_rectangle([1, 5, 14, 11], radius=3, fill=(122, 84, 52))
    d.ellipse([10, 5, 15, 11], fill=(196, 156, 104))
    d.ellipse([11, 7, 13, 9], fill=(150, 108, 66))
    d.line([(3, 7), (8, 7)], fill=(100, 68, 42))


def draw_stone(d):
    d.polygon([(2, 13), (3, 7), (8, 3), (13, 6), (14, 13)], fill=(132, 136, 144))
    d.polygon([(3, 7), (8, 3), (9, 8), (5, 9)], fill=(166, 170, 178))


def draw_soil(d):
    d.ellipse([1, 6, 15, 14], fill=(134, 101, 68))
    d.ellipse([4, 4, 11, 10], fill=(150, 115, 80))
    d.point((5, 11), fill=(110, 82, 54))
    d.point((10, 9), fill=(110, 82, 54))


def draw_coin(d):
    d.ellipse([2, 2, 13, 13], fill=(232, 186, 58))
    d.ellipse([4, 4, 11, 11], fill=(250, 214, 96))
    d.line([(7, 5), (7, 10)], fill=(200, 150, 40))


icon16("icon_wood.png", draw_wood)
icon16("icon_stone.png", draw_stone)
icon16("icon_soil.png", draw_soil)
icon16("icon_coin.png", draw_coin)

print("resource icons written")

# ------------------------------------------------------ construction tiles
# One row of 32x32 tiles the player can build. Column order matters: each
# BuildingDefinition in data/ points at its tile by atlas coordinate.
#   0 wooden wall   1 stone wall   2 wooden floor   3 stone path
# Walls have a lighter top face so they read as standing up; the floors are
# flat and have no outline, so they read as lying on the ground.
build = Image.new("RGBA", (TILE * 4, TILE), (0, 0, 0, 0))
d = ImageDraw.Draw(build)

# Wooden wall: vertical planks under a lighter top.
x0 = 0
d.rectangle([x0, 0, x0 + 31, 31], fill=(120, 82, 48))
for px in range(x0 + 1, x0 + 31, 8):
    d.rectangle([px, 9, px + 6, 30], fill=(142, 100, 60))
    d.point((px + 3, 14), fill=(96, 64, 38))   # nail
    d.point((px + 3, 25), fill=(96, 64, 38))
d.rectangle([x0 + 1, 1, x0 + 30, 8], fill=(178, 132, 82))
d.rectangle([x0, 0, x0 + 31, 31], outline=(72, 48, 28))

# Stone wall: staggered bricks under a lighter top.
x0 = TILE
d.rectangle([x0, 0, x0 + 31, 31], fill=(92, 96, 104))       # mortar
for row, y in enumerate(range(10, 31, 7)):
    offset = 0 if row % 2 == 0 else 5
    for bx in range(x0 + 1 - offset, x0 + 31, 10):
        left = max(bx, x0 + 1)
        right = min(bx + 8, x0 + 30)
        if right > left:
            d.rectangle([left, y, right, y + 5], fill=(146, 150, 158))
d.rectangle([x0 + 1, 1, x0 + 30, 8], fill=(184, 188, 196))
d.rectangle([x0, 0, x0 + 31, 31], outline=(64, 66, 74))

# Wooden floor: light horizontal boards with seams.
x0 = TILE * 2
d.rectangle([x0, 0, x0 + 31, 31], fill=(196, 156, 104))
for y in range(7, 32, 8):
    d.line([(x0, y), (x0 + 31, y)], fill=(160, 120, 76))
for i, y in enumerate(range(0, 32, 8)):
    seam = x0 + (10 if i % 2 == 0 else 22)
    d.line([(seam, y), (seam, y + 6)], fill=(160, 120, 76))

# Stone path: flat grey flagstones with dark mortar seams, no outline.
x0 = TILE * 3
d.rectangle([x0, 0, x0 + 31, 31], fill=(146, 150, 158))
d.rectangle([x0, 0, x0 + 14, 14], fill=(184, 188, 196))
d.rectangle([x0 + 16, 0, x0 + 31, 15], fill=(146, 150, 158))
d.rectangle([x0, 16, x0 + 14, 31], fill=(146, 150, 158))
d.rectangle([x0 + 15, 16, x0 + 31, 31], fill=(184, 188, 196))
d.line([(x0, 15), (x0 + 31, 15)], fill=(64, 66, 74))
d.line([(x0 + 15, 0), (x0 + 15, 31)], fill=(64, 66, 74))
speckle(d, x0, 0, [(92, 96, 104)], 14, seed=4)
build.save(os.path.join(ROOT, "environments", "construction_tiles.png"))

# Dismantle icon for the building menu: a little hammer.
hammer = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(hammer)
d.polygon([(13, 12), (17, 12), (23, 29), (19, 30)], fill=(150, 104, 62))   # handle
d.rounded_rectangle([5, 4, 25, 13], radius=2, fill=(176, 180, 188))       # head
d.rectangle([5, 4, 10, 13], fill=(150, 154, 162))
hammer.save(os.path.join(UI, "icon_dismantle.png"))

print("construction art written")

# -------------------------------------------------------- lobby artwork
# A small clearing composed from the same tiles and sprites as the world.
menu = Image.new("RGBA", (320, 192))
grass, soil, _stone, path, water = [
    img.crop((x, 0, x + TILE, TILE)) for x in range(0, img.width, TILE)
]
for y in range(0, menu.height, TILE):
    for x in range(0, menu.width, TILE):
        menu.paste(grass, (x, y))

# Follow the stepped banks and footpath with the original terrain textures.
menu_draw = ImageDraw.Draw(menu)
for bank_row, bank in enumerate((46, 46, 40, 40, 34, 34, 28, 28, 24, 24, 21, 21)):
    top = bank_row * 16
    for x in range(bank):
        tile = water if x < bank - 3 else soil
        for row in range(top, top + 16):
            menu_draw.point((x, row), fill=tile.getpixel((x % TILE, row % TILE)))
for x in range(34, menu.width):
    path_top = 143 - (x // TILE) * 5
    for y in range(path_top, path_top + 12):
        menu_draw.point((x, y), fill=path.getpixel((x % TILE, y % TILE)))

bridge = build.crop((TILE * 2, 0, TILE * 3, 12))
menu.paste(bridge, (4, 137))
for x, y, sprite in (
    (51, 13, tree), (72, 39, tree), (105, 10, tree),
    (65, 77, rock), (49, 91, tree), (87, 100, rock),
    (45, 154, tree), (87, 165, tree), (115, 158, rock),
    (230, 0, tree), (258, 21, tree), (290, 12, tree),
    (270, 69, rock), (297, 60, tree),
    (245, 139, tree), (278, 146, tree), (308, 127, tree),
):
    menu.alpha_composite(sprite, (x, y))
menu.save(os.path.join(UI, "menu_clearing.png"))

# A stepped house silhouette with a cutout for the door.
home = Image.new("RGBA", (16, 16))
d = ImageDraw.Draw(home)
for row, span in enumerate((2, 4, 6, 8, 10, 12, 14), start=1):
    left = (16 - span) // 2
    d.line([(left, row), (left + span - 1, row)], fill="#fff1cd")
d.rectangle([3, 8, 12, 14], fill="#fff1cd")
d.rectangle([7, 10, 9, 14], fill=(0, 0, 0, 0))
home.save(os.path.join(UI, "icon_menu.png"))
