pragma Singleton
import QtQuick

// Design tokens. Every surface reads colour, type, spacing, radius and motion
// from here, so the whole app moves together when a token changes.
QtObject {
    id: theme

    readonly property bool isDark: themeController.isDark

    // ------------------------------------------------------------
    // Solid surfaces — everything scientific sits on these
    // ------------------------------------------------------------
    readonly property color windowBackground: isDark ? "#141814" : "#F5F7F4"
    readonly property color surfaceColor: isDark ? "#1C211C" : "#FFFFFF"
    readonly property color surfaceSecondary: isDark ? "#212721" : "#F8FAF7"
    readonly property color borderColor: isDark ? "#2D342D" : "#E5EAE4"
    readonly property color controlBorder: isDark ? "#384138" : "#D9E0D8"
    readonly property color rowHover: isDark ? "#232923" : "#F6F9F5"
    readonly property color rowSelected: isDark ? "#25332A" : "#E5F0E7"
    readonly property color controlHover: isDark ? "#283028" : "#F1F5F0"
    readonly property color controlPressed: isDark ? "#303930" : "#E8EEE7"

    // ------------------------------------------------------------
    // Glass — navigation, toolbar and transient surfaces only
    // ------------------------------------------------------------
    readonly property color glassFillColor: isDark ? Qt.rgba(0.125, 0.149, 0.125, 0.74) : Qt.rgba(1, 1, 1, 0.70)
    readonly property color glassPopoverFill: isDark ? Qt.rgba(0.133, 0.157, 0.133, 0.86) : Qt.rgba(1, 1, 1, 0.84)
    readonly property color glassBorderColor: isDark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.14, 0.22, 0.16, 0.10)
    readonly property color glassHighlight: isDark ? Qt.rgba(1, 1, 1, 0.045) : Qt.rgba(1, 1, 1, 0.75)
    readonly property color glassHover: isDark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0.21, 0.36, 0.26, 0.055)
    readonly property color glassPressed: isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0.21, 0.36, 0.26, 0.10)
    readonly property color glassSelected: isDark ? Qt.rgba(0.50, 0.71, 0.55, 0.20) : Qt.rgba(0.784, 0.871, 0.804, 0.60)
    readonly property color glassField: isDark ? Qt.rgba(1, 1, 1, 0.055) : Qt.rgba(0.21, 0.30, 0.23, 0.05)
    readonly property real shadowStrength: isDark ? 2.4 : 1
    readonly property color scrimColor: isDark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0.12, 0.17, 0.13, 0.22)

    // ------------------------------------------------------------
    // Text
    // ------------------------------------------------------------
    readonly property color textColor: isDark ? "#E8EDE7" : "#202820"
    readonly property color subtleTextColor: isDark ? "#9DAA9F" : "#66726A"
    readonly property color mutedTextColor: isDark ? "#7E8B81" : "#748077"
    readonly property color placeholderColor: isDark ? "#6C786F" : "#97A19A"

    // ------------------------------------------------------------
    // Accent
    // ------------------------------------------------------------
    readonly property color accentColor: isDark ? "#8FB89A" : "#63856D"
    readonly property color forestColor: isDark ? "#A9CFB3" : "#365B43"
    readonly property color primaryFill: isDark ? "#3F6A4E" : "#365B43"
    readonly property color primaryHover: isDark ? "#47765A" : "#41694E"
    readonly property color primaryPressed: isDark ? "#365C43" : "#2C4C37"
    readonly property color primaryInk: "#FFFFFF"
    readonly property color mintSurface: isDark ? "#25332A" : "#E5F0E7"
    readonly property color pastelGreen: isDark ? "#3A5342" : "#C8DECD"
    readonly property color focusRing: isDark ? Qt.rgba(0.56, 0.72, 0.60, 0.65) : Qt.rgba(0.39, 0.52, 0.43, 0.55)

    readonly property color errorColor: isDark ? "#DE9890" : "#A4483F"
    readonly property color errorSurface: isDark ? "#35231F" : "#FAEFED"
    readonly property color warningColor: isDark ? "#D9BC82" : "#94702A"
    readonly property color successColor: isDark ? "#8FC79E" : "#4B8A5F"

    // ------------------------------------------------------------
    // Spacing
    // ------------------------------------------------------------
    readonly property int spacingTiny: 4
    readonly property int spacingSmall: 8
    readonly property int spacingCompact: 12
    readonly property int spacingMedium: 16
    readonly property int spacingLarge: 24
    readonly property int spacingXLarge: 32

    readonly property int shellMargin: 12
    readonly property int toolbarHeight: 44
    // Where page content starts, clear of the floating toolbar.
    readonly property int pageTopInset: shellMargin + toolbarHeight + 20

    readonly property int controlHeight: 30
    readonly property int rowHeight: 34
    readonly property int inspectorWidth: 340

    // ------------------------------------------------------------
    // Radius
    // ------------------------------------------------------------
    readonly property int radiusControl: 7
    readonly property int radiusCard: 10
    readonly property int radiusFloating: 12

    // ------------------------------------------------------------
    // Type
    // ------------------------------------------------------------
    readonly property int fontSizeCaption: 11
    readonly property int fontSizeLabel: 12
    readonly property int fontSizeNormal: 13
    readonly property int fontSizeBodyLarge: 15
    readonly property int fontSizeSection: 17
    readonly property int fontSizeTitle: 26

    readonly property string fontFamilyMono: Qt.platform.os === "osx" ? "Menlo" : Qt.platform.os === "windows" ? "Consolas" : "monospace"

    // ------------------------------------------------------------
    // Motion — short, no bounce or overshoot
    // ------------------------------------------------------------
    readonly property bool reduceMotion: themeController.reduceMotion
    readonly property int animationFast: reduceMotion ? 0 : 140
    readonly property int animationMedium: reduceMotion ? 0 : 200
    readonly property int easingStandard: Easing.OutCubic
}
