#!/usr/bin/env python3
"""Generate SulbOS's own app icons (spec 7.7, D-011, D-026).

Usage: icons.py OUTDIR
Writes an icon theme "SulbOS" to OUTDIR (install to /usr/share/icons/SulbOS).
Every icon here is original: one squircle plate shape, one lighting model, one
padding grid, simple white glyphs. These replace the community icons that copy
Apple app icons (Finder, System Settings, App Store, Photos, Preview, Mail,
Calculator, Safari, the Apple logo), which are deleted from the base theme at
build time (build_files/icons.sh).
"""
import math
import sys
from pathlib import Path

S = 1024          # canvas
M = 100           # margin around the plate (macOS-style grid: 824 plate on 1024)
PLATE = S - 2 * M


def squircle(x, y, w, h, n=5.0, steps=160):
    """Superellipse outline (continuous corners)."""
    cx, cy, a, b = x + w / 2, y + h / 2, w / 2, h / 2
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        ct, st = math.cos(t), math.sin(t)
        px = cx + a * math.copysign(abs(ct) ** (2 / n), ct)
        py = cy + b * math.copysign(abs(st) ** (2 / n), st)
        pts.append(f"{px:.1f},{py:.1f}")
    return "M" + " L".join(pts) + " Z"


PLATE_PATH = squircle(M, M, PLATE, PLATE)
# soft shadow under the plate: a few widening, fainter copies of the plate shape
SHADOW = "".join(f'<path d="{squircle(M - g, M - g + 10 + g, PLATE + 2 * g, PLATE + 2 * g)}" fill="#000" fill-opacity="{o}"/>'
                 for g, o in ((14, 0.035), (9, 0.05), (5, 0.07), (2, 0.09)))


