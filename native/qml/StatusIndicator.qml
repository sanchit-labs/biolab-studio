import QtQuick

// Small dot that always has a word beside it or in its tooltip.
Rectangle {
    property string tone: "neutral"

    implicitWidth: 7
    implicitHeight: 7
    radius: 3.5
    color: tone === "good" ? Theme.successColor : tone === "warning" ? Theme.warningColor
         : tone === "bad" ? Theme.errorColor : Theme.placeholderColor
    Behavior on color { ColorAnimation { duration: Theme.animationMedium } }
}
