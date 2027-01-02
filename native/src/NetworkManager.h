#pragma once

#include <QObject>
#include <QUrl>
#include <QByteArray>
#include <QString>
#include <QNetworkAccessManager>
#include <QNetworkRequest>

class QNetworkReply;

// ============================================================
// NetworkManager — modular HTTP client with retry, rate limiting,
// and download support for BioLab Studio.
//
// get()/post()/download() are plain one-shot requests: the caller
// owns the returned QNetworkReply and connects to its own signals,
// the same pattern used by NcbiClient/EnaClient/DdbjClient/UniProtClient.
// initiateGet() is the retry-aware entry point (intended for QML,
// where there is no reply pointer to hold onto): it retries with
// exponential backoff internally and reports the final outcome via
// requestFinished()/downloadError().
// ============================================================

class NetworkManager : public QObject
{
    Q_OBJECT
    Q_DISABLE_COPY(NetworkManager)

public:
    explicit NetworkManager(QObject *parent = nullptr);
    ~NetworkManager();

    // === Timeout & Retry Configuration ===

    int defaultTimeoutMs() const;
    void setDefaultTimeoutMs(int ms);

    int maxRetries() const;
    void setMaxRetries(int retries);

    int baseBackoffMs() const;
    void setBaseBackoffMs(int ms);

    int maxBackoffMs() const;
    void setMaxBackoffMs(int ms);

    void setRateLimit(int requestsPerSecond);
    bool isRateLimited() const;

    // === Public API ===

    QNetworkReply *get(const QUrl &url, int timeoutMs = -1);
    QNetworkReply *post(const QUrl &url, const QByteArray &body, int timeoutMs = -1);
    QNetworkReply *download(const QUrl &url, qint64 maxSize = 0, int timeoutMs = -1);

    // Initiate a GET with retry logic (call from QML context)
    Q_INVOKABLE void initiateGet(const QUrl &url, int timeoutMs = -1);

    // === Singleton access ===

    static NetworkManager *instance();

    QNetworkAccessManager *manager();

signals:
    // Request completion (only emitted by initiateGet's retry path)
    void requestFinished(const QByteArray &data, const QString &error, qint64 retryCount);

    // Download signals
    void downloadProgress(qint64 bytesReceived, qint64 bytesTotal);
    void downloadCompleted(const QByteArray &data, const QString &urlString);
    void downloadError(const QString &error);

    // Rate limit
    void rateLimitHit();

private:
    QNetworkRequest buildRequest(const QUrl &url, int timeoutMs) const;
    bool isRetryableError(int networkError) const;
    void retryGet(const QNetworkRequest &request, qint64 retryCount);

    QNetworkAccessManager m_manager;

    int m_defaultTimeoutMs {15000};
    int m_maxRetries {3};
    int m_baseBackoffMs {1000};
    int m_maxBackoffMs {30000};
    int m_rateLimitPerSec {0};

    static NetworkManager *s_instance;
};
