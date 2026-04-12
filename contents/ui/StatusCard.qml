import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3

Item {
    id: root

    property string title: ""
    property string message: ""
    property bool busy: false
    readonly property color outlineColor: Qt.rgba(
        Kirigami.Theme.textColor.r,
        Kirigami.Theme.textColor.g,
        Kirigami.Theme.textColor.b,
        0.12
    )

    implicitWidth: Kirigami.Units.gridUnit * 20
    implicitHeight: Kirigami.Units.gridUnit * 18

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.largeSpacing
        color: Kirigami.Theme.alternateBackgroundColor
        border.width: 1
        border.color: root.outlineColor
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.gridUnit * 4
        spacing: Kirigami.Units.largeSpacing

        PlasmaComponents3.BusyIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.busy
            running: root.busy
        }

        PlasmaComponents3.Label {
            width: parent.width
            text: root.title
            color: Kirigami.Theme.textColor
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 5
            font.weight: Font.DemiBold
        }

        PlasmaComponents3.Label {
            width: parent.width
            text: root.message
            color: Kirigami.Theme.neutralTextColor
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
        }
    }
}
