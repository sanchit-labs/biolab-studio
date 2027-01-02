#pragma once

#include <QObject>
#include <QSettings>

// Persists the user's appearance and motion preferences across launches.
// Colour tokens themselves are a presentation concern and live in QML
// (Theme.qml); this class only owns the persisted booleans, which are an application-settings
// responsibility that belongs in C++.
class ThemeController final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool isDark READ isDark WRITE setDark NOTIFY isDarkChanged)
    Q_PROPERTY(bool reduceMotion READ reduceMotion WRITE setReduceMotion NOTIFY reduceMotionChanged)

public:
    explicit ThemeController(QObject *parent = nullptr);

    bool isDark() const;
    void setDark(bool dark);

    bool reduceMotion() const;
    void setReduceMotion(bool reduce);

    Q_INVOKABLE void toggle();

signals:
    void isDarkChanged();
    void reduceMotionChanged();

private:
    QSettings m_settings;
    bool m_isDark;
    bool m_reduceMotion;
};
