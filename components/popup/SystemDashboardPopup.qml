import QtQuick
import "../animations/containers"
import "../layout"
import "../data/DashboardModel.js" as DashboardModel
import "../data/SystemMetrics.js" as SystemMetrics
import "../services"
import "dashboard"
import "../theme"

Item {
    id: root

    required property var settings
    required property var systemInfo
    required property var powerManager
    // R54: an update is ready (or the updater has a problem): a quiet dot on Settings.
    property bool updateAttention: false

    property bool active: false

    // Live readings; polls only while the dashboard is open. Replaceable so
    // tests and previews can feed fixed data.
    property var metrics: SystemMetricsManager {
        active: root.active
    }

    property real sharedSurfaceParentRadius: settings.dashboardPopupRadius

    property real sharedSurfaceSideInset: settings.dashboardPopupOuterInset

    signal spotlightRequested()
    signal settingsRequested()

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(sharedSurfaceParentRadius, sharedSurfaceSideInset, width, height)

    implicitWidth: settings.dashboardPopupWidth

    implicitHeight: settings.dashboardPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // INFORMATION MODEL
    // =================================

    readonly property var memoryUsage: DashboardModel.parseUsage(systemInfo.info.memory)

    readonly property var diskUsage: DashboardModel.parseUsage(systemInfo.info.disk)

    readonly property string osName: DashboardModel.shortOs(systemInfo.info.os)

    readonly property string identityText:
        (systemInfo.info.hostname || "--")
        + " · Linux "
        + DashboardModel.shortKernel(systemInfo.info.kernel)

    readonly property string cpuText: systemInfo.info.cpu ? DashboardModel.shortCpu(systemInfo.info.cpu) : "--"

    readonly property var detailItems: [
        {
            label: "CPU",
            value: root.cpuText,
            hint: (systemInfo.info.cpu_threads || "--") + " threads"
        },
        {
            label: "GPU",
            value: DashboardModel.shortGpu(systemInfo.info.gpu),
            hint: ""
        },
        {
            label: "Swap",
            value: root.metrics.swapPercent === null
                ? "None"
                : Math.round(root.metrics.swapPercent) + "% used",
            hint: ""
        },
        {
            label: "Load average",
            value: root.metrics.load === null
                ? "--"
                : root.metrics.load.map(v => v.toFixed(2)).join("  "),
            hint: "1 · 5 · 15 min"
        }
    ]

    // One colour per metric (DashboardModel.seriesColor) and the status
    // colours for levels that need attention.
    readonly property bool dark: root.settings.isDarkAppearance
    readonly property color memoryColor: DashboardModel.seriesColor("memory", root.dark)
    readonly property color storageColor: DashboardModel.seriesColor("storage", root.dark)
    readonly property color cpuColor: DashboardModel.seriesColor("cpu", root.dark)
    readonly property color downColor: DashboardModel.seriesColor("down", root.dark)
    readonly property color upColor: DashboardModel.seriesColor("up", root.dark)

    function statusColor(level) {
        const c = root.settings.islandColors.common
        if (level === "critical") return c.error
        if (level === "warning") return c.warning
        if (level === "good") return c.success
        return c.secondaryText
    }

    readonly property string cpuLiveText:
        root.metrics.cpuPercent === null
        ? "--"
        : Math.round(root.metrics.cpuPercent) + "%"

    readonly property string cpuLiveDetail:
        root.metrics.tempC === null
        ? "No temperature sensor"
        : Math.round(root.metrics.tempC) + " °C"

    // =================================
    // LAZY SNAPSHOT
    // =================================

    onActiveChanged: {

        if (root.active)
            root.systemInfo.refresh()
    }

    // =================================
    // DASHBOARD CONTENT
    // =================================

    MotionReveal {
        anchors.fill: parent

        settings: root.settings

        active: root.active

        profile: "popup"

        // Background must participate in the same reveal lifecycle.
        SmoothRectangle {
            anchors.fill: parent

            radius: root.sharedSurfaceRadius
            smoothness: root.settings.cornerSmoothness

            color: root.settings.islandColors.common.surfaceContainer

            border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0

            border.color: root.settings.islandColors.common.outline
        }


        Column {
            anchors.fill: parent

            anchors.margins: root.settings.dashboardPopupPadding

            spacing: root.settings.dashboardPopupCardSpacing

            // =================================
            // HEADER
            // =================================

            Row {
                width: parent.width

                height: root.settings.dashboardPopupHeaderHeight

                spacing: 10

                // Spotlight search button.
                IconButton {
                    width: 32
                    height: 32
                    radius: 16
                    settings: root.settings
                    hoverColor: root.settings.islandColors.common.hover
                    icon.tintColor: root.settings.islandColors.common.text
                    icon.width: 18
                    icon.height: 18
                    icon.source: root.settings.inputIconSource("search")
                    onTapped: root.spotlightRequested()
                }

                Text {
                    id: title

                    textFormat: Text.PlainText

                    height: parent.height

                    text: "System Information"

                    color: root.settings.islandColors.common.text

                    font.family: root.settings.fontFamily

                    font.pixelSize: root.settings.dashboardPopupTitleFontSize

                    font.weight: Font.Medium

                    verticalAlignment: Text.AlignVCenter
                }

                // Reading, or why it could not be read. (It was below the cards,
                // where the popup ends; R75.)
                Text {
                    textFormat: Text.PlainText
                    width: parent.width - 84 - title.width - parent.spacing
                    height: parent.height

                    text: root.systemInfo.errorMessage || (root.systemInfo.loading ? "Updating..." : "")

                    color: root.systemInfo.errorMessage ? root.settings.islandColors.common.error : root.settings.islandColors.common.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11

                    horizontalAlignment: Text.AlignRight
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                // Settings button.
                IconButton {
                    width: 32
                    height: 32
                    radius: 16
                    settings: root.settings
                    hoverColor: root.settings.islandColors.common.hover
                    icon.tintColor: root.settings.islandColors.common.text
                    icon.width: 17
                    icon.height: 17
                    icon.source: root.settings.generalIconSource("settings")
                    icon.sourceSize: Qt.size(32, 32)
                    onTapped: root.settingsRequested()

                    // The quiet update dot.
                    Rectangle {
                        objectName: "updateDot"
                        visible: root.updateAttention
                        width: 7
                        height: 7
                        radius: 3.5
                        x: parent.width - width - 5
                        y: 5
                        color: root.settings.islandColors.common.accent
                    }
                }
            }

            // =================================
            // IDENTITY
            // =================================

            SmoothRectangle {
                id: identityCard

                width: parent.width
                height: root.settings.dashboardIdentityHeight

                // Concentric with the popup surface (not the island): every
                // dashboard card and chip below reuses this radius.
                radius: root.settings.nestedRadius(root.sharedSurfaceRadius, root.settings.dashboardPopupPadding)
                smoothness: root.settings.cornerSmoothness

                color: root.settings.dashboardAccentContainer

                // A soft sweep from the accent into the memory blue.
                sideways: true
                endColor: Qt.tint(root.settings.dashboardAccentContainer,
                                  Qt.rgba(root.memoryColor.r, root.memoryColor.g, root.memoryColor.b, 0.35))

                AdaptiveIcon {
                    id: identityLogo

                    settings: root.settings
                    tintColor: root.settings.dashboardTextOnAccentContainer

                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter

                    width: 36
                    height: 36

                    source: root.settings.resolvedOsLogoSource
                }

                Column {
                    anchors.left: identityLogo.right
                    anchors.leftMargin: 12
                    anchors.right: uptimeBadge.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter

                    spacing: 3

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width

                        text: root.osName

                        color: root.settings.dashboardTextOnAccentContainer

                        font.family: root.settings.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.DemiBold

                        elide: Text.ElideRight
                    }

                    Text {
                        textFormat: Text.PlainText
                        width: parent.width

                        text: root.identityText

                        color: root.settings.dashboardTextOnAccentContainer
                        opacity: 0.72

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11

                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    id: uptimeBadge

                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter

                    width: uptimeLabel.implicitWidth + 20
                    height: 24
                    radius: 12

                    color: root.settings.islandColors.common.surfaceContainer

                    Text {
                        textFormat: Text.PlainText
                        id: uptimeLabel

                        anchors.centerIn: parent

                        text:
                            root.systemInfo.uptimeText === "Unavailable"
                            ? "Uptime unknown"
                            : "Up " + root.systemInfo.uptimeText

                        color: root.settings.islandColors.common.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }
            }

            // =================================
            // RESOURCE GAUGES
            // =================================

            Row {
                id: gaugeRow

                width: parent.width

                spacing: root.settings.dashboardPopupCardSpacing

                readonly property real cellWidth: (width - spacing * 2) / 3

                // The popup is as tall as its content, so the gauge height is
                // a setting-derived constant (see IslandSettings.dashboardLayout).
                readonly property real cellHeight: root.settings.dashboardGaugeHeight

                RingGauge {
                    width: gaugeRow.cellWidth
                    height: gaugeRow.cellHeight

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Memory"
                    detail: DashboardModel.usageText(root.memoryUsage)

                    available: root.memoryUsage.available
                    percent: root.memoryUsage.percent
                    seriesColor: root.memoryColor
                }

                RingGauge {
                    width: gaugeRow.cellWidth
                    height: gaugeRow.cellHeight

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Storage"
                    detail: DashboardModel.usageText(root.diskUsage)

                    available: root.diskUsage.available
                    percent: root.diskUsage.percent
                    seriesColor: root.storageColor
                }

                RingGauge {
                    width: gaugeRow.cellWidth
                    height: gaugeRow.cellHeight

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Battery"
                    detail: root.powerManager.batteryAvailable ? root.powerManager.batteryStatus : "Unavailable"

                    available: root.powerManager.batteryAvailable
                    percent: root.powerManager.batteryPercentage

                    lowIsBad: true
                    warnAt: 80
                    criticalAt: 90
                    seriesColor: root.statusColor("good")
                }
            }

            // =================================
            // LIVE METRICS
            // =================================

            Row {
                id: liveRow

                width: parent.width
                height: root.settings.dashboardLiveHeight

                spacing: root.settings.dashboardPopupCardSpacing

                MetricCard {
                    width: (liveRow.width - liveRow.spacing) / 2
                    height: liveRow.height

                    radius: identityCard.radius

                    settings: root.settings

                    label: "CPU usage"
                    value: root.cpuLiveText
                    detail: root.cpuLiveDetail

                    history: root.metrics.cpuHistory
                    maxValue: 100
                    accentColor: root.cpuColor
                }

                MetricCard {
                    width: (liveRow.width - liveRow.spacing) / 2
                    height: liveRow.height

                    radius: identityCard.radius

                    settings: root.settings

                    label: "Network"
                    value: "↓ " + SystemMetrics.formatRate(root.metrics.downBytes)
                    detail: "↑ " + SystemMetrics.formatRate(root.metrics.upBytes)

                    history: root.metrics.downHistory
                    history2: root.metrics.upHistory
                    maxValue: 0
                    floor: 10240
                    accentColor: root.downColor
                    accent2Color: root.upColor
                    legendDots: true
                }
            }

            // =================================
            // HARDWARE
            // =================================

            Grid {
                id: informationGrid

                width: parent.width

                columns: 2

                spacing: root.settings.dashboardPopupCardSpacing

                readonly property real chipWidth: (informationGrid.width - informationGrid.spacing) / 2

                // CPU, with its temperature as a bar in the status colour.
                DashboardChip {
                    width: informationGrid.chipWidth
                    height: root.settings.dashboardInfoRowHeight
                    radius: identityCard.radius
                    settings: root.settings

                    label: root.detailItems[0].label + " · " + root.detailItems[0].hint
                    value: root.detailItems[0].value
                    tint: root.cpuColor
                    graphicWidth: root.metrics.tempC === null ? 0 : 44

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        visible: root.metrics.tempC !== null

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText
                            text: root.metrics.tempC === null ? "" : Math.round(root.metrics.tempC) + "°"
                            color: root.settings.islandColors.common.text
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        MiniBar {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 26
                            settings: root.settings
                            fraction: DashboardModel.temperatureFraction(root.metrics.tempC)
                            color: root.statusColor(DashboardModel.temperatureLevel(root.metrics.tempC))
                        }
                    }
                }

                DashboardChip {
                    width: informationGrid.chipWidth
                    height: root.settings.dashboardInfoRowHeight
                    radius: identityCard.radius
                    settings: root.settings

                    label: root.detailItems[1].label
                    value: root.detailItems[1].value
                    tint: root.downColor
                }

                // Swap, with how full it is as a bar.
                DashboardChip {
                    width: informationGrid.chipWidth
                    height: root.settings.dashboardInfoRowHeight
                    radius: identityCard.radius
                    settings: root.settings

                    label: root.detailItems[2].label
                    value: root.detailItems[2].value
                    tint: root.memoryColor
                    graphicWidth: root.metrics.swapPercent === null ? 0 : 56

                    MiniBar {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 56
                        height: 7
                        vertical: false
                        visible: root.metrics.swapPercent !== null
                        settings: root.settings
                        fraction: root.metrics.swapPercent === null ? 0 : root.metrics.swapPercent / 100
                        color: root.memoryColor
                    }
                }

                // Load averages as three bars against the thread count.
                DashboardChip {
                    id: loadChip

                    readonly property var bars: DashboardModel.loadBars(root.metrics.load, Number(root.systemInfo.info.cpu_threads))

                    width: informationGrid.chipWidth
                    height: root.settings.dashboardInfoRowHeight
                    radius: identityCard.radius
                    settings: root.settings

                    label: root.detailItems[3].label + " · " + root.detailItems[3].hint
                    value: root.detailItems[3].value
                    tint: root.cpuColor
                    graphicWidth: loadChip.bars.length > 0 ? 30 : 0

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Repeater {
                            model: loadChip.bars

                            MiniBar {
                                required property var modelData
                                width: 6
                                height: 26
                                settings: root.settings
                                fraction: modelData
                                color: root.cpuColor
                            }
                        }
                    }
                }
            }
        }
    }
}