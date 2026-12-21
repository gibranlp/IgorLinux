pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell

Item {
    id: view
    readonly property string privateSocket: "spectrum-android-" + Date.now() + "-" + Math.random().toString(36).slice(2)
    readonly property string socket: server.created ? String(server.socketName) : ""
    readonly property bool hasFrame: client.surface?.hasContent ?? false
    signal closeRequested()
    clip: true

    WaylandCompositor {
        id: server
        socketName: view.privateSocket
        WaylandOutput {
            id: output
            window: view.Window.window
            sizeFollowsWindow: true
        }
        XdgShell {
            onToplevelCreated: (toplevel, surface) => {
                if (client.surface) {
                    toplevel.sendClose();
                    return;
                }
                client.surface = surface.surface;
            }
        }
    }

    WaylandQuickItem {
        id: client
        output: output
        anchors.centerIn: parent
        width: surface?.destinationSize.width ?? 0
        height: surface?.destinationSize.height ?? 0
        scale: width > 0 && height > 0 ? Math.min(view.width / width, view.height / height) : 1
        focusOnClick: true
        Keys.priority: Keys.BeforeItem
        Keys.onEscapePressed: view.closeRequested()
        onSurfaceDestroyed: surface = null
    }
}
