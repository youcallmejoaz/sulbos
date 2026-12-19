// SulbOS tablet-mode input (K-19, D-038).
//
// When the laptop is folded into tablet mode, the keys behind the screen must not type.
// Linux leaves this to the desktop and Plasma 6.8 does not do it, so this small user
// service watches KWin's tablet mode and switches the built-in keyboard and touchpad off
// through KWin's own per-device "enabled" setting, and back on when tablet mode ends.
//
// Safety: KWin saves "enabled" in the user's input settings, so a crash while in tablet
// mode could leave the keyboard off after a restart. To prevent that, every device this
// service turns off is written to a state file first, and at every start the service turns
// those devices back on before anything else. External (USB, Bluetooth) devices and special
// keys (power, volume, hotkeys) are never touched.
#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusVariant>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimer>

static const QString kService = QStringLiteral("org.kde.KWin");
static const QString kDevicePath = QStringLiteral("/org/kde/KWin/InputDevice");
static const QString kDeviceIface = QStringLiteral("org.kde.KWin.InputDevice");
static const QString kProps = QStringLiteral("org.freedesktop.DBus.Properties");

struct Device {
    QString sysName;
    QString key; // vendor:product:name, stable across restarts (sysName is not)
};

static QVariant prop(const QString &path, const QString &iface, const QString &name)
{
    QDBusInterface p(kService, path, kProps, QDBusConnection::sessionBus());
    QDBusReply<QVariant> r = p.call(QStringLiteral("Get"), iface, name);
    return r.isValid() ? r.value() : QVariant();
}

static bool setEnabled(const QString &sysName, bool on)
{
    QDBusInterface p(kService, kDevicePath + QLatin1Char('/') + sysName, kProps, QDBusConnection::sessionBus());
    QDBusMessage r = p.call(QStringLiteral("Set"), kDeviceIface, QStringLiteral("enabled"), QVariant::fromValue(QDBusVariant(on)));
    return r.type() != QDBusMessage::ErrorMessage;
}

// Built in means attached inside the laptop: not on USB, not virtual (Bluetooth, uinput).
static bool builtIn(const QString &sysName)
{
    const QString real = QFileInfo(QStringLiteral("/sys/class/input/%1/device").arg(sysName)).canonicalFilePath();
    return !real.isEmpty() && !real.contains(QLatin1String("/usb")) && !real.contains(QLatin1String("/virtual/"));
}

static QList<Device> internalDevices()
{
    QList<Device> out;
    const QStringList names = prop(kDevicePath, QStringLiteral("org.kde.KWin.InputDeviceManager"), QStringLiteral("devicesSysNames")).toStringList();
    QList<QPair<uint, uint>> touchpadIds;
    struct Info { QString sys, name; uint vendor, product; bool keyboard, touchpad, pointer, canDisable; };
    QList<Info> all;
    for (const QString &sys : names) {
        const QString path = kDevicePath + QLatin1Char('/') + sys;
        Info i{sys,
               prop(path, kDeviceIface, QStringLiteral("name")).toString(),
               prop(path, kDeviceIface, QStringLiteral("vendor")).toUInt(),
               prop(path, kDeviceIface, QStringLiteral("product")).toUInt(),
               prop(path, kDeviceIface, QStringLiteral("alphaNumericKeyboard")).toBool(),
               prop(path, kDeviceIface, QStringLiteral("touchpad")).toBool(),
               prop(path, kDeviceIface, QStringLiteral("pointer")).toBool(),
               prop(path, kDeviceIface, QStringLiteral("supportsDisableEvents")).toBool()};
        all << i;
        if (i.touchpad && builtIn(sys)) {
            touchpadIds << qMakePair(i.vendor, i.product);
        }
    }
    for (const Info &i : all) {
        if (!i.canDisable || !builtIn(i.sys)) {
            continue;
        }
        // The touchpad's own pointer node (same chip) goes with it; other pointers stay.
        const bool touchpadSibling = i.pointer && touchpadIds.contains(qMakePair(i.vendor, i.product));
        if (i.keyboard || i.touchpad || touchpadSibling) {
            out << Device{i.sys, QStringLiteral("%1:%2:%3").arg(i.vendor).arg(i.product).arg(i.name)};
        }
    }
    return out;
}

