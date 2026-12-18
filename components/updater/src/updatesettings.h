// SulbOS Software Update page. Talks only to the fixed-verb helper units
// sulbos-update@<verb>.service through systemd; reads results from /run/sulbos-update.
#pragma once

#include <KQuickConfigModule>
#include <QDBusObjectPath>
#include <QFileSystemWatcher>
#include <QVariantMap>

class UpdateSettings : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap status READ status NOTIFY stateChanged)
    Q_PROPERTY(QVariantMap check READ check NOTIFY stateChanged)
    Q_PROPERTY(QVariantMap download READ download NOTIFY stateChanged)
    Q_PROPERTY(QString runningVerb READ runningVerb NOTIFY busyChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY busyChanged)

public:
    UpdateSettings(QObject *parent, const KPluginMetaData &data);

    QVariantMap status() const { return m_status; }
    QVariantMap check() const { return m_check; }
    QVariantMap download() const { return m_download; }
    QString runningVerb() const { return m_runningVerb; }
    bool busy() const { return !m_runningVerb.isEmpty(); }
    QString lastError() const { return m_lastError; }

    // Allowed verbs only: status, check, download, apply-now, apply-at-restart,
    // rollback, channel-stable, channel-testing.
    Q_INVOKABLE void run(const QString &verb);
    Q_INVOKABLE void refresh();
    // Restarts the PC through logind, asking first like any other restart.
    Q_INVOKABLE void restart();

Q_SIGNALS:
    void stateChanged();
    void busyChanged();

private Q_SLOTS:
    void onJobRemoved(uint id, const QDBusObjectPath &job, const QString &unit, const QString &result);

private:
    void reload();
    QVariantMap readJson(const QString &name) const;

    QVariantMap m_status;
    QVariantMap m_check;
    QVariantMap m_download;
    QString m_runningVerb;
    QString m_runningUnit;
    QString m_lastError;
    QFileSystemWatcher m_watcher;
};
