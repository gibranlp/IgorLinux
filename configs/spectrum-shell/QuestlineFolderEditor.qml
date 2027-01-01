import QtQuick
import QtQuick.Layouts

Flow {
    id: editor
    required property var theme
    required property color accent
    // Cada opción es {id, label}; la primera es la raíz de la campaña.
    required property var places
    property bool busy: false
    property string projectId: ""
    property var folder: null
    property bool editing: false
    property bool confirming: false
    property string parentId: ""
    signal actionRequested(var payload)
    visible: editing
    spacing: 8

    function begin(project, current, parent): void {
        projectId = project;
        folder = current;
        parentId = parent;
        nameField.text = current ? current.name : "";
        confirming = false;
        editing = true;
        nameField.forceActiveFocus();
    }
    function save(): void {
        if (!saveButton.enabled) return;
        actionRequested(Object.assign({name:nameField.text.trim(), parent_id:parentId},
            folder ? {action:"update_folder", id:folder.id} : {action:"create_folder", project_id:projectId}));
    }
    component EditorButton: ShellButton {
        fontFamily: editor.theme.fontFamily
        fontSize: editor.theme.fontSize
        backgroundColor: editor.theme.colors.surface_alt
        foregroundColor: editor.theme.colors.foreground
    }

    QuestlineTextField {
        id: nameField
        objectName: "questline-folder-name"
        visible: !editor.confirming
        width: 220
        theme: editor.theme
        maximumLength: 40
        placeholderText: qsTranslate("Spectrum", "Folder name")
        onAccepted: editor.save()
    }
    FocusChoice {
        objectName: "questline-folder-parent"
        visible: !editor.confirming
        width: 240
        theme: editor.theme
        Accessible.name: qsTranslate("Spectrum", "Inside folder")
        model: editor.places.map(place => place.label)
        currentIndex: Math.max(0, editor.places.findIndex(place => place.id === editor.parentId))
        onActivated: index => editor.parentId = editor.places[index].id
    }
    Text {
        visible: editor.confirming
        height: 34
        verticalAlignment: Text.AlignVCenter
        text: editor.folder ? qsTranslate("Spectrum", "Delete the folder ‘%1’? Everything inside is kept.").arg(editor.folder.name) : ""
        textFormat: Text.PlainText
        color: editor.theme.colors.foreground
        font { family: editor.theme.fontFamily; pixelSize: editor.theme.fontSize }
    }
    EditorButton {
        id: saveButton
        objectName: "questline-folder-save"
        visible: !editor.confirming
        enabled: !editor.busy && nameField.text.trim().length > 0
        backgroundColor: editor.accent
        foregroundColor: editor.theme.colors.background
        label: editor.folder ? qsTranslate("Spectrum", "Save") : qsTranslate("Spectrum", "Create folder")
        onClicked: editor.save()
    }
    EditorButton {
        objectName: "questline-folder-delete"
        visible: !!editor.folder
        enabled: !editor.busy
        backgroundColor: editor.confirming ? editor.accent : editor.theme.colors.surface_alt
        foregroundColor: editor.confirming ? editor.theme.colors.background : editor.theme.colors.foreground
        label: editor.confirming ? qsTranslate("Spectrum", "Delete folder") : qsTranslate("Spectrum", "Delete")
        onClicked: {
            if (editor.confirming) editor.actionRequested({action:"delete_folder", id:editor.folder.id});
            else editor.confirming = true;
        }
    }
    EditorButton {
        objectName: "questline-folder-cancel"
        label: qsTranslate("Spectrum", "Cancel")
        onClicked: {
            if (editor.confirming) editor.confirming = false;
            else editor.editing = false;
        }
    }
}
