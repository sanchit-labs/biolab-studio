#include "ThemeController.h"

ThemeController::ThemeController(QObject *parent)
    : QObject(parent)
    , m_settings(QStringLiteral("BioLab Studio"), QStringLiteral("BioLabStudioNative"))
    , m_isDark(m_settings.value(QStringLiteral("ui/darkMode"), false).toBool())
    , m_reduceMotion(m_settings.value(QStringLiteral("ui/reduceMotion"), false).toBool())
{
}

bool ThemeController::isDark() const
{
    return m_isDark;
}

void ThemeController::setDark(bool dark)
{
    if (m_isDark == dark)
        return;
    m_isDark = dark;
    m_settings.setValue(QStringLiteral("ui/darkMode"), m_isDark);
    emit isDarkChanged();
}

void ThemeController::toggle()
{
    setDark(!m_isDark);
}

bool ThemeController::reduceMotion() const
{
    return m_reduceMotion;
}

void ThemeController::setReduceMotion(bool reduce)
{
    if (m_reduceMotion == reduce)
        return;
    m_reduceMotion = reduce;
    m_settings.setValue(QStringLiteral("ui/reduceMotion"), m_reduceMotion);
    emit reduceMotionChanged();
}
