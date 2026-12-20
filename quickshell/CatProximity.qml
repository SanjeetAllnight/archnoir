import QtQuick

HoverHandler {
    signal moved(real px, real py)
    required property rect panelBounds
    blocking: false
    function observe() {
        if (hovered && panelBounds.width > 0)
            moved(panelBounds.x + point.position.x, panelBounds.y + point.position.y)
    }
    onHoveredChanged: observe()
    onPointChanged: observe()
}