def icon(name, top, bottom, glyph, extra_defs=""):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
<defs>
<linearGradient id="plate" x1="0" y1="{M}" x2="0" y2="{S - M}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>
<linearGradient id="shine" x1="0" y1="{M}" x2="0" y2="{S / 2}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff" stop-opacity="0.22"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
{extra_defs}
</defs>
{SHADOW}
<path d="{PLATE_PATH}" fill="url(#plate)"/>
<path d="{PLATE_PATH}" fill="url(#shine)"/>
<path d="{PLATE_PATH}" fill="none" stroke="#fff" stroke-opacity="0.35" stroke-width="3"/>
{glyph}
</svg>
"""


W = 'fill="#fff"'
WS = 'fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"'


def gear(cx, cy, r_out, r_in, teeth, hole):
    pts = []
    for i in range(teeth * 4):
        ang = 2 * math.pi * i / (teeth * 4) - math.pi / 2
        r = r_out if i % 4 in (1, 2) else r_in
        pts.append(f"{cx + r * math.cos(ang):.1f},{cy + r * math.sin(ang):.1f}")
    return (f'<path d="M{" L".join(pts)} Z M{cx + hole},{cy} A{hole},{hole} 0 1 0 {cx - hole},{cy} A{hole},{hole} 0 1 0 {cx + hole},{cy} Z" '
            f'fill="#fff" fill-rule="evenodd"/>')


LOGO = ('<path d="M628,362 C574,300 436,296 408,384 C380,474 640,496 622,610 C606,716 446,730 384,654" '
        '{style} stroke-width="{w}"/>')

ICONS = {
    # name: (top colour, bottom colour, glyph)
    "sulbos-files": ("#3AA0FF", "#0A63E0",
                     '<path d="M262,372 Q262,330 304,330 L438,330 Q462,330 476,348 L500,378 L720,378 Q762,378 762,420 L762,672 Q762,714 720,714 L304,714 Q262,714 262,672 Z" fill="#fff" fill-opacity="0.95"/>'
                     '<path d="M262,452 L762,452" stroke="#0A63E0" stroke-opacity="0.18" stroke-width="10"/>'),
    "sulbos-settings": ("#9A9AA0", "#5C5C62", gear(512, 512, 270, 220, 10, 86) +
                        '<circle cx="512" cy="512" r="150" fill="none" stroke="#5C5C62" stroke-opacity="0.35" stroke-width="22"/>'),
    "sulbos-store": ("#6E6CF0", "#3634A3",
                     '<path d="M330,410 L694,410 L668,724 Q666,744 646,744 L378,744 Q358,744 356,724 Z" fill="#fff"/>'
                     f'<path d="M424,450 L424,366 Q424,282 512,282 Q600,282 600,366 L600,450" {WS} stroke-width="40"/>'),
    "sulbos-update": ("#34C3D9", "#0A84C6",
                      f'<path d="M694,512 A182,182 0 1 1 640,383" {WS} stroke-width="64"/>'
                      '<path d="M700,290 L700,440 L556,404 Z" fill="#fff"/>'),
    "sulbos-mail": ("#3DB0FF", "#0A6CF0",
                    '<path d="M250,500 L770,290 L640,750 L520,610 Z" fill="#fff"/>'
                    '<path d="M520,610 L770,290 L470,560 Z" fill="#0A6CF0" fill-opacity="0.22"/>'
                    '<path d="M470,560 L520,610 L478,690 Z" fill="#fff" fill-opacity="0.85"/>'),
    "sulbos-calendar": ("#FFFFFF", "#ECECF0",
                        '<path d="M100,0" fill="none"/>'
                        '<rect x="232" y="300" width="560" height="470" rx="60" fill="#fff" stroke="#D1D1D6" stroke-width="10"/>'
                        '<path d="M232,360 Q232,300 292,300 L732,300 Q792,300 792,360 L792,420 L232,420 Z" fill="#FF453A"/>'
                        '<rect x="372" y="254" width="34" height="100" rx="17" fill="#636366"/>'
                        '<rect x="618" y="254" width="34" height="100" rx="17" fill="#636366"/>'
                        + "".join(f'<rect x="{302 + c * 112}" y="{470 + r * 96}" width="76" height="60" rx="14" fill="{"#FF453A" if (r, c) == (1, 2) else "#C7C7CC"}"/>'
                                  for r in range(3) for c in range(4))),
    "sulbos-calculator": ("#4A4A4E", "#1C1C1E",
                          '<rect x="290" y="290" width="200" height="200" rx="100" fill="#8E8E93"/>'
                          '<rect x="534" y="290" width="200" height="200" rx="100" fill="#8E8E93"/>'
                          '<rect x="290" y="534" width="200" height="200" rx="100" fill="#8E8E93"/>'
                          '<rect x="534" y="534" width="200" height="200" rx="100" fill="#FF9F0A"/>'
                          f'<path d="M390,340 L390,440 M340,390 L440,390" {WS} stroke-width="30"/>'
                          f'<path d="M584,390 L684,390" {WS} stroke-width="30"/>'
                          f'<path d="M355,599 L425,669 M425,599 L355,669" {WS} stroke-width="30"/>'
                          f'<path d="M584,610 L684,610 M584,658 L684,658" {WS} stroke-width="30"/>'),
    "sulbos-terminal": ("#3A3A3C", "#0C0C0E",
                        f'<path d="M300,410 L420,512 L300,614" {WS} stroke-width="52"/>'
                        f'<path d="M478,630 L700,630" {WS} stroke-width="52"/>'),
    "sulbos-text-editor": ("#FFD95A", "#FF9F0A",
                           '<rect x="300" y="250" width="380" height="520" rx="44" fill="#fff"/>'
                           + "".join(f'<rect x="360" y="{360 + i * 80}" width="{260 - (90 if i == 3 else 0)}" height="26" rx="13" fill="#C7C7CC"/>' for i in range(4))
                           + '<path d="M560,700 L760,420 L812,458 L612,738 L548,762 Z" fill="#FF9F0A" stroke="#fff" stroke-width="18" stroke-linejoin="round"/>'),
    "sulbos-screenshot": ("#6E6E73", "#36363A",
                          f'<path d="M280,400 L280,320 Q280,280 320,280 L400,280 M624,280 L704,280 Q744,280 744,320 L744,400 '
                          f'M744,624 L744,704 Q744,744 704,744 L624,744 M400,744 L320,744 Q280,744 280,704 L280,624" {WS} stroke-width="40"/>'
                          '<circle cx="512" cy="512" r="96" fill="#fff"/><circle cx="512" cy="512" r="44" fill="#36363A"/>'),
    "sulbos-photos": ("#FF8A65", "#E8457A",
                      '<circle cx="640" cy="378" r="74" fill="#fff"/>'
                      '<path d="M250,730 L430,470 L540,620 L610,540 L774,730 Z" fill="#fff"/>'),
    "sulbos-documents": ("#FF6B60", "#D70015",
                         '<path d="M330,250 L590,250 L700,360 L700,730 Q700,774 656,774 L374,774 Q330,774 330,730 L330,294 Q330,250 374,250 Z" fill="#fff"/>'
                         '<path d="M590,250 L590,360 L700,360 Z" fill="#FFC1BC"/>'
                         + "".join(f'<rect x="392" y="{440 + i * 74}" width="{246 - (80 if i == 3 else 0)}" height="26" rx="13" fill="#FF9A92"/>' for i in range(4))),
    "sulbos-trash": ("#A1A1A6", "#636366",
                     '<rect x="300" y="300" width="424" height="56" rx="28" fill="#fff"/>'
                     '<path d="M440,300 L452,250 L572,250 L584,300" fill="none" stroke="#fff" stroke-width="34" stroke-linejoin="round"/>'
                     '<path d="M336,390 L688,390 L656,740 Q652,774 618,774 L406,774 Q372,774 368,740 Z" fill="#fff"/>'
                     + "".join(f'<rect x="{430 + i * 70}" y="450" width="26" height="250" rx="13" fill="#A1A1A6"/>' for i in range(3))),
    "sulbos-logo": ("#5AC8FA", "#5E5CE6", LOGO.format(style=WS, w=92)),
}

# Theme icon names that point at each SulbOS icon.
NAMES = {
    "sulbos-files": ["org.kde.dolphin", "system-file-manager", "file-manager", "folder-open-app"],
    "sulbos-settings": ["systemsettings", "preferences-system", "org.kde.systemsettings", "preferences-desktop"],
    "sulbos-store": ["org.kde.discover", "plasmadiscover", "softwarecenter", "system-software-install", "applications-store"],
    "sulbos-update": ["system-software-update", "sulbos-software-update"],
    "sulbos-mail": ["internet-mail", "mail-client", "org.kde.kmail2", "evolution", "thunderbird"],
    "sulbos-calendar": ["calendar", "office-calendar", "org.kde.merkuro.calendar", "org.kde.korganizer", "x-office-calendar"],
    "sulbos-calculator": ["accessories-calculator", "org.kde.kcalc", "calc", "org.gnome.Calculator"],
    "sulbos-terminal": ["utilities-terminal", "org.kde.konsole", "terminal", "konsole"],
    "sulbos-text-editor": ["accessories-text-editor", "org.kde.kate", "org.kde.kwrite", "text-editor"],
    "sulbos-screenshot": ["org.kde.spectacle", "accessories-screenshot", "applets-screenshooter"],
    "sulbos-photos": ["org.kde.gwenview", "shotwell", "image-viewer", "multimedia-photo-viewer"],
    "sulbos-documents": ["org.kde.okular", "okular", "application-pdf-viewer", "x-office-document-viewer"],
    "sulbos-trash": [],
    "sulbos-logo": ["start-here", "start-here-kde", "start-here-kde-plasma", "distributor-logo", "sulbos"],
}


def main():
    out = Path(sys.argv[1])
    apps = out / "apps" / "scalable"
    places = out / "places" / "scalable"
    apps.mkdir(parents=True, exist_ok=True)
    places.mkdir(parents=True, exist_ok=True)
    for name, (top, bottom, glyph) in ICONS.items():
        (apps / f"{name}.svg").write_text(icon(name, top, bottom, glyph))
        for alias in NAMES[name]:
            link = apps / f"{alias}.svg"
            if link.is_symlink() or link.exists():
                link.unlink()
            link.symlink_to(f"{name}.svg")
    for n in ("user-trash", "user-trash-full"):
        link = places / f"{n}.svg"
        if link.is_symlink() or link.exists():
            link.unlink()
        link.symlink_to("../../apps/scalable/sulbos-trash.svg")
    # monochrome logo for the menu bar
    sym = out / "places" / "symbolic"
    sym.mkdir(parents=True, exist_ok=True)
    # Plasma recolours symbolic icons through the "current-color-scheme" stylesheet, so the logo
    # follows the text colour in light and dark (a fixed black would vanish on a dark menu bar).
    mono = (f'<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="200 200 624 624">'
            f'<style id="current-color-scheme">.ColorScheme-Text {{ color:#232629; }}</style>'
            f'{LOGO.format(style=chr(32).join(["class=\"ColorScheme-Text\"", "fill=\"none\"", "stroke=\"currentColor\"", "stroke-linecap=\"round\"", "stroke-linejoin=\"round\""]), w=110)}</svg>\n')
    for n in ("start-here-symbolic", "start-here-kde-symbolic", "start-here-kde-plasma-symbolic", "distributor-logo-symbolic"):
        (sym / f"{n}.svg").write_text(mono)
    (out / "index.theme").write_text("""[Icon Theme]
Name=SulbOS
Comment=SulbOS icons. Original app icons on top of a macOS-style community theme with Apple look-alikes removed.
Inherits=MacTahoe,breeze,hicolor
Directories=apps/scalable,places/scalable,places/symbolic

[apps/scalable]
Size=128
MinSize=8
MaxSize=512
Context=Applications
Type=Scalable

[places/scalable]
Size=128
MinSize=8
MaxSize=512
Context=Places
Type=Scalable

[places/symbolic]
Size=16
MinSize=8
MaxSize=512
Context=Places
Type=Scalable
""")


if __name__ == "__main__":
    main()
