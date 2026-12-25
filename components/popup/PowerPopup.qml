import QtQuick
import "../layout"
import "../animations/containers"
import "../theme"

Item {
    id: root

    required property var settings
    required property var powerManager

    property real sharedSurfaceParentRadius: settings.powerPopupRadius

    property real sharedSurfaceSideInset: 0
    property bool active: false

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    implicitWidth: settings.powerPopupWidth
    implicitHeight: settings.powerPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // POWER MODE
    // =================================

    function modeTitle(mode) {
        switch (mode) {
        case "lite": return "Lite"
        case "eco": return "Eco"
        case "max": return "Max"
        default: return "Unknown"
        }
    }

    function modeDescription(mode) {
        switch (mode) {
        case "lite": return "Balanced"
        case "eco": return "Saver"
        case "max": return "Performance"
        default: return ""
        }
    }

    function activateMode(mode) {
        if (!powerManager.setMode(mode))
            console.warn("[Power] Unable to activate:", mode)
    }

    readonly property real batteryProgress: Math.max(0, Math.min(100, powerManager.batteryPercentage)) / 100

    // =================================
    // MAIN SURFACE
    // =================================

    SmoothRectangle {
        anchors.fill: parent

        radius: root.sharedSurfaceRadius
        smoothness: root.settings.cornerSmoothness

        color: root.settings.islandColors.power.surface

        border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0

        border.color: root.settings.surfaceOutlineColor
    }

    // =================================
    // CONTENT MOTION
    // =================================

    MotionReveal {

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

        Column {
            anchors.fill: parent

        anchors.margins: root.settings.powerContentPadding

        spacing: root.settings.powerPopupSectionSpacing

        // ---------------------------------
        // HEADER: BATTERY GAUGE, LEVEL, STATE, TIME
        // ---------------------------------

        PopupHero {
            id: hero

            width: parent.width
            height: root.settings.powerHeroHeight

            accent: root.settings.islandColors.power.accent
            // Concentric with the popup surface; the mode tiles and battery card
            // sit at the same inset, so they share this radius.
            radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.powerContentPadding)
            smoothness: root.settings.cornerSmoothness

            readonly property bool hasBattery: root.powerManager.batteryPercentage >= 0
            readonly property bool charging: root.powerManager.batteryStatus === "Charging"

            HeroGauge {
                id: gauge

                motionEnabled: root.settings.motion.global.motionEnabled

                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter

                width: 74
                height: 74

                ink: hero.ink
                fraction: root.batteryProgress

                BatteryIcon {
                    settings: root.settings

                    anchors.centerIn: parent
                    height: 20

                    percent: root.powerManager.batteryPercentage
                    charging: hero.charging
                    lowPower: root.powerManager.activeMode === "eco"
                    showPercent: false

                    tintColor: hero.ink
                }
            }

            Column {
                anchors.left: gauge.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter

                spacing: 1

                Text {
                    textFormat: Text.PlainText
                    text: hero.hasBattery ? root.powerManager.batteryPercentage + "%" : "No battery"

                    color: hero.ink

                    font.family: root.settings.fontFamily
                    font.pixelSize: hero.hasBattery ? 32 : 22
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.6
                    font.features: { "tnum": 1 }
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    text: root.powerManager.batteryStatus || "Unknown"

                    color: hero.ink
                    opacity: 0.94

                    font.family: root.settings.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    visible: text !== ""
                    text: root.powerManager.batteryTimeText

                    color: hero.inkSoft

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                    font.features: { "tnum": 1 }
                }
            }
        }

        // ---------------------------------
        // POWER MODE TITLE
        // ---------------------------------

        Item {
            width: parent.width
            height: 18

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                text: "Power mode"

                color: root.settings.islandColors.power.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: 11
            }
        }

        // ---------------------------------
        // POWER MODE CARDS
        // ---------------------------------

        Row {
            id: modeRow

            width: parent.width
            height: root.settings.powerModeTileHeight

            spacing: root.settings.powerModeTileSpacing

            Repeater {
                model: ["lite", "eco", "max"]

                delegate: SmoothRectangle {
                    id: modeCard

                    required property string modelData

                    readonly property bool selected: root.powerManager.activeMode === modelData

                    readonly property bool available: modelData !== "max" || root.powerManager.maxModeAvailable

                    width: (modeRow.width - root.settings.powerModeTileSpacing * 2) / 3

                    height: modeRow.height

                    radius: hero.radius
                    smoothness: root.settings.cornerSmoothness

                    // The chosen mode wears the header's gradient.
                    color: selected
                        ? hero.tones.top
                        : cardHover.hovered
                        ? root.settings.islandColors.power.cardHover
                        : root.settings.islandColors.power.card
                    endColor: selected ? hero.tones.bottom : color

                    opacity: available ? 1 : 0.42

                    Column {
                        anchors.centerIn: parent

                        spacing: 4

                        AdaptiveIcon {
                            settings: root.settings

                            anchors.horizontalCenter: parent.horizontalCenter

                            width: 23
                            height: 23

                            source: root.settings.powerModeIconSource(modeCard.modelData)

                            tintColor: modeCard.selected
                                ? hero.ink
                                : root.settings.islandColors.power.text

                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter

                            text: root.modeTitle(modeCard.modelData)

                            color: modeCard.selected
                                ? hero.ink
                                : root.settings.islandColors.power.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.horizontalCenter: parent.horizontalCenter

                            text: modeCard.available
                                ? root.modeDescription(modeCard.modelData)
                                : "Unavailable"

                            color: modeCard.selected
                                ? hero.ink
                                : root.settings.islandColors.power.secondaryText

                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    HoverHandler {
                        id: cardHover

                        enabled: modeCard.available

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        enabled: modeCard.available

                        onTapped: root.activateMode(modeCard.modelData)
                    }
                }
            }
        }

        // ---------------------------------
        // BATTERY DETAILS
        // ---------------------------------

        SmoothRectangle {
            id: detailsCard

            width: parent.width
            height: root.settings.powerBatteryCardHeight

            radius: hero.radius
            smoothness: root.settings.cornerSmoothness

            color: root.settings.islandColors.power.card

            readonly property var rows: [
                { label: "Power rate", value: root.powerManager.batteryRateText },
                { label: "Battery health", value: root.powerManager.batteryHealthText },
                { label: "Energy", value: root.powerManager.batteryEnergyText }
            ]

            Column {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 6
                anchors.bottomMargin: 6

                Repeater {
                    model: detailsCard.rows

                    Item {
                        id: detailRow

                        required property var modelData
                        required property int index

                        width: parent.width
                        height: (detailsCard.height - 12) / detailsCard.rows.length

                        Text {
                            textFormat: Text.PlainText
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter

                            text: detailRow.modelData.label

                            color: root.settings.islandColors.power.secondaryText

                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter

                            text: detailRow.modelData.value || "--"

                            color: root.settings.islandColors.power.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.features: { "tnum": 1 }
                        }

                        Rectangle {
                            visible: detailRow.index > 0
                            anchors.top: parent.top
                            width: parent.width
                            height: 1
                            color: root.settings.islandColors.power.progressTrack
                        }
                    }
                }
            }
        }
    }
    }
}