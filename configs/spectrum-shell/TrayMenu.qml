pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQml.Models
import Quickshell

PopupWindow {
    id: popup
    required property var theme
    property int horizontalDirection: Edges.Right
    property int verticalDirection: Edges.Bottom
    property var menu: null
    readonly property int depth: menuPath.count

    visible: false
    grabFocus: true
    color: "transparent"
    implicitWidth: Math.min(anchor.window?.screen?.width ?? 320, Math.max(240, Math.min(360, theme.fontSize * 23)))
    implicitHeight: Math.min(480, (anchor.window?.screen?.height ?? 500) - 20, Math.max(12, entries.contentHeight + 12))
    anchor.edges: verticalDirection | horizontalDirection
    anchor.gravity: verticalDirection | horizontalDirection
    anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide

    function showMenu(item, window, x, y): void {
        if (!item.hasMenu || !item.menu) return;
        close();
        menu = item.menu;
        anchor.window = window;
        anchor.rect.x = x;
        anchor.rect.y = y;
        open();
    }

    function open(): void {
        if (!menu) return;
        menuPath.append({handle: menu});
        visible = true;
        entries.forceActiveFocus();
    }

    function close(): void { visible = false; }

    function goBack(): void {
        if (depth < 2) return;
        menuPath.remove(depth - 1);
        entries.forceActiveFocus();
    }

    onVisibleChanged: if (!visible) {
        menuPath.clear();
        menu = null;
    }

    ListModel {
        id: menuPath
        dynamicRoles: true
    }

    Instantiator {
        id: menuOpeners
        model: menuPath
        delegate: QsMenuOpener {
            required property var handle
            menu: handle
        }
    }

    Rectangle {
        anchors.fill: parent
        color: popup.theme.colors.surface
        border.color: popup.theme.colors.accent
        radius: 10

        ListView {
            id: entries
            anchors.fill: parent
            anchors.margins: 6
            clip: true
            keyNavigationWraps: true
            model: menuOpeners.count ? menuOpeners.objectAt(menuOpeners.count - 1)?.children ?? null : null
            onModelChanged: {
                currentIndex = -1;
                positionViewAtBeginning();
            }
            header: Item {
                width: entries.width
                height: back.visible ? back.height + 4 : 0

                ShellButton {
                    id: back
                    visible: popup.depth > 1
                    width: parent.width
                    label: "‹  " + qsTranslate("Spectrum", "Back")
                    backgroundColor: popup.theme.colors.surface_alt
                    foregroundColor: popup.theme.colors.foreground
                    fontFamily: popup.theme.fontFamily
                    fontSize: popup.theme.fontSize
                    onClicked: popup.goBack()
                }
            }

            Controls.ScrollBar.vertical: Controls.ScrollBar {}
            Keys.onEscapePressed: popup.close()
            Keys.onLeftPressed: popup.goBack()
            Keys.onReturnPressed: if (currentItem) currentItem.activate();
            Keys.onEnterPressed: if (currentItem) currentItem.activate();
            Keys.onRightPressed: if (currentItem?.modelData.hasChildren) currentItem.activate();

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index

                function activate(): void {
                    if (!modelData.enabled || modelData.isSeparator) return;
                    if (modelData.hasChildren) {
                        menuPath.append({handle: modelData});
                        entries.forceActiveFocus();
                    } else {
                        modelData.triggered();
                        popup.close();
                    }
                }

                width: entries.width
                height: modelData.isSeparator ? 9 : Math.max(30, popup.theme.fontSize + 14)
                radius: 6
                color: modelData.enabled && !modelData.isSeparator && (pointer.hovered || ListView.isCurrentItem)
                    ? popup.theme.colors.surface_alt : "transparent"
                Accessible.role: Accessible.MenuItem
                Accessible.name: title.text
                Accessible.onPressAction: activate()

                Rectangle {
                    visible: row.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    height: 1
                    color: popup.theme.colors.surface_alt
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    visible: !row.modelData.isSeparator
                    opacity: row.modelData.enabled ? 1 : 0.55

                    Text {
                        visible: row.modelData.buttonType !== QsMenuButtonType.None
                        text: row.modelData.buttonType === QsMenuButtonType.RadioButton
                            ? (row.modelData.checkState === Qt.Checked ? "●" : "○")
                            : (row.modelData.checkState === Qt.Checked ? "✓" : row.modelData.checkState === Qt.PartiallyChecked ? "−" : "□")
                        color: popup.theme.colors.accent
                    }
                    Image {
                        visible: source.toString() !== ""
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        source: row.modelData.icon
                        fillMode: Image.PreserveAspectFit
                    }
                    Text {
                        id: title
                        Layout.fillWidth: true
                        text: row.modelData.text.replace(/&&|&(?=.)/g, match => match === "&&" ? "&" : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: popup.theme.colors.foreground
                        font { family: popup.theme.fontFamily; pixelSize: popup.theme.fontSize }
                    }
                    Text {
                        visible: row.modelData.hasChildren
                        text: "›"
                        color: popup.theme.colors.accent
                    }
                }

                HoverHandler { id: pointer }
                TapHandler { onTapped: row.activate() }
            }
        }
    }
}
