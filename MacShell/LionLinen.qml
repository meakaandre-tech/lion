// LionLinen — OS X Lion's dark linen, tiled and clipped to a rounded rectangle (Control Center in Lion mode).
import QtQuick
import QtQuick.Effects

Item {
    id: ln
    property real radius: 8

    Image {
        id: tex
        anchors.fill: parent
        source: Qt.resolvedUrl("lion-linen.png")
        fillMode: Image.Tile
        visible: false
        layer.enabled: true
    }
    Rectangle {
        id: shape
        anchors.fill: parent
        radius: ln.radius
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: tex
        maskEnabled: true
        maskSource: shape
    }
    // inner shading: lighter top edge, darker bottom, like Lion's linen panels
    Rectangle {
        anchors.fill: parent
        radius: ln.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.06) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.18) }
        }
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.6)
    }
}
