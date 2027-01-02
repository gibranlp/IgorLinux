import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: chat
    required property var theme
    required property color accent
    property string campaignId: ""
    property var messages: []
    property var members: []
    property var reactions: []
    property string myName: ""
    property bool canWrite: false
    property bool canReact: false
    property bool busy: false
    property string reactingId: ""
    signal actionRequested(var payload)
    onCampaignIdChanged: { composer.text = ""; reactingId = ""; }
    spacing: 8

    function finished(action): void {
        if (action === "post_message") composer.text = "";
        if (action === "react_to_message") reactingId = "";
    }
    function mentionsMe(message): bool {
        return !!myName && !message.mine && message.text.toLowerCase().split(/\s+/).some(word => word.replace(/[.,;:!?)]+$/, "") === "@" + myName.toLowerCase());
    }
    component Label: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: chat.theme.colors.foreground
        font { family: chat.theme.fontFamily; pixelSize: chat.theme.fontSize }
    }

    Label { visible: chat.messages.length === 0; text: qsTranslate("Spectrum", "No messages yet."); color: chat.theme.colors.muted }
    ListView {
        id: list
        objectName: "questline-chat-messages"
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: chat.messages
        onCountChanged: Qt.callLater(positionViewAtEnd)
        delegate: Rectangle {
            id: message
            required property var modelData
            required property int index
            width: ListView.view.width
            implicitHeight: messageContent.implicitHeight + 16
            onHeightChanged: if (chat.reactingId === modelData.id) Qt.callLater(list.positionViewAtIndex, index, ListView.Contain)
            radius: 10
            color: chat.theme.colors.surface_alt
            border.color: chat.accent
            border.width: chat.mentionsMe(modelData) ? 1 : 0
            ColumnLayout {
                id: messageContent
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                spacing: 3
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: message.modelData.author + "  ·  " + message.modelData.day + " " + message.modelData.time; color: chat.accent }
                    Label { Layout.fillWidth: false; visible: text !== ""; text: message.modelData.reactions.join(" ") }
                    ShellButton {
                        objectName: "questline-chat-react-" + message.modelData.id
                        visible: chat.canReact
                        label: "+"
                        Accessible.name: qsTranslate("Spectrum", "React")
                        fontFamily: chat.theme.fontFamily
                        fontSize: chat.theme.fontSize
                        backgroundColor: chat.theme.colors.background
                        foregroundColor: chat.theme.colors.foreground
                        onClicked: {
                            chat.reactingId = chat.reactingId === message.modelData.id ? "" : message.modelData.id;
                        }
                    }
                }
                Label { text: message.modelData.text }
                Flow {
                    Layout.fillWidth: true
                    visible: chat.reactingId === message.modelData.id
                    spacing: 6
                    Repeater {
                        model: chat.reactingId === message.modelData.id ? chat.reactions : []
                        ShellButton {
                            required property string modelData
                            required property int index
                            readonly property bool chosen: message.modelData.reactions.includes(modelData)
                            objectName: "questline-chat-reaction-" + index
                            enabled: !chat.busy
                            label: modelData
                            fontFamily: chat.theme.fontFamily
                            fontSize: chat.theme.fontSize
                            backgroundColor: chosen ? chat.accent : chat.theme.colors.background
                            foregroundColor: chat.theme.colors.foreground
                            onClicked: chat.actionRequested({action:"react_to_message", project_id:chat.campaignId, id:message.modelData.id, emoji:modelData})
                        }
                    }
                    Label { width: implicitWidth; text: qsTranslate("Spectrum", "Only you see your reactions."); color: chat.theme.colors.muted }
                }
            }
        }
    }
    QuestlineComposer {
        id: composer
        name: "questline-chat"
        visible: chat.canWrite
        Layout.fillWidth: true
        theme: chat.theme
        accent: chat.accent
        members: chat.members
        busy: chat.busy
        placeholder: qsTranslate("Spectrum", "Message — use @ to mention someone")
        onSubmitted: text => chat.actionRequested({action:"post_message", project_id:chat.campaignId, content:text})
    }
}
