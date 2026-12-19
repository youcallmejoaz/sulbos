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
    // Two small square widgets side by side, like macOS.
    desktopsArray[j].addWidget("org.sulbos.calendar", 24, 52, 168, 168);
    desktopsArray[j].addWidget("org.sulbos.weather", 204, 52, 168, 168);
}

// Menu bar: top, full width, thin.
var bar = new Panel;
bar.location = "top";
// Plasma saves a thickness only when it changes, and a new panel can start at a larger size
// (the bar was 52 pixels in CI), so set another value first, then the real one.
bar.height = 29;
bar.height = 28;
bar.lengthMode = "fill";
bar.floating = false;
bar.addWidget("org.sulbos.logomenu");
bar.addWidget("org.sulbos.appname");
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
var tray = bar.addWidget("org.kde.plasma.systemtray");
// Like macOS: only Wi-Fi, battery, sound, Bluetooth and notifications sit in the menu bar,
// always shown, with no overflow arrow. Plasma 6.8's tray is one applet that keeps these
// lists in its own [General] settings. "knownItems" lists every widget so the tray does not
// switch the others back on by itself. Disks show in Files, display and keyboard settings
// are in Settings, brightness is on the keys.
tray.currentConfigGroup = ["General"];
tray.writeConfig("extraItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.battery",
    "org.kde.plasma.volume", "org.kde.plasma.bluetooth", "org.kde.plasma.notifications"].join(","));
tray.writeConfig("knownItems", knownWidgetTypes.join(","));
tray.writeConfig("hiddenItems", "");
tray.writeConfig("showAllItems", true);
tray.currentConfigGroup = [];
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
