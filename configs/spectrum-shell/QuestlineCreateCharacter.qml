import QtQuick
import QtQuick.Layouts
import "QuestlineClassColors.js" as ClassColors

ColumnLayout {
    id: creator
    required property var theme
    property var classes: []
    property bool busy: false
    property string error: ""
    property string selected: ""
    readonly property var details: classes.find(item => item.name === selected) || null
    signal createRequested(var payload)
    function create(): void {
        if (createButton.enabled)
            createRequested({action:"create_character", name:nameField.text.trim(), class:selected});
    }
    spacing: 10

    QuestlineTextField {
        id: nameField
        objectName: "questline-character-name-input"
        Layout.fillWidth: true
        theme: creator.theme
        maximumLength: 24
        placeholderText: qsTranslate("Spectrum", "Character name")
        enabled: !creator.busy
        onAccepted: creator.create()
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 6
        rowSpacing: 6
        Repeater {
            model: creator.classes
            ShellButton {
                required property var modelData
                readonly property bool chosen: creator.selected === modelData.name
                readonly property color classColor: ClassColors.forClass(modelData.name, creator.theme.colors)
                objectName: "questline-class-" + modelData.name
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: modelData.name
                enabled: !creator.busy
                fontFamily: creator.theme.fontFamily
                fontSize: creator.theme.fontSize
                backgroundColor: chosen ? classColor : creator.theme.colors.surface_alt
                foregroundColor: chosen ? creator.theme.colors.background : creator.theme.colors.foreground
                Accessible.role: Accessible.RadioButton
                Accessible.checked: chosen
                onClicked: creator.selected = modelData.name
            }
        }
    }
    Text {
        Layout.fillWidth: true
        Layout.fillHeight: true
        text: creator.error || (creator.details ? creator.details.description + "\n" + creator.details.passive : qsTranslate("Spectrum", "Choose a class."))
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        color: creator.error ? creator.theme.colors.accent : creator.theme.colors.muted
        font { family: creator.theme.fontFamily; pixelSize: creator.theme.fontSize }
    }
    ShellButton {
        id: createButton
        objectName: "questline-create-character"
        label: creator.busy ? qsTranslate("Spectrum", "Creating…") : qsTranslate("Spectrum", "Create character")
        enabled: !creator.busy && nameField.text.trim().length > 0 && !!creator.details
        fontFamily: creator.theme.fontFamily
        fontSize: creator.theme.fontSize
        backgroundColor: creator.theme.colors.accent
        foregroundColor: creator.theme.colors.background
        onClicked: creator.create()
    }
}
