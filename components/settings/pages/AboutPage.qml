import QtQuick
import ".."
import "../AboutInfo.js" as AboutInfo

Column {
    id: root

    required property var settings
    property var capabilities: null
    property string appVersion: ""
    property string configDirectory: ""

    // SystemInfoManager, for the This computer tab (was the System Info page until R54).
    property var systemInfo: null

    width: parent ? parent.width : 400
    spacing: 12

    readonly property bool hasService: root.systemInfo !== null
    readonly property var info: root.hasService && root.systemInfo.info ? root.systemInfo.info : ({})

    function field(name) {
        const value = root.info[name]
        return value === undefined || value === "Unavailable" ? "" : String(value)
    }

    function joined(first, second, glue) {
        const a = root.field(first)
        const b = root.field(second)

        if (a === "")
            return ""

        return b === "" ? a : a + glue + b
    }

    property bool infoRead: false
    function readInfo() {
        if (root.currentTab === "computer" && root.hasService && !root.infoRead) {
            root.infoRead = true
            root.systemInfo.refresh()
        }
    }
    onCurrentTabChanged: root.readInfo()
    Component.onCompleted: root.readInfo()

    // Opens a web link (R65). Tests replace it to record the link instead.
    property var openLink: function (url) { Qt.openUrlExternally(url) }
    // Only the project's own GitHub pages open (AboutInfo.isOpenable).
    function visit(url) {
        if (AboutInfo.isOpenable(url))
            root.openLink(url)
    }

    // A badge like the README's: a grey label and a coloured value (R65).
    component Badge: Item {
        id: badge

        required property var modelData

        readonly property bool linked: modelData.url !== ""
        readonly property color toneColor: ({
            green: "#2E7D32", blue: "#1565C0", cyan: "#00697A", purple: "#5B4BC4"
        })[modelData.tone] || "#2E7D32"

        objectName: "badge-" + modelData.id
        implicitWidth: labelText.implicitWidth + valueText.implicitWidth + 24
        implicitHeight: 22
        width: implicitWidth
        height: implicitHeight

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: badge.toneColor
            opacity: badgeHover.hovered && badge.linked ? 0.85 : 1
        }

        Rectangle {
            id: labelBack
            width: labelText.implicitWidth + 12
            height: parent.height
            radius: height / 2
            color: "#4A4F57"

            // Square on the side that meets the value.
            Rectangle {
                anchors.right: parent.right
                width: parent.radius
                height: parent.height
                color: parent.color
            }
        }

        Text {
            id: labelText
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: badge.modelData.label
            color: "#FFFFFF"
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: Font.DemiBold
        }

        Text {
            id: valueText
            x: labelBack.width + 6
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: badge.modelData.value
            color: "#FFFFFF"
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(10)
            font.weight: Font.DemiBold
        }

        HoverHandler {
            id: badgeHover
            enabled: badge.linked
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            enabled: badge.linked
            onTapped: root.visit(badge.modelData.url)
        }
    }

    readonly property var tabs: [{ id: "computer", label: "This computer" }, { id: "dynoshell", label: "DynoShell" }]
    property string currentTab: "computer"

    // This computer (was the System Info page until R54); read once when the tab opens.
    SettingsTabPane {
        tab: "computer"
        spacing: 4

        PageStage {
            settings: root.settings
            mode: "system"
        }

        SettingsSection {
            settings: root.settings
            heading: "This computer"
            icon: "system"
        }

        SettingsHint {
            settings: root.settings
            visible: !root.hasService
            text: "System information is not available in this window."
        }

        SettingsHint {
            settings: root.settings
            visible: root.hasService && root.systemInfo.errorMessage !== ""
            text: root.hasService ? root.systemInfo.errorMessage : ""
            color: root.settings.popupColors.common.error
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Device name"
            icon: "system"
            value: root.field("hostname")
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Operating system"
            icon: "logo"
            value: root.field("os")
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Kernel"
            icon: "layers"
            value: root.field("kernel")
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Session"
            icon: "user"
            value: root.joined("session", "session_type", " on ")
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Processor"
            icon: "cpu"
            value: root.field("cpu") === ""
                ? ""
                : root.field("cpu") + (root.field("cpu_threads") !== "" ? " (" + root.field("cpu_threads") + " threads)" : "")
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Graphics"
            icon: "display"
            value: root.field("gpu")
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Memory"
            icon: "memory"
            value: root.hasService ? root.systemInfo.memoryText : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Storage"
            icon: "storage"
            value: root.hasService ? root.systemInfo.diskText : ""
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.hasService

            label: "Uptime"
            icon: "clock"
            value: root.hasService ? root.systemInfo.uptimeText : ""
        }

        Item {
            width: 1
            height: 10
        }

        SettingsButton {
            settings: root.settings
            visible: root.hasService

            label: root.hasService && root.systemInfo.loading ? "Reading..." : "Refresh"
            enabled: root.hasService && !root.systemInfo.loading

            onClicked: root.systemInfo.refresh()
        }
    }

    SettingsTabPane {
        tab: "dynoshell"
        spacing: 12

        PageStage {
            settings: root.settings
            mode: "about"
            label: root.appVersion !== "" ? "Version " + root.appVersion : ""
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            text: root.appVersion !== ""
                ? "DynoShell " + root.appVersion
                : "DynoShell"
            color: root.settings.popupColors.common.text
            font.pixelSize: root.settings.textSize(13)
            font.weight: root.settings.normalFontWeight
        }

        SettingsHint {
            settings: root.settings
            text: "A modular Quickshell desktop shell for Hyprland, built around a centralized geometry, appearance and motion system."
        }

        // The developer and the project (R65): public GitHub links only.
        SettingsSection {
            settings: root.settings
            heading: "Who makes DynoShell"
            icon: "about"
            description: "Made by one developer and shared under the " + AboutInfo.PROJECT.license + " licence."
        }

        SettingsListRow {
            objectName: "about-developer"
            settings: root.settings
            title: AboutInfo.DEVELOPER.name
            subtitle: AboutInfo.DEVELOPER.role + " · github.com/" + AboutInfo.DEVELOPER.name
            actions: [{ id: "open", label: "Open profile" }]
            onActionTriggered: root.visit(AboutInfo.DEVELOPER.url)
        }

        SettingsListRow {
            objectName: "about-project"
            settings: root.settings
            title: "DynoShell on GitHub"
            subtitle: "Source code, releases and issues · github.com/" + AboutInfo.DEVELOPER.name + "/dynoshell"
            actions: [{ id: "open", label: "Open project" }]
            onActionTriggered: root.visit(AboutInfo.PROJECT.url)
        }

        SettingsSection {
            settings: root.settings
            heading: "Badges"
            icon: "appearance"
            description: "The project's badges, as on its front page. Linked ones open on GitHub."
        }

        Flow {
            objectName: "about-badges"
            width: parent.width
            spacing: 8
            topPadding: 2
            bottomPadding: 6

            Repeater {
                model: AboutInfo.badges(root.appVersion)

                delegate: Badge {}
            }
        }

        SettingsSection {
            settings: root.settings
            heading: "What's new in " + AboutInfo.WHATS_NEW_VERSION
            icon: "notifications"
            description: "The full list is in the changelog and on the release page."
        }

        Repeater {
            model: AboutInfo.WHATS_NEW

            delegate: SettingsListRow {
                required property var modelData

                settings: root.settings
                title: modelData.title
                subtitle: modelData.text
            }
        }

        SettingsListRow {
            objectName: "about-releases"
            settings: root.settings
            title: "All releases"
            subtitle: "Every version and its notes · github.com/" + AboutInfo.DEVELOPER.name + "/dynoshell/releases"
            actions: [{ id: "open", label: "Open releases" }]
            onActionTriggered: root.visit(AboutInfo.PROJECT.releasesUrl)
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            text: "Preferences are stored in "
                + (root.configDirectory !== "" ? root.configDirectory : "~/.config/dynoshell")
                + "/settings.json."

            color: root.settings.popupColors.common.secondaryText
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            visible: root.capabilities !== null && root.capabilities.ready

            text: root.capabilities && root.capabilities.missing.length === 0
                ? "All optional tools were found."
                : "Optional tools not found:"

            color: root.settings.popupColors.common.text
            font.pixelSize: root.settings.textSize(12)
            font.weight: root.settings.normalFontWeight
            topPadding: 6
        }

        Repeater {
            model: root.capabilities ? root.capabilities.missing : []

            delegate: Text {
                font.family: root.settings.fontFamily
                required property var modelData

                width: root.width

                text: modelData.name + " — " + modelData.feature

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: root.settings.textSize(10)
                font.weight: root.settings.normalFontWeight
                elide: Text.ElideRight
            }
        }
    }
}
