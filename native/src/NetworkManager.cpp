#include "NetworkManager.h"

#include <QNetworkReply>
#include <QTimer>
#include <QCoreApplication>

NetworkManager *NetworkManager::s_instance = nullptr;

NetworkManager::NetworkManager(QObject *parent)
    : QObject(parent)
{
}

NetworkManager::~NetworkManager()
{
    if (s_instance == this)
        s_instance = nullptr;
}

NetworkManager *NetworkManager::instance()
{
    if (!s_instance)
        s_instance = new NetworkManager(QCoreApplication::instance());
    return s_instance;
}

int NetworkManager::defaultTimeoutMs() const { return m_defaultTimeoutMs; }
void NetworkManager::setDefaultTimeoutMs(int ms) { m_defaultTimeoutMs = ms; }

int NetworkManager::maxRetries() const { return m_maxRetries; }
void NetworkManager::setMaxRetries(int retries) { m_maxRetries = retries; }

int NetworkManager::baseBackoffMs() const { return m_baseBackoffMs; }
void NetworkManager::setBaseBackoffMs(int ms) { m_baseBackoffMs = ms; }

int NetworkManager::maxBackoffMs() const { return m_maxBackoffMs; }
void NetworkManager::setMaxBackoffMs(int ms) { m_maxBackoffMs = ms; }

void NetworkManager::setRateLimit(int requestsPerSecond)
{
    m_rateLimitPerSec = requestsPerSecond;
}

bool NetworkManager::isRateLimited() const
{
    return m_rateLimitPerSec > 0;
}

QNetworkAccessManager *NetworkManager::manager()
{
    return &m_manager;
}

QNetworkRequest NetworkManager::buildRequest(const QUrl &url, int timeoutMs) const
{
    QNetworkRequest request(url);
    request.setRawHeader("User-Agent", QByteArrayLiteral("BioLabStudio/0.2.0"));
    request.setTransferTimeout(timeoutMs > 0 ? timeoutMs : m_defaultTimeoutMs);
    return request;
}

bool NetworkManager::isRetryableError(int networkError) const
{
    switch (static_cast<QNetworkReply::NetworkError>(networkError)) {
    case QNetworkReply::TimeoutError:
    case QNetworkReply::RemoteHostClosedError:
    case QNetworkReply::NetworkSessionFailedError:
    case QNetworkReply::ServiceUnavailableError:
        return true;
    default:
        return false;
    }
}

// ============================================================
// One-shot requests — caller owns the reply and its lifetime.
// ============================================================

QNetworkReply *NetworkManager::get(const QUrl &url, int timeoutMs)
{
    return m_manager.get(buildRequest(url, timeoutMs));
}

QNetworkReply *NetworkManager::post(const QUrl &url, const QByteArray &body, int timeoutMs)
{
    QNetworkRequest request = buildRequest(url, timeoutMs);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    return m_manager.post(request, body);
}

QNetworkReply *NetworkManager::download(const QUrl &url, qint64 maxSize, int timeoutMs)
{
    QNetworkReply *reply = m_manager.get(buildRequest(url, timeoutMs));

    connect(reply, &QNetworkReply::downloadProgress, this, [this](qint64 received, qint64 total) {
        emit downloadProgress(received, total);
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply, maxSize]() {
        if (reply->error() == QNetworkReply::NoError) {
            const QByteArray data = reply->readAll();
            if (maxSize > 0 && data.size() > maxSize) {
                emit downloadError(QStringLiteral("Download exceeded maximum size of %1 MB")
                                        .arg(maxSize / 1024 / 1024));
            } else {
                emit downloadCompleted(data, reply->url().toString());
            }
        } else {
            emit downloadError(QStringLiteral("Download failed: %1").arg(reply->errorString()));
        }
        reply->deleteLater();
    });

    return reply;
}

// ============================================================
// Retry-aware GET, driven entirely by value-captured state so
// there is no reference into a caller's stack frame that could
// dangle once the initiating call returns.
// ============================================================

void NetworkManager::initiateGet(const QUrl &url, int timeoutMs)
{
    retryGet(buildRequest(url, timeoutMs), 0);
}

void NetworkManager::retryGet(const QNetworkRequest &request, qint64 retryCount)
{
    QNetworkReply *reply = m_manager.get(request);

    connect(reply, &QNetworkReply::finished, this, [this, request, reply, retryCount]() {
        const QNetworkReply::NetworkError error = reply->error();

        if (error != QNetworkReply::NoError
            && isRetryableError(error)
            && retryCount < m_maxRetries) {
            qint64 backoff = m_baseBackoffMs * (1LL << retryCount);
            if (backoff > m_maxBackoffMs)
                backoff = m_maxBackoffMs;
            reply->deleteLater();
            QTimer::singleShot(backoff, this, [this, request, retryCount]() {
                retryGet(request, retryCount + 1);
            });
            return;
        }

        if (error == QNetworkReply::NoError) {
            emit requestFinished(reply->readAll(), QString(), retryCount);
        } else {
            emit requestFinished(QByteArray(), reply->errorString(), retryCount);
        }
        reply->deleteLater();
    });
}
