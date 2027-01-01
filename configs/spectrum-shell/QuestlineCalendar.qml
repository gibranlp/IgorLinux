pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

ColumnLayout {
    id: calendar
    required property var theme
    property var questline: ({available: false})
    property bool loaded: false
    property var appointments: []
    property var evolution: null
    property Item eventEditorHost: parent
    // En pantallas bajas la agenda va a la derecha del mes en lugar de debajo.
    property bool wide: false
    property bool sourcesExpanded: false
    property bool linksExpanded: false
    signal eventRequested(var event)
    signal taskCreationRequested(string day)
    signal evolutionRequested()
    property date today: new Date()
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)
    property string selectedDate: dateKey(today)
    readonly property int offset: (month.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
    readonly property var entries: combinedEntries().sort((a,b) =>
        a.date.localeCompare(b.date) || (a.kind === "event" ? a.all_day ? 0 : 1 : 2) - (b.kind === "event" ? b.all_day ? 0 : 1 : 2)
        || (a.start || "").localeCompare(b.start || "") || a.title.localeCompare(b.title))
    readonly property var selectedEntries: entries.filter(item => item.date === selectedDate)
    signal itemRequested(string taskId, string stepId)
    spacing: 12

    component EventField: Controls.TextField {
        id: field
        Layout.fillWidth: true
        implicitHeight: 36
        padding: 10
        color: enabled ? calendar.theme.colors.foreground : calendar.theme.colors.muted
        placeholderTextColor: calendar.theme.colors.muted
        selectionColor: calendar.theme.colors.accent
        selectedTextColor: calendar.theme.colors.background || calendar.theme.colors.surface
        font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize }
        background: Rectangle {
            radius: 10
            color: calendar.theme.colors.surface_alt
            border.width: field.activeFocus ? 1 : 0
            border.color: calendar.theme.colors.accent
        }
    }

    component EventLabel: Text {
        color: calendar.theme.colors.foreground
        font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize }
    }

    function dateKey(value): string { return Qt.formatDate(value, "yyyy-MM-dd"); }
    function validDate(value): bool {
        if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
        const parts = value.split("-").map(Number);
        return dateKey(new Date(parts[0], parts[1] - 1, parts[2], 12)) === value;
    }
    function dueEntries() {
        if (!questline.available) return [];
        const tasks = (questline.tasks || []).filter(task => !task.completed);
        const parents = new Map(tasks.map(task => [task.id, task]));
        const result = tasks.filter(task => validDate(task.due_date)).map(task => ({
            kind: "task", taskId: task.id, stepId: "", title: task.title, context: task.campaign || "Unfiled", date: task.due_date
        }));
        for (const step of questline.steps || []) {
            const parent = parents.get(step.parent_task_id);
            if (parent && !step.completed && validDate(step.due_date)) result.push({
                kind: "task", taskId: parent.id, stepId: step.id, title: step.title,
                context: (parent.campaign || "Unfiled") + " · " + parent.title, date: step.due_date
            });
        }
        return result.sort((a, b) => a.date.localeCompare(b.date) || a.title.localeCompare(b.title));
    }
    function appointmentEntries() {
        return appointments.filter(item => validDate(item.date) && item.uid && item.source_uid).map(item => Object.assign({},item,{kind:"event",title:item.title || qsTranslate("Spectrum", "Untitled appointment"),context:item.calendar || ""}));
    }
    function combinedEntries() {
        const events = appointmentEntries();
        const visibleDates = new Set(events.map(event => JSON.stringify([event.source_uid, event.uid, event.date])));
        const taskLinks = new Map((evolution?.taskPairs || []).map(pair => [pair.task, pair]));
        return dueEntries().filter(item => {
            const pair = taskLinks.get(item.taskId);
            return item.stepId || !pair || !visibleDates.has(JSON.stringify([pair.calendar, pair.event, item.date]));
        }).concat(events);
    }
    function entryColor(item): color {
        return item.kind === "event" && /^#[0-9a-fA-F]{6}$/.test(item.color || "") ? item.color : dueColor(item.date);
    }
    function dayColors(key) {
        const items = entries.filter(item => item.date === key);
        const colors = [];
        if (items.some(item => item.kind !== "event")) colors.push(String(dueColor(key)));
        for (const item of items.filter(item => item.kind === "event")) {
            const color = String(entryColor(item));
            if (!colors.includes(color)) colors.push(color);
        }
        return colors.slice(0,3);
    }
    function eventTime(item): string {
        return item.all_day ? qsTranslate("Spectrum", "All day") : item.start_text === item.end_text ? item.start_text : item.start_text + "–" + item.end_text;
    }
    function urgency(value): string {
        const parts = value.split("-").map(Number);
        const days = (Date.UTC(parts[0], parts[1] - 1, parts[2])
            - Date.UTC(today.getFullYear(), today.getMonth(), today.getDate())) / 86400000;
        return days <= 0 ? "due" : days <= 3 ? "soon" : "later";
    }
    function dueColor(value): color {
        const level = urgency(value);
        return level === "due" ? (theme.colors.accent_alt || theme.colors.foreground) : level === "soon" ? (theme.colors.accent_alt || theme.colors.foreground) : theme.colors.accent;
    }
    function showToday(): void {
        today = new Date();
        month = new Date(today.getFullYear(), today.getMonth(), 1);
        selectedDate = dateKey(today);
    }
    function changeMonth(delta): void {
        month = new Date(month.getFullYear(), month.getMonth() + delta, 1);
        selectedDate = dateKey(month);
    }
    onSelectedDateChanged: agenda.contentY = 0

    function openEventEditor(day): void {
        if (!evolution) return;
        selectedDate = day;
        evolution.clearSaveError();
        eventEditor.open(day);
    }

    Connections {
        target: calendar.evolution
        function onEventSaved() { eventEditor.close(); }
        function onEventEditorRequested(event) { eventEditor.open(event.date, event); }
        function onActiveChanged() {
            if (!calendar.evolution.active) eventEditor.close();
        }
        function onCalendarsChanged() {
            if (eventEditor.visible && !eventEditor.sources.length) eventEditor.loadSources();
        }
    }

    FocusScope {
        id: eventEditor
        objectName: "calendar-event-editor"
        parent: calendar.eventEditorHost
        anchors.fill: parent
        visible: false
        z: 2
        palette.window: calendar.theme.colors.surface
        palette.windowText: calendar.theme.colors.foreground
        palette.base: calendar.theme.colors.surface_alt
        palette.text: calendar.theme.colors.foreground
        palette.placeholderText: calendar.theme.colors.muted
        palette.button: calendar.theme.colors.surface_alt
        palette.buttonText: calendar.theme.colors.foreground
        palette.highlight: calendar.theme.colors.accent
        palette.highlightedText: calendar.theme.colors.surface
        property string day: ""
        property var original: null
        property var sources: []
        readonly property bool saving: calendar.evolution !== null && calendar.evolution.savingEvent
        function loadSources(): void {
            sources = calendar.evolution.calendars;
            sourceChoice.currentIndex = sources.length === 1 ? 0 : -1;
        }
        function open(date, event = null): void {
            day = date;
            original = event;
            eventTitle.text = event ? event.title : "";
            eventLocation.text = event ? event.location : "";
            eventNotes.text = event ? event.notes : "";
            allDay.checked = event ? event.all_day : false;
            startTime.text = event && !event.all_day ? event.start : "09:00";
            endTime.text = event && !event.all_day ? event.end : "10:00";
            repeatChoice.currentIndex = 0;
            repeatInterval.text = "1";
            loadSources();
            visible = true;
            eventTitle.forceActiveFocus();
        }
        function close(): void { visible = false; }
        Keys.onEscapePressed: if (!saving) close()

        Rectangle {
            anchors.fill: parent
            radius: 32
            color: Qt.alpha(calendar.theme.colors.background || calendar.theme.colors.surface, 0.72)
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: wheel => wheel.accepted = true
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(440, parent.width - 32)
            height: editorFields.implicitHeight + 36
            radius: 18
            color: calendar.theme.colors.surface
            border.color: calendar.theme.colors.surface_alt
        }
        ColumnLayout {
            id: editorFields
            anchors.centerIn: parent
            width: Math.min(440, parent.width - 32) - 36
            spacing: 8
            EventLabel {
                Layout.fillWidth: true
                text: (eventEditor.original ? qsTranslate("Spectrum", "Edit event") : qsTranslate("Spectrum", "New event"))
                    + " · " + Qt.formatDate(new Date(eventEditor.day + "T12:00:00"), "ddd, d MMM yyyy")
                font.pixelSize: calendar.theme.fontSize + 3
                font.bold: true
            }
            EventField {
                id: eventTitle
                objectName: "calendar-event-title"
                enabled: !eventEditor.saving
                placeholderText: qsTranslate("Spectrum", "Event title")
                Accessible.name: placeholderText
                maximumLength: 512
            }
            FocusChoice {
                id: sourceChoice
                objectName: "calendar-event-source"
                theme: calendar.theme
                visible: !eventEditor.original
                Layout.fillWidth: true
                enabled: !eventEditor.saving && count > 0
                model: eventEditor.sources
                textRole: "name"
                valueRole: "uid"
                displayText: currentIndex < 0 ? qsTranslate("Spectrum", "Choose a calendar") : currentText
                Accessible.name: qsTranslate("Spectrum", "Calendar")
                indicator: EventLabel {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: sourceChoice.popup.visible ? "▴" : "▾"
                }
                popup.background: Rectangle {
                    radius: 10
                    color: calendar.theme.colors.surface_alt
                    border.color: calendar.theme.colors.accent
                }
            }
            EventLabel {
                Layout.fillWidth: true
                visible: !!eventEditor.original
                text: eventEditor.original ? eventEditor.sources.find(source => source.uid === eventEditor.original.source_uid)?.name || "" : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: calendar.theme.colors.muted
            }
            Controls.CheckBox {
                id: allDay
                enabled: !eventEditor.saving
                text: qsTranslate("Spectrum", "All day")
                spacing: 8
                indicator: Rectangle {
                    x: allDay.leftPadding
                    y: (allDay.height - height) / 2
                    implicitWidth: 20
                    implicitHeight: 20
                    radius: 5
                    color: allDay.checked ? calendar.theme.colors.accent : calendar.theme.colors.surface_alt
                    border.color: allDay.activeFocus || allDay.hovered ? calendar.theme.colors.accent : calendar.theme.colors.muted
                    EventLabel {
                        anchors.centerIn: parent
                        visible: allDay.checked
                        text: "✓"
                        color: calendar.theme.colors.background || calendar.theme.colors.surface
                    }
                }
                contentItem: EventLabel {
                    leftPadding: allDay.indicator.width + allDay.spacing
                    text: allDay.text
                    color: allDay.enabled ? calendar.theme.colors.foreground : calendar.theme.colors.muted
                    verticalAlignment: Text.AlignVCenter
                }
            }
            GridLayout {
                visible: !allDay.checked
                enabled: !eventEditor.saving
                columns: 2
                EventLabel { text: qsTranslate("Spectrum", "Start (HH:MM)") }
                EventLabel { text: qsTranslate("Spectrum", "End (HH:MM)") }
                EventField {
                    id: startTime
                    Accessible.name: qsTranslate("Spectrum", "Start (HH:MM)")
                    maximumLength: 5
                }
                EventField {
                    id: endTime
                    Accessible.name: qsTranslate("Spectrum", "End (HH:MM)")
                    maximumLength: 5
                }
            }
            EventField {
                id: eventLocation
                enabled: !eventEditor.saving
                placeholderText: qsTranslate("Spectrum", "Location")
                Accessible.name: placeholderText
                maximumLength: 512
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !eventEditor.original
                enabled: !eventEditor.saving
                EventLabel { text: repeatChoice.currentIndex > 0 ? qsTranslate("Spectrum", "Repeat every") : qsTranslate("Spectrum", "Repeat") }
                EventField {
                    id: repeatInterval
                    objectName: "calendar-repeat-interval"
                    visible: repeatChoice.currentIndex > 0
                    Layout.fillWidth: false
                    Layout.preferredWidth: 62
                    validator: IntValidator { bottom: 1; top: 999 }
                    maximumLength: 3
                    Accessible.name: qsTranslate("Spectrum", "Repeat interval")
                }
                FocusChoice {
                    id: repeatChoice
                    objectName: "calendar-repeat-unit"
                    theme: calendar.theme
                    Layout.fillWidth: true
                    textRole: "label"
                    valueRole: "frequency"
                    Accessible.name: qsTranslate("Spectrum", "Repeat")
                    model: [
                        {label: qsTranslate("Spectrum", "Does not repeat"), frequency: ""},
                        {label: qsTranslate("Spectrum", "Days"), frequency: "DAILY"},
                        {label: qsTranslate("Spectrum", "Weeks"), frequency: "WEEKLY"},
                        {label: qsTranslate("Spectrum", "Months"), frequency: "MONTHLY"},
                        {label: qsTranslate("Spectrum", "Years"), frequency: "YEARLY"}
                    ]
                }
            }
            ThinScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                contentWidth: availableWidth
                thumbColor: calendar.theme.colors.muted
                enabled: !eventEditor.saving
                background: Rectangle {
                    radius: 10
                    color: calendar.theme.colors.surface_alt
                    border.width: eventNotes.activeFocus ? 1 : 0
                    border.color: calendar.theme.colors.accent
                }
                Controls.TextArea {
                    id: eventNotes
                    padding: 10
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    placeholderText: qsTranslate("Spectrum", "Notes")
                    Accessible.name: placeholderText
                    color: enabled ? calendar.theme.colors.foreground : calendar.theme.colors.muted
                    placeholderTextColor: calendar.theme.colors.muted
                    selectionColor: calendar.theme.colors.accent
                    selectedTextColor: calendar.theme.colors.background || calendar.theme.colors.surface
                    font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize }
                    background: null
                }
            }
            EventLabel {
                Layout.fillWidth: true
                visible: text.length > 0
                text: eventNotes.length > 4096 ? qsTranslate("Spectrum", "Keep notes to 4,096 characters or fewer.")
                    : !calendar.evolution ? "" : calendar.evolution.saveError
                    || (!eventEditor.sources.length && !calendar.evolution.busy
                        ? qsTranslate("Spectrum", "Add a calendar in Evolution to save events here.") : "")
                wrapMode: Text.Wrap
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                ShellButton {
                    objectName: "calendar-new-questline-task"
                    visible: !eventEditor.original && calendar.questline.available
                    enabled: !eventEditor.saving
                    label: qsTranslate("Spectrum", "New Questline task")
                    fontFamily: calendar.theme.fontFamily
                    fontSize: calendar.theme.fontSize
                    backgroundColor: calendar.theme.colors.surface_alt
                    foregroundColor: calendar.theme.colors.foreground
                    onClicked: {
                        eventEditor.close();
                        calendar.taskCreationRequested(eventEditor.day);
                    }
                }
                ShellButton {
                    enabled: !eventEditor.saving
                    label: qsTranslate("Spectrum", "Cancel")
                    fontFamily: calendar.theme.fontFamily
                    fontSize: calendar.theme.fontSize
                    backgroundColor: calendar.theme.colors.surface_alt
                    foregroundColor: calendar.theme.colors.foreground
                    onClicked: eventEditor.close()
                }
                ShellButton {
                    objectName: "calendar-save-event"
                    enabled: calendar.evolution && !calendar.evolution.busy && (eventEditor.original || sourceChoice.currentIndex >= 0)
                        && eventTitle.text.trim().length > 0 && eventNotes.length <= 4096
                        && (repeatChoice.currentIndex === 0 || repeatInterval.acceptableInput)
                    label: eventEditor.saving ? qsTranslate("Spectrum", "Saving…") : qsTranslate("Spectrum", "Save event")
                    fontFamily: calendar.theme.fontFamily
                    fontSize: calendar.theme.fontSize
                    backgroundColor: enabled ? calendar.theme.colors.accent : calendar.theme.colors.surface_alt
                    foregroundColor: enabled ? calendar.theme.colors.background || calendar.theme.colors.surface : calendar.theme.colors.foreground
                    onClicked: calendar.evolution.saveEvent({
                        uid: eventEditor.original ? eventEditor.original.uid : "",
                        revision: eventEditor.original ? eventEditor.original.revision : "",
                        source_uid: eventEditor.original ? eventEditor.original.source_uid : sourceChoice.currentValue, date: eventEditor.day,
                        title: eventTitle.text, all_day: allDay.checked, start: startTime.text, end: endTime.text,
                        location: eventLocation.text, notes: eventNotes.text,
                        repeat: repeatChoice.currentValue, interval: repeatChoice.currentIndex > 0 ? Number(repeatInterval.text) : 1
                    })
                }
            }
        }
    }

    RowLayout {
        visible: calendar.evolution !== null
        Layout.fillWidth: true
        ShellButton {
            objectName: "calendar-sources-toggle"
            label: qsTranslate("Spectrum", "Calendars") + (calendar.sourcesExpanded ? " ▴" : " ▾")
            fontFamily: calendar.theme.fontFamily
            fontSize: calendar.theme.fontSize
            backgroundColor: calendar.theme.colors.surface_alt
            foregroundColor: calendar.theme.colors.foreground
            onClicked: calendar.sourcesExpanded = !calendar.sourcesExpanded
        }
        ShellButton {
            objectName: "calendar-links-toggle"
            visible: !!calendar.evolution?.profile
            label: qsTranslate("Spectrum", "Calendar links") + (calendar.linksExpanded ? " ▴" : " ▾")
            fontFamily: calendar.theme.fontFamily
            fontSize: calendar.theme.fontSize
            backgroundColor: calendar.theme.colors.surface_alt
            foregroundColor: calendar.theme.colors.foreground
            onClicked: calendar.linksExpanded = !calendar.linksExpanded
        }
        Item { Layout.fillWidth: true }
        ShellButton {
            objectName: "calendar-open-evolution"
            label: qsTranslate("Spectrum", "Open Evolution")
            fontFamily: calendar.theme.fontFamily
            fontSize: calendar.theme.fontSize
            backgroundColor: calendar.theme.colors.surface_alt
            foregroundColor: calendar.theme.colors.foreground
            onClicked: calendar.evolutionRequested()
        }
    }
    ColumnLayout {
        visible: calendar.linksExpanded && !!calendar.evolution?.profile
        Layout.fillWidth: true
        spacing: 6
        EventLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: qsTranslate("Spectrum", "Link a calendar to a local Questline project to copy upcoming appointments and dated tasks both ways.")
            color: calendar.theme.colors.muted
        }
        FocusChoice {
            id: linkCalendar
            objectName: "calendar-link-calendar"
            theme: calendar.theme
            Layout.fillWidth: true
            model: calendar.evolution?.calendars || []
            textRole: "name"
            valueRole: "uid"
            currentIndex: -1
            displayText: currentIndex < 0 ? qsTranslate("Spectrum", "Choose a calendar") : currentText
            Accessible.name: qsTranslate("Spectrum", "Calendar")
        }
        FocusChoice {
            id: linkProject
            objectName: "calendar-link-project"
            theme: calendar.theme
            Layout.fillWidth: true
            model: (calendar.questline.campaigns || []).filter(project => !project.is_shared)
            textRole: "name"
            valueRole: "id"
            currentIndex: -1
            displayText: currentIndex < 0 ? qsTranslate("Spectrum", "Choose a Questline project") : currentText
            Accessible.name: qsTranslate("Spectrum", "Questline project")
        }
        ShellButton {
            objectName: "calendar-link-save"
            label: qsTranslate("Spectrum", "Link calendar")
            enabled: !!calendar.evolution?.profile && !calendar.evolution.busy
                && linkCalendar.currentIndex >= 0 && linkProject.currentIndex >= 0
            fontFamily: calendar.theme.fontFamily
            fontSize: calendar.theme.fontSize
            backgroundColor: calendar.theme.colors.accent
            foregroundColor: calendar.theme.colors.background || calendar.theme.colors.surface
            onClicked: calendar.evolution.setLink(linkCalendar.currentValue, linkProject.currentValue, true)
        }
        EventLabel {
            Layout.fillWidth: true
            visible: text.length > 0
            wrapMode: Text.Wrap
            text: calendar.evolution?.linkError || ""
        }
        Repeater {
            model: calendar.evolution?.calendarLinks || []
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    EventLabel {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        text: (calendar.evolution.calendars.find(item => item.uid === modelData.calendar)?.name || qsTranslate("Spectrum", "Unavailable calendar"))
                            + " · " + ((calendar.questline.campaigns || []).find(item => item.id === modelData.project)?.name || qsTranslate("Spectrum", "Unavailable project"))
                    }
                    EventLabel {
                        Layout.fillWidth: true
                        visible: !!modelData.status
                        wrapMode: Text.Wrap
                        color: calendar.theme.colors.muted
                        text: modelData.status === "pending" ? qsTranslate("Spectrum", "More items will sync shortly.")
                            : qsTranslate("Spectrum", "Could not sync this link. Check the calendar and project.")
                    }
                }
                ShellButton {
                    label: qsTranslate("Spectrum", "Unlink")
                    enabled: !calendar.evolution.busy
                    fontFamily: calendar.theme.fontFamily
                    fontSize: calendar.theme.fontSize
                    backgroundColor: calendar.theme.colors.surface_alt
                    foregroundColor: calendar.theme.colors.foreground
                    onClicked: calendar.evolution.setLink(modelData.calendar, modelData.project, false)
                }
            }
        }
    }
    Flow {
        visible: calendar.sourcesExpanded && calendar.evolution !== null
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: calendar.evolution ? calendar.evolution.calendars : []
            ShellButton {
                required property var modelData
                objectName: "calendar-source-" + modelData.uid
                label: (modelData.selected ? "✓ " : "○ ") + modelData.name
                width: Math.min(implicitWidth,parent.width)
                fontFamily: calendar.theme.fontFamily
                fontSize: calendar.theme.fontSize - 1
                enabled: calendar.evolution && !calendar.evolution.busy
                backgroundColor: modelData.selected ? Qt.alpha(modelData.color,0.22) : calendar.theme.colors.surface_alt
                foregroundColor: calendar.theme.colors.foreground
                border.width: modelData.selected ? 1 : 0
                border.color: modelData.color
                Accessible.role: Accessible.CheckBox
                Accessible.checked: modelData.selected
                onClicked: calendar.evolution.select(modelData.uid,!modelData.selected)
            }
        }
    }
    Text {
        Layout.fillWidth: true
        visible: calendar.evolution !== null && text.length > 0
        text: !calendar.evolution ? "" : calendar.evolution.error || ((calendar.evolution.busy || !calendar.evolution.loaded) ? qsTranslate("Spectrum", "Loading appointments…")
            : !calendar.evolution.available ? qsTranslate("Spectrum", "Evolution calendars are unavailable. Questline deadlines are still shown.")
            : calendar.evolution.failures.length ? qsTranslate("Spectrum", "Some calendars could not be read. Open Evolution to check your accounts.")
            : calendar.evolution.limited ? qsTranslate("Spectrum", "Showing a limited agenda. Open Evolution for all appointments.")
            : !calendar.evolution.calendars.length ? qsTranslate("Spectrum", "Add a calendar in Evolution to show appointments here.") : "")
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: calendar.theme.colors.muted
        font { family:calendar.theme.fontFamily; pixelSize:calendar.theme.fontSize - 2 }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: calendar.wide ? 2 : 1
        columnSpacing: 20
        rowSpacing: calendar.spacing

        Rectangle {
            objectName: "calendar-month"
            Layout.fillWidth: true
            Layout.preferredWidth: 3
            Layout.alignment: Qt.AlignTop
            implicitHeight: monthContent.implicitHeight + 32
            radius: 18
            color: calendar.theme.colors.surface_alt
            ColumnLayout {
                id: monthContent
                anchors { fill: parent; margins: 16 }
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: Qt.formatDate(calendar.month, "MMMM yyyy")
                        color: calendar.theme.colors.foreground
                        font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize + 3; bold: true }
                    }
                    ShellButton {
                        objectName: "calendar-today"
                        label: qsTranslate("Spectrum", "Today")
                        fontFamily: calendar.theme.fontFamily
                        fontSize: calendar.theme.fontSize - 1
                        backgroundColor: calendar.theme.colors.surface
                        foregroundColor: calendar.theme.colors.foreground
                        onClicked: calendar.showToday()
                    }
                    Repeater {
                        model: [-1, 1]
                        ShellButton {
                            required property int modelData
                            objectName: modelData < 0 ? "calendar-previous" : "calendar-next"
                            label: modelData < 0 ? "‹" : "›"
                            fontFamily: calendar.theme.fontFamily
                            fontSize: calendar.theme.fontSize + 2
                            backgroundColor: calendar.theme.colors.surface
                            foregroundColor: calendar.theme.colors.foreground
                            onClicked: calendar.changeMonth(modelData)
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    rowSpacing: 5
                    columnSpacing: 5
                    Repeater {
                        model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: qsTranslate("Calendar", modelData)
                            color: calendar.theme.colors.muted
                            font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize - 2 }
                        }
                    }
                    Repeater {
                        model: 42
                        Rectangle {
                            id: cell
                            required property int index
                            readonly property int day: index - calendar.offset + 1
                            readonly property bool valid: day > 0 && day <= calendar.daysInMonth
                            readonly property string key: valid ? calendar.dateKey(new Date(calendar.month.getFullYear(), calendar.month.getMonth(), day, 12)) : ""
                            readonly property int count: calendar.entries.filter(item => item.date === key).length
                            readonly property bool selected: valid && key === calendar.selectedDate
                            readonly property bool isToday: valid && key === calendar.dateKey(calendar.today)
                            readonly property var markerColors: calendar.dayColors(key)
                            readonly property color markerColor: markerColors.length ? markerColors[0] : calendar.theme.colors.accent
                            objectName: "calendar-day-" + key
                            Layout.fillWidth: true
                            implicitHeight: Math.max(40, calendar.theme.fontSize + 26)
                            radius: 9
                            color: selected ? Qt.alpha(markerColor, 0.3) : count ? Qt.alpha(markerColor, 0.12) : "transparent"
                            border.width: selected || isToday ? 1 : 0
                            border.color: selected ? markerColor : calendar.theme.colors.accent
                            Accessible.role: Accessible.Button
                            Accessible.name: key + (count ? ", " + count + " due" : "")
                            Accessible.onPressAction: if (valid) calendar.selectedDate = key
                            Text {
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 5 }
                                text: cell.valid ? String(cell.day) : ""
                                color: cell.count ? cell.markerColor : calendar.theme.colors.foreground
                                font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize + 1; bold: cell.isToday || cell.count > 0 }
                            }
                            Row {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                                spacing: 3
                                Repeater {
                                    model: cell.markerColors
                                    Rectangle {
                                        required property string modelData
                                        width: 5
                                        height: 4
                                        radius: 2
                                        color: modelData
                                    }
                                }
                            }
                            KeyboardAction {
                                anchors.fill: parent
                                enabled: cell.valid
                                acceptedButtons: calendar.evolution ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onActivated: button => {
                                    if (button === Qt.RightButton) calendar.openEventEditor(cell.key);
                                    else calendar.selectedDate = cell.key;
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14
                    Repeater {
                        model: [{label: qsTranslate("Spectrum", "Later"), color: calendar.theme.colors.accent},
                            {label: qsTranslate("Spectrum", "Within 3 days"), color: calendar.theme.colors.accent_alt || calendar.theme.colors.foreground},
                            {label: qsTranslate("Spectrum", "Today / overdue"), color: calendar.theme.colors.accent_alt || calendar.theme.colors.foreground}]
                        RowLayout {
                            required property var modelData
                            spacing: 5
                            Rectangle { width: 5; height: 5; radius: 3; color: modelData.color }
                            Text {
                                text: modelData.label
                                color: calendar.theme.colors.muted
                                font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize - 3 }
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
            }
        }

        ColumnLayout {
            objectName: "calendar-day-details"
            Layout.fillWidth: true
            Layout.fillHeight: calendar.wide
            Layout.preferredWidth: 2
            Layout.alignment: Qt.AlignTop
            spacing: calendar.spacing

            Text {
                Layout.fillWidth: true
                text: Qt.formatDate(new Date(Number(calendar.selectedDate.slice(0, 4)), Number(calendar.selectedDate.slice(5, 7)) - 1, Number(calendar.selectedDate.slice(8, 10)), 12), "dddd, d MMMM")
                    + (calendar.selectedEntries.length ? " · " + calendar.selectedEntries.length + (calendar.evolution ? qsTranslate("Spectrum", " items") : qsTranslate("Spectrum", " due")) : "")
                color: calendar.theme.colors.foreground
                wrapMode: Text.WordWrap
                font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize; bold: true }
            }
            Text {
                Layout.fillWidth: true
                visible: calendar.selectedEntries.length === 0
                text: calendar.evolution ? qsTranslate("Spectrum", "No appointments or deadlines on this day.") : !calendar.loaded ? qsTranslate("Spectrum", "Loading due dates…") : !calendar.questline.available
                    ? (calendar.questline.error ? qsTranslate("Spectrum", "Could not load Questline due dates.") : qsTranslate("Spectrum", "Questline due dates are unavailable."))
                    : calendar.evolution ? qsTranslate("Spectrum", "No appointments or deadlines on this day.") : qsTranslate("Spectrum", "No tasks or steps due on this day.")
                color: calendar.theme.colors.muted
                wrapMode: Text.WordWrap
                font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize - 1 }
            }
            ListView {
                id: agenda
                objectName: "calendar-agenda"
                Layout.fillWidth: true
                // A lo ancho llena la altura del mes y se desplaza por dentro.
                Layout.fillHeight: calendar.wide
                Layout.preferredHeight: calendar.wide ? 0 : Math.min(contentHeight, 180)
                visible: count > 0
                clip: true
                spacing: 5
                boundsBehavior: Flickable.StopAtBounds
                model: calendar.selectedEntries
                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    width: agenda.width
                    implicitHeight: agendaText.implicitHeight + 18
                    radius: 10
                    color: calendar.theme.colors.surface_alt
                    RowLayout {
                        anchors { fill: parent; margins: 9 }
                        z: 1
                        spacing: 10
                        Rectangle { width: 4; Layout.fillHeight: true; radius: 2; color: calendar.entryColor(modelData) }
                        ColumnLayout {
                            id: agendaText
                            Layout.fillWidth: true
                            spacing: 3
                            Text {
                                Layout.fillWidth: true
                                text: (modelData.kind === "event" ? calendar.wide ? "" : qsTranslate("Spectrum", "Appointment · ") : modelData.stepId ? qsTranslate("Spectrum", "Step · ") : qsTranslate("Spectrum", "Task · ")) + modelData.title
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: calendar.theme.colors.foreground
                                font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize; bold: true }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.kind === "event" ? [calendar.eventTime(modelData),modelData.calendar,modelData.location].filter(Boolean).join(" · ") : modelData.context
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: calendar.theme.colors.muted
                                font { family: calendar.theme.fontFamily; pixelSize: calendar.theme.fontSize - 2 }
                            }
                        }
                        ShellButton {
                            objectName: "calendar-edit-event"
                            visible: entry.modelData.kind === "event" && calendar.evolution !== null
                            enabled: calendar.evolution !== null && !calendar.evolution.busy
                            label: qsTranslate("Spectrum", "Edit")
                            fontFamily: calendar.theme.fontFamily
                            fontSize: calendar.theme.fontSize - 1
                            backgroundColor: calendar.theme.colors.surface
                            foregroundColor: calendar.theme.colors.foreground
                            onClicked: calendar.evolution.editEvent(entry.modelData)
                        }
                        Text { text: "›"; color: calendar.theme.colors.muted; font.pixelSize: calendar.theme.fontSize + 4 }
                    }
                    KeyboardAction {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: entry.modelData.kind === "event" ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
                        onActivated: button => {
                            if (entry.modelData.kind !== "event") calendar.itemRequested(entry.modelData.taskId, entry.modelData.stepId);
                            else if (button === Qt.RightButton || !calendar.evolution) calendar.eventRequested(entry.modelData);
                            else calendar.evolution.editEvent(entry.modelData);
                        }
                    }
                }
            }
            Item { visible: calendar.wide && agenda.count === 0; Layout.fillHeight: true }
        }
    }
}
