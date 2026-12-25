
import QtQuick

Item {
    id: root

    required property var settings

    property string label: ""
    property url iconSource: ""

    // "start" or "end".
    property string iconPlacement: "start"

    property int fontPixelSize: 11
    property int fontWeight: Font.Medium

    property color textColor: settings.pillColors.moduleLabelColor

    property color iconContainerColor: settings.pillColors.clearSurfaceColor

    property bool tintEnabled: true

    property color iconTintColor: settings.pillColors.moduleIconColor

    property real maximumWidth: settings.adaptivePillMaximumWidth

    // Optional custom glyph (e.g. the battery) instead of an SVG source.
    // It is created inside the icon slot and may be wider than it is tall;
    // set `iconSlotWidth` accordingly.
    property Component iconContent: null

    readonly property bool hasIcon: String(iconSource).length > 0 || iconContent !== null

    property real iconSlotWidth: geometry.iconSize

    readonly property bool hasLabel: label.length > 0

    FontMetrics {
        id: metrics

        font.family: root.settings.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        font.letterSpacing: root.settings.letterSpacing
    }

    // Single source of truth for all pill geometry.
    readonly property var geometry:
        root.settings.pillGeometry(root.fontPixelSize, metrics.lineSpacing, metrics.capitalHeight)

    readonly property real parentRadius: geometry.pillRadius

    readonly property real childRadius: geometry.iconRadius

    readonly property real naturalLabelWidth: hasLabel ? metrics.advanceWidth(root.label) : 0

    readonly property real preferredWidth: {
        if (hasIcon && hasLabel) {
            return geometry.horizontalPadding
                + geometry.verticalPadding
                + root.iconSlotWidth
                + geometry.contentGap
                + naturalLabelWidth
                + geometry.endEdgeCompensation
        }

        if (hasIcon) {
            return root.iconSlotWidth
                + geometry.verticalPadding * 2
        }

        return geometry.horizontalPadding * 2
            + naturalLabelWidth
    }

    implicitWidth: Math.min(
        preferredWidth,
        Math.max(
            maximumWidth,
            hasIcon
                ? root.iconSlotWidth + geometry.verticalPadding * 2
                : geometry.horizontalPadding * 2
        )
    )

    implicitHeight: geometry.pillHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // ICON POSITION
    // =================================

    readonly property real iconX:
        iconPlacement === "end" && hasLabel
        ? width
            - geometry.iconInset
            - root.iconSlotWidth
        : geometry.horizontalPadding
            + geometry.iconStartCompensation

    // =================================
    // LABEL POSITION
    // =================================

    readonly property real labelX: {
        if (hasIcon && hasLabel) {
            return iconPlacement === "end"
                ? geometry.horizontalPadding
                    + geometry.endEdgeCompensation
                : iconX
                    + root.iconSlotWidth
                    + geometry.contentGap
        }

        return geometry.horizontalPadding
    }

    readonly property real labelAvailableWidth: {
        if (!hasLabel)
            return 0

        if (hasIcon && iconPlacement === "end") {
            return Math.max(0, width - labelX - geometry.contentGap - root.iconSlotWidth - geometry.iconInset)
        }

        if (hasIcon) {
            return Math.max(0, width - labelX - geometry.horizontalPadding - geometry.endEdgeCompensation)
        }

        return Math.max(0, width - geometry.horizontalPadding * 2)
    }

    // =================================
    // CONCENTRIC ICON SURFACE
    // =================================

    Rectangle {

        visible: root.hasIcon

        x: root.iconX
        y: root.geometry.verticalPadding

        width: root.iconSlotWidth
        height: root.geometry.iconSize

        radius: root.childRadius

        color: root.iconContainerColor

        antialiasing: true

        Loader {
            anchors.fill: parent

            active: root.iconContent !== null
            sourceComponent: root.iconContent
        }

        AdaptiveIcon {
            anchors.fill: parent

            visible: root.iconContent === null

            settings: root.settings
            source: root.iconSource

            // An icon picture of your own with its tint turned off keeps its colours (R67: the pill used to
            // replace AdaptiveIcon's own rule and flatten it to one colour).
            tintEnabled: root.tintEnabled
                && (root.settings.iconTintedUrl ? root.settings.iconTintedUrl(root.iconSource) : true)
            tintColor: root.iconTintColor

        }
    }

    // =================================
    // LABEL
    // =================================

    Text {
        textFormat: Text.PlainText
        visible: root.hasLabel

        x: root.labelX
        y: 0

        width: root.labelAvailableWidth
        height: root.height

        text: root.label

        color: root.textColor

        font.family: root.settings.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        font.letterSpacing: root.settings.letterSpacing

        verticalAlignment: Text.AlignVCenter

        horizontalAlignment: Text.AlignLeft

        maximumLineCount: 1
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }
}
