#pragma once

#include <QNetworkAccessManager>
#include <QObject>
#include <QTimer>

// Tests actual reachability of a real external service (NCBI E-utilities,
// the service this app's database explorer depends on) rather than
// inferring "online" from the OS network-interface state. A Wi-Fi
// connection with no route to the internet, or NCBI being down, must show
// as not-connected here.
class NetworkStatusMonitor final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(Status status READ status NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)

public:
    enum class Status { Connecting, Online, Offline, ServiceUnavailable };
    Q_ENUM(Status)

    explicit NetworkStatusMonitor(QObject *parent = nullptr);
    ~NetworkStatusMonitor();

    Status status() const;
    QString statusText() const;

    Q_INVOKABLE void checkNow();

signals:
    void statusChanged();

private:
    void setStatus(Status status);
    void runCheck();

    QNetworkAccessManager m_manager;
    QTimer m_pollTimer;
    Status m_status {Status::Connecting};
    bool m_checkInFlight {false};
};
