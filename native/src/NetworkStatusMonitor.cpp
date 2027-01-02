#include "NetworkStatusMonitor.h"

#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QTimer>
#include <QDateTime>
#include <QDebug>
#include <QCoreApplication>

// ============================================================
// Probed URL — NCBI E-utilities einfo endpoint
// This is the real service this app's database explorer depends on,
// so "online" means "NCBI is reachable", not just "Wi-Fi is on".
// ============================================================

namespace {
const char *kProbeUrl = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/einfo.fcgi";
constexpr int kProbeTimeoutMs = 6000;
constexpr int kPollIntervalMs = 30000;
} // anonymous namespace

NetworkStatusMonitor::NetworkStatusMonitor(QObject *parent)
    : QObject(parent)
    , m_status(Status::Connecting)
    , m_checkInFlight(false)
{
    m_pollTimer.setInterval(kPollIntervalMs);
    connect(&m_pollTimer, &QTimer::timeout, this, &NetworkStatusMonitor::runCheck);
    m_pollTimer.start();
    // First check shortly after startup, not on the full interval.
    QTimer::singleShot(250, this, &NetworkStatusMonitor::runCheck);
}

NetworkStatusMonitor::~NetworkStatusMonitor() {
    m_pollTimer.stop();
}

NetworkStatusMonitor::Status NetworkStatusMonitor::status() const
{
    return m_status;
}

QString NetworkStatusMonitor::statusText() const
{
    switch (m_status) {
    case Status::Connecting:
        return QStringLiteral("Checking connection…");
    case Status::Online:
        return QStringLiteral("Online · NCBI reachable");
    case Status::Offline:
        return QStringLiteral("Offline");
    case Status::ServiceUnavailable:
        return QStringLiteral("NCBI unavailable");
    }
    return {};
}

void NetworkStatusMonitor::checkNow()
{
    // Only an explicit check shows "Checking…"; background polls keep the
    // last known status on screen until a new result arrives.
    setStatus(Status::Connecting);
    runCheck();
}

void NetworkStatusMonitor::setStatus(Status status)
{
    if (m_status == status)
        return;
    m_status = status;
    emit statusChanged();
}

void NetworkStatusMonitor::runCheck()
{
    if (m_checkInFlight)
        return;
    m_checkInFlight = true;

    QNetworkRequest request{QUrl(QString::fromLatin1(kProbeUrl))};
    request.setTransferTimeout(kProbeTimeoutMs);

    // GET, not HEAD: E-utilities answers HEAD with 405 even when it is up.
    QNetworkReply *reply = m_manager.get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        m_checkInFlight = false;

        if (reply->error() == QNetworkReply::NoError) {
            setStatus(Status::Online);
            return;
        }
        // Any HTTP status means the network path works and NCBI itself refused.
        if (reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).isValid()) {
            setStatus(Status::ServiceUnavailable);
            return;
        }
        setStatus(Status::Offline);
    });
}