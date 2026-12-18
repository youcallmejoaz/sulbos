#include "updatesettings.h"

#include <KLocalizedString>
#include <KPluginFactory>

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>

K_PLUGIN_CLASS_WITH_JSON(UpdateSettings, "kcm_sulbos_update.json")

namespace
{
const QString s_stateDir = QStringLiteral("/run/sulbos-update");
const QStringList s_verbs = {
    QStringLiteral("status"),
    QStringLiteral("check"),
    QStringLiteral("download"),
    QStringLiteral("apply-now"),
    QStringLiteral("apply-at-restart"),
    QStringLiteral("rollback"),
    QStringLiteral("channel-stable"),
    QStringLiteral("channel-testing"),
};
const QString s_systemd = QStringLiteral("org.freedesktop.systemd1");
const QString s_systemdPath = QStringLiteral("/org/freedesktop/systemd1");
const QString s_manager = QStringLiteral("org.freedesktop.systemd1.Manager");
}

UpdateSettings::UpdateSettings(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);

    auto bus = QDBusConnection::systemBus();
    bus.call(QDBusMessage::createMethodCall(s_systemd, s_systemdPath, s_manager, QStringLiteral("Subscribe")));
    bus.connect(s_systemd,
                s_systemdPath,
                s_manager,
                QStringLiteral("JobRemoved"),
                this,
                SLOT(onJobRemoved(uint, QDBusObjectPath, QString, QString)));

    if (QFile::exists(s_stateDir)) {
        m_watcher.addPath(s_stateDir);
    }
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &UpdateSettings::reload);

    reload();
    refresh();
}

QVariantMap UpdateSettings::readJson(const QString &name) const
{
    QFile f(s_stateDir + QLatin1Char('/') + name + QStringLiteral(".json"));
    if (!f.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QJsonDocument::fromJson(f.readAll()).object().toVariantMap();
}

void UpdateSettings::reload()
{
    if (!m_watcher.directories().contains(s_stateDir) && QFile::exists(s_stateDir)) {
        m_watcher.addPath(s_stateDir);
    }
    m_status = readJson(QStringLiteral("status"));
    m_check = readJson(QStringLiteral("check"));
    m_download = readJson(QStringLiteral("download"));
    Q_EMIT stateChanged();
}

void UpdateSettings::refresh()
{
    run(QStringLiteral("status"));
}

void UpdateSettings::run(const QString &verb)
{
    if (!s_verbs.contains(verb) || busy()) {
        return;
    }
    m_runningVerb = verb;
    m_runningUnit = QStringLiteral("sulbos-update@%1.service").arg(verb);
    m_lastError.clear();
    Q_EMIT busyChanged();

    auto msg = QDBusMessage::createMethodCall(s_systemd, s_systemdPath, s_manager, QStringLiteral("StartUnit"));
    msg << m_runningUnit << QStringLiteral("replace");
    // Lets polkit ask for the password for installing and restoring, like macOS.
    msg.setInteractiveAuthorizationAllowed(true);
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg, 10 * 60 * 1000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *w) {
        QDBusPendingReply<QDBusObjectPath> reply = *w;
        w->deleteLater();
        if (reply.isError()) {
            m_lastError = reply.error().name() == QStringLiteral("org.freedesktop.DBus.Error.AccessDenied")
                ? i18n("Your password is needed to do this.")
                : reply.error().message();
            m_runningVerb.clear();
            m_runningUnit.clear();
            Q_EMIT busyChanged();
        }
    });
}

void UpdateSettings::restart()
{
    auto msg = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.login1"),
                                              QStringLiteral("/org/freedesktop/login1"),
                                              QStringLiteral("org.freedesktop.login1.Manager"),
                                              QStringLiteral("Reboot"));
    msg << true;
    msg.setInteractiveAuthorizationAllowed(true);
    QDBusConnection::systemBus().asyncCall(msg);
}

void UpdateSettings::onJobRemoved(uint, const QDBusObjectPath &, const QString &unit, const QString &result)
{
    if (unit != m_runningUnit) {
        return;
    }
    const QString finished = m_runningVerb;
    if (result != QStringLiteral("done")) {
        const QVariantMap r = readJson(finished);
        m_lastError = r.value(QStringLiteral("error")).toString();
        if (m_lastError.isEmpty()) {
            m_lastError = i18n("Something went wrong. Nothing on your PC was changed.");
        }
    }
    m_runningVerb.clear();
    m_runningUnit.clear();
    reload();
    Q_EMIT busyChanged();
    // Keep the version and "previous version" lines current after any change.
    if (finished != QStringLiteral("status")) {
        run(QStringLiteral("status"));
    }
}

#include "updatesettings.moc"
