// SulbOS default layout (spec 7.2 menu bar, 7.3 Dock). Plasma runs this once for a
// new user, or when the user picks the SulbOS global theme with "use desktop layout".
// Sizes come from design/tokens.json (menubar.height, dock.icon_size).

// Desktop: one per screen with the default wallpaper.
var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = "org.kde.image";
    desktopsArray[j].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktopsArray[j].writeConfig("Image", "file:///usr/share/wallpapers/SulbOS/");
    // Desktop widgets, top left under the menu bar, on the glass style (D-035).
    desktopsArray[j].addWidget("org.kde.plasma.calendar", 24, 54, 340, 310);
    desktopsArray[j].addWidget("org.sulbos.weather", 24, 380, 170, 170);
}

// Menu bar: top, full width, thin.
var bar = new Panel;
bar.location = "top";
// Plasma only saves a thickness that differs from its built-in 30, and a new panel starts at a
// larger size, so 30 alone left the bar 52 pixels tall in CI. Set another value first.
bar.height = 31;
bar.height = 30;
bar.lengthMode = "fill";
bar.floating = false;
bar.addWidget("org.sulbos.logomenu");
bar.addWidget("org.sulbos.appname");
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
bar.addWidget("org.kde.plasma.systemtray");
var clock = bar.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayFormat", "BesideTime");
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");
// A fixed, menu-bar-sized font: the automatic size grows with the bar and looked huge.
clock.writeConfig("autoFontAndSize", false);
clock.writeConfig("fontFamily", "Inter");
clock.writeConfig("fontWeight", 500);
clock.writeConfig("fontSize", 10);

// Dock: bottom, centred, floating, sized to its content.
var dock = new Panel;
dock.location = "bottom";
dock.height = 64;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.floating = true;
dock.hiding = "none";
dock.addWidget("org.sulbos.dock");
dock.addWidget("org.kde.plasma.marginsseparator");
dock.addWidget("org.kde.plasma.trash");
