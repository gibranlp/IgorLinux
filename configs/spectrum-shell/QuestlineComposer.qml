import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: composer
    required property var theme
    required property color accent
    property string name: ""
    property var members: []
    property bool busy: false
    property string placeholder: ""
    property string actionLabel: qsTranslate("Spectrum", "Send")
    readonly property string mention: {
        const word = /(?:^|\s)@(\S*)$/.exec(input.text);
        return word ? word[1].toLowerCase() : "";
    }
    readonly property bool mentioning: /(?:^|\s)@\S*$/.test(input.text)
    readonly property var candidates: mentioning ? members.filter(item => item.name.toLowerCase().startsWith(mention) && item.name.toLowerCase() !== mention).slice(0, 6) : []
    property alias text: input.text
    signal submitted(string text)
    spacing: 6

    function complete(member): void {
        input.text = input.text.replace(/@\S*$/, "@" + member + " ");
        input.cursorPosition = input.length;
        input.forceActiveFocus();
    }
    function submit(): void { if (sendButton.enabled) submitted(input.text.trim()); }

    Flow {
        Layout.fillWidth: true
        visible: composer.candidates.length > 0
        spacing: 6
        Repeater {
            model: composer.candidates
            ShellButton {
                required property var modelData
                objectName: composer.name + "-mention-" + modelData.name
                label: "@" + modelData.name
                fontFamily: composer.theme.fontFamily
                fontSize: composer.theme.fontSize
                backgroundColor: composer.theme.colors.surface_alt
                foregroundColor: composer.accent
                onClicked: composer.complete(modelData.name)
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        QuestlineTextField {
            id: input
            objectName: composer.name + "-input"
            Layout.fillWidth: true
            theme: composer.theme
            maximumLength: 2000
            placeholderText: composer.placeholder
            onAccepted: composer.submit()
        }
        ShellButton {
            id: sendButton
            objectName: composer.name + "-send"
            enabled: !composer.busy && input.text.trim().length > 0
            label: composer.actionLabel
            fontFamily: composer.theme.fontFamily
            fontSize: composer.theme.fontSize
            backgroundColor: composer.accent
            foregroundColor: composer.theme.colors.background
            onClicked: composer.submit()
        }
    }
}