// "Touch mode: always on" in Settings forces tablet mode with the laptop open. Only a real
// fold (KWin sees a hardware tablet-mode switch and the setting is automatic) turns the
// keyboard off, so that setting can never leave Joel without a keyboard.
static bool forcedByUser()
{
    QFile f(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/kwinrc"));
    if (!f.open(QIODevice::ReadOnly)) {
        return false;
    }
    bool inInput = false;
    for (const QByteArray &raw : f.readAll().split('\n')) {
        const QByteArray line = raw.trimmed();
        if (line.startsWith('[')) {
            inInput = (line == "[Input]");
        } else if (inInput && line.startsWith("TabletMode=")) {
            return line.mid(11).trimmed() == "on";
        }
    }
    return false;
}

// Test machines have no hardware switch; they create this file to follow the forced mode.
static bool testMode()
{
    return QFile::exists(QStringLiteral("/etc/sulbos/tablet-input-test"));
}

class TabletInput : public QObject
{
    Q_OBJECT
public:
    TabletInput()
        : m_state(QStandardPaths::writableLocation(QStandardPaths::GenericStateLocation) + QStringLiteral("/sulbos/tablet-input-off"))
    {
        QDir().mkpath(QFileInfo(m_state).path());
        restoreFromLastRun();
        auto bus = QDBusConnection::sessionBus();
        bus.connect(kService, QStringLiteral("/org/kde/KWin"), QStringLiteral("org.kde.KWin.TabletModeManager"),
                    QStringLiteral("tabletModeChanged"), this, SLOT(onTabletMode(bool)));
        // New devices (for example after waking from sleep) follow the current mode.
        bus.connect(kService, kDevicePath, QStringLiteral("org.kde.KWin.InputDeviceManager"), QStringLiteral("deviceAdded"), this,
                    SLOT(onDevicesChanged()));
        onTabletMode(prop(QStringLiteral("/org/kde/KWin"), QStringLiteral("org.kde.KWin.TabletModeManager"), QStringLiteral("tabletMode")).toBool());
    }

public Q_SLOTS:
    void onTabletMode(bool tablet)
    {
        const bool hardware = prop(QStringLiteral("/org/kde/KWin"), QStringLiteral("org.kde.KWin.TabletModeManager"), QStringLiteral("tabletModeAvailable")).toBool();
        const bool folded = tablet && (testMode() || (hardware && !forcedByUser()));
        m_tablet = tablet;
        folded ? turnOff() : turnOn();
    }
    void onDevicesChanged()
    {
        QTimer::singleShot(500, this, [this] { onTabletMode(m_tablet); });
    }

private:
    QStringList readState() const
    {
        QFile f(m_state);
        if (!f.open(QIODevice::ReadOnly)) {
            return {};
        }
        return QString::fromUtf8(f.readAll()).split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    }
    void writeState(const QStringList &keys)
    {
        if (keys.isEmpty()) {
            QFile::remove(m_state);
            return;
        }
        QSaveFile f(m_state);
        if (f.open(QIODevice::WriteOnly)) {
            f.write(keys.join(QLatin1Char('\n')).toUtf8());
            f.commit();
        }
    }
    void restoreFromLastRun()
    {
        const QStringList keys = readState();
        if (keys.isEmpty()) {
            return;
        }
        for (const Device &d : internalDevices()) {
            if (keys.contains(d.key)) {
                setEnabled(d.sysName, true);
            }
        }
        writeState({});
        qInfo("sulbos-tablet-input: turned built-in devices back on after the last session");
    }
    void turnOff()
    {
        QStringList keys = readState();
        const auto devices = internalDevices();
        for (const Device &d : devices) {
            if (!keys.contains(d.key)) {
                keys << d.key;
            }
        }
        writeState(keys); // recorded before anything is switched off
        for (const Device &d : devices) {
            setEnabled(d.sysName, false);
        }
        qInfo("sulbos-tablet-input: tablet mode, %lld built-in device(s) off", static_cast<long long>(devices.size()));
    }
    void turnOn()
    {
        const QStringList keys = readState();
        if (keys.isEmpty()) {
            return;
        }
        for (const Device &d : internalDevices()) {
            if (keys.contains(d.key)) {
                setEnabled(d.sysName, true);
            }
        }
        writeState({});
        qInfo("sulbos-tablet-input: laptop mode, built-in devices on");
    }

    QString m_state;
    bool m_tablet = false;
};

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    if (!QDBusConnection::sessionBus().isConnected()) {
        qCritical("sulbos-tablet-input: no session bus");
        return 1;
    }
    TabletInput t;
    return app.exec();
}

#include "main.moc"
