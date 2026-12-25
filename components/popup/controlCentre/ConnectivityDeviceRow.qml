import QtQuick
import "../../data/ConnectivityModel.js" as Model
import "../../layout"
import ".."

// One network or device: its name, what it is doing, and its buttons.
Item {
    id: row

    // Which one, for ConnectivityDetails (the controller).
    required property string key
    required property var controller

    readonly property var settings: controller.settings
    readonly property var manager: controller.manager
    readonly property bool isWifi: controller.isWifi

    // Null for a moment when it has just gone.
    readonly property var target: controller.targetOf(key)

    readonly property string security: isWifi && target ? manager.wifiSecurity(target) : ""
    readonly property int signal: isWifi && target ? Model.signalPercent(target.signalStrength) : 0
    readonly property bool known: target !== null && (isWifi ? target.known : target.paired) === true

    readonly property string rowState:
        target === null ? ""
        : isWifi ? Model.wifiState(manager.networkState(target), known)
        : Model.bluetoothState(manager.bluetoothStateWord(target), known, target.pairing === true)

    readonly property bool failed: isWifi && target !== null && controller.failedWifiNetwork === target

    readonly property string title:
        target === null ? ""
        : isWifi ? String(target.name || "")
        : Model.deviceTitle(target.name, target.deviceName, target.address)

    readonly property string status:
        target === null ? ""
        : isWifi ? Model.wifiShortText(rowState, security, signal, failed ? controller.wifiFailureText : "")
        : Model.bluetoothStatusText(rowState, manager.bluetoothBattery(target))

    readonly property var actions:
        target === null ? []
        : isWifi ? Model.wifiActions(rowState, security, known)
        : Model.bluetoothActions(rowState)

    readonly property var actionLabels: ({
        connect: "Connect",
        disconnect: "Disconnect",
        cancel: "Cancel",
        pair: "Pair",
        forget: "Forget"
    })

    height: settings.controlCentreDeviceRowHeight

    Rectangle {
        anchors.fill: parent

        radius: row.settings.popupNestedInset
        color: row.rowState === "connected" ? row.settings.islandColors.common.selected : "transparent"
    }

    AdaptiveIcon {
        id: icon

        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        width: 18
        height: 18

        settings: row.settings
        source: row.settings.controlCentreAssetIconSource(row.isWifi ? "wifi" : "device")
        tintColor: row.settings.islandColors.controlCentre.secondaryText
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: bars.visible ? bars.left : buttons.left
        anchors.rightMargin: 8

        Text {
            textFormat: Text.PlainText
            width: parent.width
            height: 20

            text: row.title
            color: row.settings.islandColors.controlCentre.text

            font.family: row.settings.fontFamily
            font.pixelSize: 11
            font.weight: Font.Medium

            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width
            height: 16

            text: row.status
            color: row.failed
                ? row.settings.islandColors.common.error
                : row.settings.islandColors.controlCentre.secondaryText

            font.family: row.settings.fontFamily
            font.pixelSize: 11

            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    Row {
        id: bars

        anchors.right: buttons.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        visible: row.isWifi

        width: 18
        height: 16
        spacing: 2

        Repeater {
            model: 4

            delegate: Rectangle {
                required property int index

                anchors.verticalCenter: parent.verticalCenter

                width: 3
                height: 4 + index * 3
                radius: 1.5

                color: index < Model.signalBars(row.signal)
                    ? row.settings.islandColors.controlCentre.accent
                    : row.settings.islandColors.controlCentre.outline
            }
        }
    }

    Row {
        id: buttons

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        spacing: 4

        Repeater {
            model: row.actions

            delegate: CapsuleButton {
                required property string modelData

                readonly property bool starts: modelData === "connect" || modelData === "pair"

                width: modelData === "forget" ? 58 : 76
                height: 26

                settings: row.settings
                text: row.actionLabels[modelData]

                color: starts ? row.settings.islandColors.common.accentContainer
                    : modelData === "forget" ? row.settings.islandColors.controlCentre.elevated
                    : row.settings.islandColors.common.hover
                textColor: starts
                    ? row.settings.islandColors.common.textOnAccentContainer
                    : row.settings.islandColors.controlCentre.text

                fontSize: 11
                weight: Font.Medium

                onTapped: row.controller.run(modelData, row.target)
            }
        }
    }
}
