pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

Item {
    id: tray
    required property var targetScreen
    required property var theme
    property var trayItems: []
    property bool gaming: false
    property bool igorAvailable: false
    property bool igorEnabled: false
    property bool igorBusy: false
    signal igorToggleRequested(bool enabled)
    property int topInset: 0
    property int shelfRightInset: 0
    property int hotspotRightInset: 0
    property bool cornerHovered: false
    property bool expanded: false
    property int openDelay: 180
    property int closeDelay: 450
    property var menuController: trayMenu
    readonly property bool active: gaming && itemCount > 0
    readonly property int itemCount: icons.count + (igorAvailable ? 1 : 0)
    readonly property bool iconHovered: {
        if (igorButton.visible && igorButton.hovered) return true;
        for (let index = 0; index < icons.count; index++) {
            const item = icons.itemAt(index);
            if (item && item.hovered) return true;
        }
        return false;
    }
    readonly property bool hotspotHovered: edgeHover.hovered || cornerHovered
    readonly property bool hovered: hotspotHovered || shelfHover.hovered || iconHovered
    readonly property bool menuOpen: menuController.visible
    readonly property bool joinedToCorner: shelfRightInset > 0
    readonly property int columns: Math.max(1, Math.min(joinedToCorner ? itemCount : 8, itemCount,
        Math.floor(((targetScreen ? targetScreen.width : 800) - shelfRightInset - 16) / 38)))
    readonly property int shelfWidth: columns * 38 + 10
    readonly property int shelfHeight: Math.ceil(itemCount / columns) * 38 + (joinedToCorner ? -4 : 10)

    function updateHover(): void {
        if (!active) return;
        if (hovered || menuOpen) closeTimer.stop();
        else if (expanded) closeTimer.restart();
    }
    function activateItem(item, button, x, y): void {
        if (button === Qt.MiddleButton) item.secondaryActivate();
        else if (button === Qt.RightButton || item.onlyMenu) {
            if (!item.hasMenu || !item.menu) return;
            menuController.close();
            menuController.menu = item.menu;
            menuController.anchor.window = shelf;
            menuController.anchor.rect.x = x;
            menuController.anchor.rect.y = y;
            menuController.open();
        } else item.activate();
    }
    onActiveChanged: if (!active) {
        expanded = false;
        dwell.stop();
        closeTimer.stop();
        menuController.close();
    }
    onHoveredChanged: updateHover()
    onMenuOpenChanged: updateHover()
    onHotspotHoveredChanged: {
        if (hotspotHovered && active && !expanded) dwell.restart();
        else dwell.stop();
    }
    Timer {
        id: dwell
        interval: tray.openDelay
        onTriggered: if (tray.active && tray.hotspotHovered) tray.expanded = true
    }
    Timer {
        id: closeTimer
        interval: tray.closeDelay
        onTriggered: if (!tray.hovered && !tray.menuOpen) tray.expanded = false
    }
    TrayMenu { id: trayMenu; theme: tray.theme }

    PanelWindow {
        id: edge
        objectName: "gaming-tray-hotspot-window"
        screen: tray.targetScreen
        anchors { top: true; right: true }
        margins.right: tray.hotspotRightInset
        implicitWidth: 32
        implicitHeight: 8
        visible: tray.active && (!tray.expanded || tray.topInset >= implicitHeight)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "spectrum-gaming-tray-hotspot"
        focusable: false
        color: "transparent"
        Item {
            objectName: "gaming-tray-hotspot"
            anchors.fill: parent
            HoverHandler { id: edgeHover }
        }
    }
    PanelWindow {
        id: shelf
        objectName: "gaming-tray-shelf-window"
        screen: tray.targetScreen
        anchors { top: true; right: true }
        margins.top: tray.topInset
        margins.right: tray.shelfRightInset
        implicitWidth: tray.shelfWidth
        implicitHeight: tray.shelfHeight
        visible: tray.active && tray.expanded
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "spectrum-gaming-tray"
        focusable: false
        color: "transparent"
        mask: Region { item: surface }
        ShellSurface {
            id: surface
            objectName: "gaming-tray-surface"
            anchors.fill: parent
            clip: tray.joinedToCorner
            radius: 16
            attachTop: tray.topInset === 0
            attachRight: true
            rightFrameThickness: 0
            color: tray.theme.colors.surface
            HoverHandler { id: shelfHover }
            Grid {
                x: 8
                y: tray.joinedToCorner ? 1 : 8
                columns: tray.columns
                spacing: 6
                IgorButton {
                    id: igorButton
                    objectName: "gaming-tray-igor"
                    width: 32
                    height: 32
                    radius: 9
                    theme: tray.theme
                    visible: tray.igorAvailable
                    enabled: !tray.igorBusy
                    visitsEnabled: tray.igorEnabled
                    wardrobeAvailable: false
                    toggleVisits: () => tray.igorToggleRequested(!tray.igorEnabled)
                }
                Repeater {
                    id: icons
                    model: tray.trayItems
                    Rectangle {
                        id: application
                        required property var modelData
                        required property int index
                        readonly property bool hovered: pointer.containsMouse
                        objectName: "gaming-tray-item-" + index
                        width: 32; height: 32
                        radius: 9
                        color: pointer.containsMouse ? tray.theme.colors.surface_alt : "transparent"
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id || ""
                        Accessible.onPressAction: {
                            const point = mapToItem(null, 0, height);
                            tray.activateItem(modelData, Qt.LeftButton, point.x, point.y);
                        }
                        Image {
                            id: icon
                            anchors.centerIn: parent
                            width: 22; height: 22
                            source: application.modelData.icon || ""
                            fillMode: Image.PreserveAspectFit
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !icon.source.toString() || icon.status === Image.Error
                            text: "•"
                            color: tray.theme.colors.accent
                            font.pixelSize: 18
                        }
                        KeyboardAction {
                            id: pointer
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onActivated: button => {
                                const point = application.mapToItem(null, 0, application.height);
                                tray.activateItem(application.modelData, button, point.x, point.y);
                            }
                            onWheel: wheel => {
                                const horizontal = wheel.angleDelta.y === 0;
                                application.modelData.scroll(horizontal ? wheel.angleDelta.x : wheel.angleDelta.y, horizontal);
                            }
                        }
                    }
                }
            }
        }
    }
}
