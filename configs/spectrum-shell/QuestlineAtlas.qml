import QtQuick
import QtQuick.Layouts
import "QuestlineAtlas.js" as Atlas

ColumnLayout {
    id: atlas
    required property var theme
    required property color accent
    required property string campaignId
    property var maps: []
    property var branches: []
    property bool canEdit: false
    property bool busy: false
    property string mapId: ""
    property string branchId: ""
    property bool showHidden: false
    // "", new-map, rename-map, delete-map, new-branch, edit-branch, color, delete-branch
    property string mode: ""
    readonly property var ownMaps: maps.filter(map => map.project_id === campaignId)
    readonly property var map: ownMaps.find(item => item.id === mapId) || ownMaps[0] || null
    readonly property var mapBranches: map ? branches.filter(branch => branch.map_id === map.id) : []
    readonly property var branch: mapBranches.find(item => item.id === branchId) || null
    readonly property var branchParts: Atlas.parts(branch ? branch.title : "")
    readonly property bool isRoot: !!branch && !mapBranches.some(item => item.id === branch.parent_id)
    readonly property var tones: Atlas.tones(theme.colors)
    readonly property bool naming: ["new-map", "rename-map", "new-branch", "edit-branch"].includes(mode)
    readonly property var drawing: Atlas.layout(mapBranches, showHidden, item => Math.min(280, Math.ceil(metrics.advanceWidth(caption(item))) + 26), 46, 46)
    signal actionRequested(var payload)
    spacing: 8
    onCampaignIdChanged: { mapId = ""; branchId = ""; mode = ""; }
    onBranchIdChanged: if (mode !== "new-branch") mode = "";

    function caption(item): string {
        const marked = item.marked && Atlas.parts(item.title).mark !== "done" ? "✓ " : "";
        const below = item.collapsed ? mapBranches.filter(child => child.parent_id === item.id).length : 0;
        return marked + item.title + (below ? "  +" + below : "");
    }
    function begin(next, text): void {
        mode = next;
        if (!naming) return;
        nameField.text = text;
        nameField.forceActiveFocus();
    }
    function save(): void {
        const text = nameField.text.trim();
        if (!naming || !text || busy) return;
        actionRequested(mode === "new-map" ? {action:"create_map", project_id:campaignId, name:text}
            : mode === "rename-map" ? {action:"rename_map", id:map.id, name:text}
            : mode === "new-branch" ? {action:"create_branch", map_id:map.id, parent_id:branch ? branch.id : "", title:text}
            : {action:"update_branch", id:branch.id, title:text});
    }
    function change(values): void { actionRequested(Object.assign({action:"update_branch", id:branch.id}, values)); }
    function finished(action, result): void {
        if (result.map_id) mapId = result.map_id;
        mode = "";
        if (result.branch_id) branchId = result.branch_id;
    }
    function reveal(id): void {
        const node = drawing.nodes.find(item => item.branch.id === id);
        if (!node) return;
        canvas.contentX = Math.max(0, Math.min(node.x + node.width / 2 - canvas.width / 2, canvas.contentWidth - canvas.width));
        canvas.contentY = Math.max(0, Math.min(node.y + 23 - canvas.height / 2, canvas.contentHeight - canvas.height));
    }
    FontMetrics { id: metrics; font.family: atlas.theme.fontFamily; font.pixelSize: atlas.theme.fontSize; font.bold: true }
    component ActionButton: ShellButton {
        property bool main: false
        fontFamily: atlas.theme.fontFamily
        fontSize: atlas.theme.fontSize
        backgroundColor: main ? atlas.accent : atlas.theme.colors.surface_alt
        foregroundColor: main ? atlas.theme.colors.background : atlas.theme.colors.foreground
    }
    component Label: Text {
        textFormat: Text.PlainText
        color: atlas.theme.colors.foreground
        font { family: atlas.theme.fontFamily; pixelSize: atlas.theme.fontSize }
    }

    Flow {
        Layout.fillWidth: true
        visible: !atlas.mode
        spacing: 6
        FocusChoice {
            objectName: "questline-map-choice"
            visible: atlas.ownMaps.length > 1
            width: 200
            theme: atlas.theme
            model: atlas.ownMaps.map(item => item.name)
            currentIndex: atlas.map ? atlas.ownMaps.findIndex(item => item.id === atlas.map.id) : -1
            onActivated: index => { atlas.branchId = ""; atlas.mapId = atlas.ownMaps[index].id; canvas.contentX = 0; canvas.contentY = 0; }
        }
        ActionButton {
            objectName: "questline-map-new"
            visible: atlas.canEdit
            main: !atlas.map
            label: qsTranslate("Spectrum", "+ New map")
            onClicked: atlas.begin("new-map", "")
        }
        ActionButton {
            objectName: "questline-map-rename"
            visible: atlas.canEdit && !!atlas.map
            label: qsTranslate("Spectrum", "Rename map")
            onClicked: atlas.begin("rename-map", atlas.map.name)
        }
        ActionButton {
            objectName: "questline-map-export"
            visible: !!atlas.map
            enabled: !atlas.busy
            label: qsTranslate("Spectrum", "Export map")
            onClicked: atlas.actionRequested({action:"export_map", id:atlas.map.id})
        }
        ActionButton {
            objectName: "questline-map-hidden"
            visible: atlas.mapBranches.some(item => item.hidden)
            label: atlas.showHidden ? qsTranslate("Spectrum", "Conceal hidden") : qsTranslate("Spectrum", "Show hidden")
            onClicked: atlas.showHidden = !atlas.showHidden
        }
        ActionButton {
            objectName: "questline-map-delete"
            visible: atlas.canEdit && !!atlas.map
            label: qsTranslate("Spectrum", "Delete map")
            onClicked: atlas.begin("delete-map", "")
        }
    }
    Flow {
        Layout.fillWidth: true
        visible: !atlas.mode && atlas.canEdit && !!atlas.map && (!!atlas.branch || atlas.mapBranches.length === 0)
        enabled: !atlas.busy
        spacing: 6
        ActionButton { objectName: "questline-branch-new"; main: true; label: qsTranslate("Spectrum", "+ Branch"); onClicked: atlas.begin("new-branch", "") }
        ActionButton { objectName: "questline-branch-edit"; visible: !!atlas.branch; label: qsTranslate("Spectrum", "Edit"); onClicked: atlas.begin("edit-branch", atlas.branchParts.text) }
        ActionButton {
            objectName: "questline-branch-mark"
            visible: !!atlas.branch
            label: atlas.branchParts.mark === "done" ? "✗" : atlas.branchParts.mark === "failed" ? qsTranslate("Spectrum", "No mark") : "✓"
            Accessible.name: qsTranslate("Spectrum", "Change mark")
            onClicked: atlas.change({mark:({"":"done", done:"failed", failed:""})[atlas.branchParts.mark]})
        }
        ActionButton {
            objectName: "questline-branch-star"
            visible: !!atlas.branch
            label: atlas.branchParts.stars > 0 ? "★ " + atlas.branchParts.stars : "☆"
            Accessible.name: qsTranslate("Spectrum", "Change stars")
            onClicked: atlas.change({stars:(atlas.branchParts.stars + 1) % 6})
        }
        ActionButton { objectName: "questline-branch-color"; visible: !!atlas.branch; label: qsTranslate("Spectrum", "Color"); onClicked: atlas.begin("color", "") }
        ActionButton {
            objectName: "questline-branch-fold"
            visible: !!atlas.branch && atlas.mapBranches.some(item => item.parent_id === atlas.branch.id)
            label: atlas.branch && atlas.branch.collapsed ? qsTranslate("Spectrum", "Unfold") : qsTranslate("Spectrum", "Fold")
            onClicked: atlas.change({collapsed:!atlas.branch.collapsed})
        }
        ActionButton { objectName: "questline-branch-up"; visible: !!atlas.branch && !atlas.isRoot; label: "↑"; Accessible.name: qsTranslate("Spectrum", "Move up"); onClicked: atlas.actionRequested({action:"move_branch", id:atlas.branch.id, delta:-1}) }
        ActionButton { objectName: "questline-branch-down"; visible: !!atlas.branch && !atlas.isRoot; label: "↓"; Accessible.name: qsTranslate("Spectrum", "Move down"); onClicked: atlas.actionRequested({action:"move_branch", id:atlas.branch.id, delta:1}) }
        ActionButton { objectName: "questline-branch-number"; visible: !!atlas.branch && !atlas.isRoot; label: "1. 2. 3."; Accessible.name: qsTranslate("Spectrum", "Number this level"); onClicked: atlas.actionRequested({action:"number_branches", id:atlas.branch.id}) }
        ActionButton {
            objectName: "questline-branch-hide"
            visible: !!atlas.branch && !atlas.isRoot
            label: atlas.branch && atlas.branch.hidden ? qsTranslate("Spectrum", "Stop hiding") : qsTranslate("Spectrum", "Hide")
            onClicked: atlas.change({hidden:!atlas.branch.hidden})
        }
        ActionButton { objectName: "questline-branch-delete"; visible: !!atlas.branch && !atlas.isRoot; label: qsTranslate("Spectrum", "Delete"); onClicked: atlas.begin("delete-branch", "") }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: atlas.naming
        QuestlineTextField {
            id: nameField
            objectName: "questline-atlas-name"
            Layout.fillWidth: true
            theme: atlas.theme
            maximumLength: 120
            placeholderText: atlas.mode === "new-map" || atlas.mode === "rename-map" ? qsTranslate("Spectrum", "Map name")
                : atlas.mode === "new-branch" && atlas.branch ? qsTranslate("Spectrum", "New branch of ‘%1’").arg(atlas.branchParts.text) : qsTranslate("Spectrum", "Branch text")
            onAccepted: atlas.save()
            Keys.onEscapePressed: atlas.mode = ""
        }
        ActionButton { objectName: "questline-atlas-save"; main: true; enabled: !atlas.busy && nameField.text.trim().length > 0; label: qsTranslate("Spectrum", "Save"); onClicked: atlas.save() }
        ActionButton { objectName: "questline-atlas-cancel"; label: qsTranslate("Spectrum", "Cancel"); onClicked: atlas.mode = "" }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: atlas.mode === "delete-map" || atlas.mode === "delete-branch"
        Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: atlas.mode === "delete-map" && atlas.map ? qsTranslate("Spectrum", "Delete the map ‘%1’ and all its branches?").arg(atlas.map.name)
                : qsTranslate("Spectrum", "Delete ‘%1’ and everything below it?").arg(atlas.branchParts.text)
        }
        ActionButton {
            objectName: "questline-atlas-confirm"
            main: true
            enabled: !atlas.busy
            label: qsTranslate("Spectrum", "Delete")
            onClicked: atlas.actionRequested(atlas.mode === "delete-map" ? {action:"delete_map", id:atlas.map.id} : {action:"delete_branch", id:atlas.branch.id})
        }
        ActionButton { label: qsTranslate("Spectrum", "Cancel"); onClicked: atlas.mode = "" }
    }
    Flow {
        Layout.fillWidth: true
        visible: atlas.mode === "color"
        spacing: 6
        Repeater {
            model: atlas.tones
            Rectangle {
                required property var modelData
                required property int index
                objectName: "questline-color-" + index
                width: 34
                height: 34
                radius: 10
                color: modelData.fill
                border { width: atlas.branch && atlas.branch.color === index ? 3 : 0; color: atlas.theme.colors.foreground }
                function activate(): void { if (!atlas.busy) atlas.change({color:index}); }
                KeyboardAction { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; Accessible.name: qsTranslate("Spectrum", "Color %1").arg(parent.index + 1); onActivated: parent.activate() }
            }
        }
        ActionButton { objectName: "questline-color-none"; enabled: !atlas.busy; label: qsTranslate("Spectrum", "No color"); onClicked: atlas.change({color:-1}) }
        ActionButton { label: qsTranslate("Spectrum", "Cancel"); onClicked: atlas.mode = "" }
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 16
        color: atlas.theme.colors.background
        clip: true
        Label {
            anchors { fill: parent; margins: 18 }
            visible: !atlas.map || atlas.mapBranches.length === 0
            wrapMode: Text.Wrap
            color: atlas.theme.colors.muted
            text: !atlas.map ? qsTranslate("Spectrum", "No maps in this campaign yet. A map helps you lay out ideas as connected branches.")
                : qsTranslate("Spectrum", "This map is empty. Add a branch to begin.")
        }
        Flickable {
            id: canvas
            objectName: "questline-atlas-canvas"
            anchors { fill: parent; margins: 14 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: Math.max(width, atlas.drawing.width + 8)
            contentHeight: Math.max(height, atlas.drawing.height + 8)
            Item {
                id: sheet
                // Un mapa pequeño queda centrado; uno grande empieza arriba a la izquierda.
                x: Math.max(4, (canvas.width - atlas.drawing.width) / 2)
                y: Math.max(4, (canvas.height - atlas.drawing.height) / 2)
                Repeater {
                    model: atlas.drawing.lines
                    Item {
                        id: line
                        required property var modelData
                        readonly property real middle: (modelData.x + modelData.toX) / 2
                        readonly property color tone: atlas.tones[modelData.color] ? atlas.tones[modelData.color].fill : atlas.theme.colors.muted
                        Rectangle { x: line.modelData.x; y: line.modelData.y + 19; width: line.middle - x + 1; height: 2; color: line.tone }
                        Rectangle { x: line.middle - 1; y: Math.min(line.modelData.y, line.modelData.toY) + 19; width: 2; height: Math.abs(line.modelData.y - line.modelData.toY) + 2; color: line.tone }
                        Rectangle { x: line.middle - 1; y: line.modelData.toY + 19; width: line.modelData.toX - x; height: 2; color: line.tone }
                    }
                }
                Repeater {
                    model: atlas.drawing.nodes
                    Rectangle {
                        id: node
                        required property var modelData
                        readonly property var tone: atlas.tones[modelData.branch.color] || null
                        readonly property bool current: modelData.branch.id === atlas.branchId
                        objectName: "questline-branch-" + modelData.branch.id
                        x: modelData.x
                        y: modelData.y
                        width: modelData.width
                        height: 38
                        radius: 10
                        opacity: modelData.branch.hidden ? 0.5 : 1
                        color: tone ? tone.fill : atlas.theme.colors.surface_alt
                        border { width: current ? 3 : 0; color: tone ? atlas.theme.colors.foreground : atlas.accent }
                        Label {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            text: atlas.caption(node.modelData.branch)
                            color: node.tone ? node.tone.ink : atlas.theme.colors.foreground
                            font.bold: true
                        }
                        KeyboardAction {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            Accessible.name: node.modelData.branch.title
                            onActivated: atlas.branchId = node.modelData.branch.id
                            onDoubleClicked: if (atlas.canEdit) atlas.begin("edit-branch", atlas.branchParts.text)
                            onActiveFocusChanged: if (activeFocus && !pressed) atlas.reveal(node.modelData.branch.id)
                        }
                    }
                }
            }
        }
    }
}
