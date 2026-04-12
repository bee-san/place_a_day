import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3

Item {
    id: root

    property var payload: ({})
    property bool stale: false
    property string networkMessage: ""
    readonly property bool horizontalLayout: width >= Kirigami.Units.gridUnit * 24
    readonly property color outlineColor: Qt.rgba(
        Kirigami.Theme.textColor.r,
        Kirigami.Theme.textColor.g,
        Kirigami.Theme.textColor.b,
        0.12
    )

    implicitWidth: Kirigami.Units.gridUnit * 22
    implicitHeight: Kirigami.Units.gridUnit * 28

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.largeSpacing
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: root.outlineColor
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: root.horizontalLayout ? 2 : 1
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing

            Item {
                id: heroFrame
                Layout.fillWidth: true
                Layout.fillHeight: root.horizontalLayout
                Layout.preferredWidth: root.horizontalLayout ? root.width * 0.52 : root.width
                Layout.minimumWidth: Kirigami.Units.gridUnit * 10
                Layout.preferredHeight: root.horizontalLayout
                    ? Math.max(Kirigami.Units.gridUnit * 18, detailsColumn.implicitHeight)
                    : Math.min(width * 0.76, Kirigami.Units.gridUnit * 16)

                clip: true

                Rectangle {
                    anchors.fill: parent
                    radius: Kirigami.Units.largeSpacing
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: Qt.rgba(
                                Kirigami.Theme.highlightColor.r,
                                Kirigami.Theme.highlightColor.g,
                                Kirigami.Theme.highlightColor.b,
                                0.28
                            )
                        }
                        GradientStop { position: 1.0; color: Kirigami.Theme.alternateBackgroundColor }
                    }
                }

                Image {
                    anchors.fill: parent
                    source: root.payload.imageUrl || ""
                    asynchronous: true
                    cache: true
                    fillMode: Image.PreserveAspectCrop
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.12)
                    radius: Kirigami.Units.largeSpacing
                }
            }

            ColumnLayout {
                id: detailsColumn
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Kirigami.Units.smallSpacing

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 7
                    font.weight: Font.DemiBold
                    maximumLineCount: root.horizontalLayout ? 3 : 2
                    color: Kirigami.Theme.textColor
                    text: root.payload.displayName || root.payload.title || ""
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: [root.payload.region, root.payload.kind].filter(function(part) {
                        return !!part;
                    }).join(" · ")
                    color: Kirigami.Theme.neutralTextColor
                    wrapMode: Text.Wrap
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: root.payload.extract || ""
                    wrapMode: Text.Wrap
                    maximumLineCount: root.horizontalLayout ? 11 : 8
                    elide: Text.ElideRight
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Button {
                        text: i18n("Open in Wikipedia")
                        icon.name: "document-open-remote"
                        enabled: !!root.payload.articleUrl
                        onClicked: Qt.openUrlExternally(root.payload.articleUrl)
                    }
                }
            }
        }

        Column {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                width: parent.width
                visible: !!root.networkMessage
                text: root.stale
                    ? i18n("Showing cached data. %1", root.networkMessage)
                    : root.networkMessage
                wrapMode: Text.Wrap
                color: Kirigami.Theme.neutralTextColor
                font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
            }

        }
    }
}
