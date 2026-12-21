pragma Singleton

import QtQuick

// colors and fonts from the stitch design (samba rasa vision), app/design
QtObject {
    readonly property color primary: "#7a0009"
    readonly property color primaryContainer: "#9e1b1b"
    readonly property color primaryContainerText: "#ffafa7"
    readonly property color background: "#f8f9ff"
    readonly property color lowest: "#ffffff"
    readonly property color containerLow: "#eff4ff"
    readonly property color container: "#e6eeff"
    readonly property color containerHigh: "#dee9fc"
    readonly property color containerHighest: "#d9e3f6"
    readonly property color text: "#121c2a"
    readonly property color textVariant: "#59413e"
    readonly property color outlineVariant: "#e1bebb"
    readonly property color tertiary: "#00422e"
    readonly property color tertiaryFixed: "#97f5cc"
    readonly property color tertiaryFixedText: "#002115"
    readonly property color secondary: "#ac3400"
    readonly property color secondaryContainer: "#fd6b36"
    readonly property color inverseSurface: "#27313f"
    readonly property color error: "#ba1a1a"

    // see-through variants (the first two hex digits are the opacity)
    readonly property color primaryRing: "#337a0009"
    readonly property color primaryLine: "#667a0009"
    readonly property color tertiarySoft: "#6697f5cc"
    readonly property color outlineSoft: "#99e1bebb"
    readonly property color outlineFaint: "#66e1bebb"
    readonly property color outlineFainter: "#4de1bebb"
    readonly property color shadowLine: "#0a000000"
    readonly property color scrim: "#80000000"
    readonly property color glass: "#e6ffffff"
    readonly property color glassStrong: "#f2ffffff"
    readonly property color onPrimaryCircle: "#33ffffff"
    readonly property color onPrimaryPill: "#26ffffff"
    readonly property color onPrimaryIcon: "#ccffffff"

    // text on the dark camera area when there is no camera
    readonly property color cameraOffIcon: "#ffb4ac"
    readonly property color cameraOffTitle: "#eaf1ff"
    readonly property color cameraOffHint: "#cceaf1ff"

    // every weight is loaded so Font.Medium ... Font.ExtraBold use the real font files
    readonly property FontLoader regular: FontLoader { source: "../fonts/PlusJakartaSans-400.woff" }
    readonly property FontLoader medium: FontLoader { source: "../fonts/PlusJakartaSans-500.woff" }
    readonly property FontLoader semiBold: FontLoader { source: "../fonts/PlusJakartaSans-600.woff" }
    readonly property FontLoader bold: FontLoader { source: "../fonts/PlusJakartaSans-700.woff" }
    readonly property FontLoader extraBold: FontLoader { source: "../fonts/PlusJakartaSans-800.woff" }
    readonly property FontLoader symbols: FontLoader { source: "../fonts/MaterialSymbolsOutlined.woff" }

    readonly property string bodyFont: regular.name
    readonly property string iconFont: symbols.name
}
