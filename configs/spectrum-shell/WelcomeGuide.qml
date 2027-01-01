pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "ShellPalette.js" as ShellPalette

ColumnLayout {
    id: guide
    required property var theme
    required property string backendDir
    property int step: 0
    property string monitorName: ""
    property real screenHeight: 0
    readonly property bool smallScreen: screenHeight > 0 && screenHeight <= 900
    readonly property string barProfile: guide.theme.barProfiles?.[guide.monitorName] || guide.theme.barProfile || "standard"
    property bool active: true
    property bool choiceMade: false
    readonly property color featureAccent: ShellPalette.accent(guide.theme.colors, "welcome")
    readonly property var shortcuts: [
        {combo:"Super", label:qsTranslate("Spectrum", "Keyboard shortcuts")},
        {combo:"Super + D", label:qsTranslate("Spectrum", "Unified search")},
        {combo:"Super + Return", label:qsTranslate("Spectrum", "Terminal")},
        {combo:"Super + E", label:qsTranslate("Spectrum", "Files")},
        {combo:"Super + F", label:qsTranslate("Spectrum", "Toggle fullscreen")},
        {combo:"Super + 1 … 6", label:qsTranslate("Spectrum", "Switch workspace")},
        {combo:"Super + P", label:qsTranslate("Spectrum", "Control Center")},
        {combo:"Super + X", label:qsTranslate("Spectrum", "Session controls")}
    ]
    readonly property var steps: [
        {key:"hello", title:qsTranslate("Spectrum", "Hi, I'm Igor!"),
            text:qsTranslate("Spectrum", "Welcome to Igor Linux. I'll show you around in a few short steps. You can skip this and open it again later with Super + Ctrl + L.")},
        {key:"look", title:qsTranslate("Spectrum", "Make it yours"),
            text:qsTranslate("Spectrum", "Colors across the whole system come from your wallpaper. Pick one, or let me surprise you.")},
        {key:"bar", title:qsTranslate("Spectrum", "Place the bar"),
            text:qsTranslate("Spectrum", "The bar can sit on any side of the screen. Everything moves right away, so try them.")},
        {key:"shortcuts", title:qsTranslate("Spectrum", "Shortcuts worth knowing"),
            text:qsTranslate("Spectrum", "Super is the key with the Windows logo. Press it alone to see every shortcut.")},
        {key:"gaming", title:qsTranslate("Spectrum", "Do you play games?"),
            text:qsTranslate("Spectrum", "Game Mode installs the gaming tools, tunes the system while you play and measures your FPS.")},
        {key:"questline", title:qsTranslate("Spectrum", "Your quests"),
            text:qsTranslate("Spectrum", "Questline keeps your tasks and notes. Finishing them earns experience for your hero.")},
        {key:"safety", title:qsTranslate("Spectrum", "If something goes wrong"),
            text:qsTranslate("Spectrum", "Igor Linux saves a restore point before each package update. System Health shows problems and lets you go back.")}
    ]
    readonly property var current: steps[Math.max(0, Math.min(step, steps.length - 1))]
    readonly property bool lastStep: step >= steps.length - 1
    signal closeRequested()
    signal widgetRequested(string action)
    spacing: 14

    function finish(completed): void {
        // Terminar el recorrido cuenta como visto, salvo que la persona haya decidido otra cosa.
        if (completed && !choiceMade) theme.setGuideHidden(true);
        step = 0;
        choiceMade = false;
        closeRequested();
    }

    component Action: ShellButton {
        Layout.fillWidth: true
        fontFamily: guide.theme.fontFamily
        fontSize: guide.theme.fontSize
        backgroundColor: guide.theme.colors.surface_alt
        foregroundColor: guide.featureAccent
        wrapLabel: true
    }
    component Choices: RowLayout {
        id: choices
        property var options: []
        property string selected: ""
        property string prefix: ""
        signal chosen(string key)
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: choices.options
            Action {
                required property var modelData
                objectName: choices.prefix + modelData.key
                Layout.preferredWidth: 1
                label: modelData.label
                backgroundColor: choices.selected === modelData.key ? guide.featureAccent : guide.theme.colors.surface_alt
                foregroundColor: choices.selected === modelData.key ? guide.theme.colors.background : guide.theme.colors.foreground
                onClicked: choices.chosen(modelData.key)
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: guide.step === 0 ? 1 : 2
        columnSpacing: 16
        rowSpacing: 14
        Loader {
            id: igor
            objectName: "welcome-igor"
            Layout.fillWidth: guide.step === 0
            Layout.preferredWidth: 150
            Layout.preferredHeight: guide.step === 0 ? 210 : 78
            // Si falta el paquete de Igor, la guía sigue funcionando sin él.
            source: "WelcomeIgor.qml"
            visible: status === Loader.Ready
            Binding { target: igor.item; property: "active"; value: guide.active; when: igor.item }
            Binding { target: igor.item; property: "waving"; value: guide.step === 0 || guide.lastStep; when: igor.item }
            // Saluda aunque el Modo juego apague las animaciones: la persona abrió la guía a propósito.
            Binding { target: igor.item; property: "animationsEnabled"; value: true; when: igor.item }
            Binding { target: igor.item; property: "accent"; value: guide.featureAccent; when: igor.item }
            Binding { target: igor.item; property: "outfitSelection"; value: guide.theme.igorWardrobe?.selection ?? ({mode:"auto", outfitId:"none"}); when: igor.item }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                objectName: "welcome-title"
                Layout.fillWidth: true
                text: guide.current.title
                wrapMode: Text.Wrap
                color: guide.featureAccent
                font { family: guide.theme.fontFamily; pixelSize: guide.theme.fontSize + 6; bold: true }
            }
            Text {
                Layout.fillWidth: true
                text: guide.current.text
                wrapMode: Text.Wrap
                color: guide.theme.colors.foreground
                font { family: guide.theme.fontFamily; pixelSize: guide.theme.fontSize }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: guide.current.key === "hello"
        Action {
            objectName: "welcome-igor-visits"
            label: guide.theme.igorEnabled ? qsTranslate("Spectrum", "Igor visits your desktop: on") : qsTranslate("Spectrum", "Igor visits your desktop: off")
            onClicked: guide.theme.toggleIgor()
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: guide.current.key === "look"
        Action {
            objectName: "welcome-surprise"
            label: qsTranslate("Spectrum", "Surprise me")
            onClicked: guide.theme.runAction([guide.backendDir + "/theme-adapter", "random"])
        }
        Action {
            objectName: "welcome-wallpapers"
            label: qsTranslate("Spectrum", "Choose a wallpaper")
            onClicked: guide.widgetRequested("wallpapers")
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: guide.current.key === "bar"
        Choices {
            prefix: "welcome-bar-"
            selected: guide.theme.barPosition
            options: [{key:"top", label:qsTranslate("Spectrum", "Top")}, {key:"bottom", label:qsTranslate("Spectrum", "Bottom")},
                {key:"left", label:qsTranslate("Spectrum", "Left")}, {key:"right", label:qsTranslate("Spectrum", "Right")}]
            onChosen: key => guide.theme.setBarPosition(key)
        }
        Choices {
            prefix: "welcome-style-"
            selected: guide.theme.barStyle
            options: [{key:"full", label:qsTranslate("Spectrum", "Full")}, {key:"islands", label:qsTranslate("Spectrum", "Islands")}]
            onChosen: key => guide.theme.setBarStyle(key)
        }
        Choices {
            prefix: "welcome-profile-"
            // Elegir un perfil apagaría el Modo juego.
            enabled: !guide.theme.gamingActive
            selected: guide.barProfile
            options: [{key:"standard", label:qsTranslate("Spectrum", "Always visible")}, {key:"hybrid", label:qsTranslate("Spectrum", "Hide until I need it")}]
            onChosen: key => guide.theme.setBarProfile(key, guide.monitorName)
        }
        Text {
            objectName: "welcome-bar-tip"
            Layout.fillWidth: true
            visible: guide.smallScreen || guide.barProfile === "hybrid"
            text: guide.barProfile === "hybrid" ? qsTranslate("Spectrum", "Rest the pointer on either half of the bar's edge to show it.")
                : qsTranslate("Spectrum", "Your screen is small. Hiding the bar leaves more room for your windows.")
            wrapMode: Text.Wrap
            color: guide.featureAccent
            font { family: guide.theme.fontFamily; pixelSize: guide.theme.fontSize - 1 }
        }
    }
    GridLayout {
        Layout.fillWidth: true
        visible: guide.current.key === "shortcuts"
        columns: 2
        columnSpacing: 18
        rowSpacing: 8
        Repeater {
            model: guide.shortcuts.length * 2
            Text {
                required property int index
                readonly property var entry: guide.shortcuts[Math.floor(index / 2)]
                Layout.fillWidth: index % 2 === 1
                text: index % 2 === 0 ? entry.combo : entry.label
                color: index % 2 === 0 ? guide.featureAccent : guide.theme.colors.foreground
                font { family: guide.theme.fontFamily; pixelSize: guide.theme.fontSize; bold: index % 2 === 0 }
            }
        }
    }
    Action {
        objectName: "welcome-open"
        readonly property var target: ({shortcuts:["shortcuts", qsTranslate("Spectrum", "See every shortcut")],
            gaming:["game-mode", qsTranslate("Spectrum", "Open Game Mode")],
            questline:["questline", qsTranslate("Spectrum", "Open Questline")],
            safety:["system-health", qsTranslate("Spectrum", "Open System Health")]})[guide.current.key] || null
        visible: !!target
        label: target ? target[1] : ""
        onClicked: guide.widgetRequested(target[0])
    }

    Item { Layout.fillHeight: true }

    ShellCheckBox {
        objectName: "welcome-hide"
        Layout.alignment: Qt.AlignHCenter
        theme: guide.theme
        label: qsTranslate("Spectrum", "Stop showing this guide when I log in")
        value: guide.theme.guideHidden === true
        onChangeRequested: value => { guide.choiceMade = true; guide.theme.setGuideHidden(value); }
    }
    Row {
        Layout.alignment: Qt.AlignHCenter
        spacing: 8
        Repeater {
            model: guide.steps.length
            Rectangle {
                required property int index
                width: index === guide.step ? 22 : 8
                height: 8
                radius: 4
                color: index === guide.step ? guide.featureAccent : guide.theme.colors.surface_alt
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Action {
            objectName: "welcome-back"
            Layout.preferredWidth: 1
            label: guide.step === 0 ? qsTranslate("Spectrum", "Skip") : qsTranslate("Spectrum", "Back")
            foregroundColor: guide.theme.colors.muted
            onClicked: guide.step === 0 ? guide.finish(false) : guide.step--
        }
        Action {
            objectName: "welcome-next"
            Layout.preferredWidth: 1
            label: guide.lastStep ? qsTranslate("Spectrum", "Finish") : qsTranslate("Spectrum", "Next")
            backgroundColor: guide.featureAccent
            foregroundColor: guide.theme.colors.background
            onClicked: guide.lastStep ? guide.finish(true) : guide.step++
        }
    }
}
