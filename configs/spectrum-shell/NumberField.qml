import QtQuick
import QtQuick.Controls as Controls

// SpinBox solo acepta lo tecleado con Enter o al perder el foco; este avisa en cada tecla.
Controls.SpinBox {
    id: field
    signal numberEntered(int number)
    editable: true
    onValueModified: numberEntered(value)
    onActiveFocusChanged: if (activeFocus) Qt.callLater(selectNumber)
    function selectNumber(): void {
        if (activeFocus && contentItem.selectAll) contentItem.selectAll();
    }

    Connections {
        target: field.contentItem
        ignoreUnknownSignals: true
        function onTextEdited() {
            const number = parseInt(field.contentItem.text, 10);
            // Vacío o por debajo del mínimo todavía se está escribiendo.
            if (Number.isNaN(number) || number < field.from) return;
            field.numberEntered(Math.min(number, field.to));
            if (number > field.to) field.contentItem.text = field.displayText;
        }
    }
}
