// Управление биндами Hyprland. Изменения лежат в ~/.config/hypr/rice-binds.tsv
import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root
    property var binds: []
    property var changes: []
    property string find: ""
    property string editing: ""     // клавиша, которую меняем
    property bool adding: false
    property var mods: ["SUPER"]
    readonly property string home: Quickshell.env("HOME")

    FileView {
        id: list
        path: root.home + "/.cache/rice-binds.tsv"
        printErrors: false
        onLoaded: root.binds = text().split("\n").filter(l => l).map(l => { const p = l.split("\t"); return { keys: p[0], label: p[1] ?? "" } })
    }
    FileView {
        id: mine
        path: root.home + "/.config/hypr/rice-binds.tsv"
        printErrors: false
        onLoaded: root.changes = text().split("\n").filter(l => l)
    }
    Process { id: reload; command: ["hyprctl", "reload"]; onExited: later.restart() }
    Timer { id: later; interval: 800; onTriggered: list.reload() }

    function save(all) {
        changes = all
        mine.setText(all.join("\n") + "\n")
        adding = false
        editing = ""
        reload.running = true
    }
    function change(op, from, to, cmd) { save([...changes, [op, from, to, cmd.replace(/[\t\n]/g, " ")].join("\t")]) }

    component T: Text { color: "#f2f2f6"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; textFormat: Text.PlainText; elide: Text.ElideRight }
    component Btn: Rectangle {
        property alias text: t.text
        property bool active: false
        signal clicked()
        width: t.implicitWidth + 22; height: 30; radius: 15
        color: active ? "#7f8cff" : h.hovered ? "#3affffff" : "#1effffff"
        HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: parent.clicked() }
        T { id: t; anchors.centerIn: parent }
    }
    component Field: Rectangle {
        property alias text: input.text
        property string hint
        height: 32; radius: 16; color: "#1effffff"
        TextInput { id: input; anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; verticalAlignment: Text.AlignVCenter; color: "#f2f2f6"; clip: true; font.pixelSize: 13 }
        T { x: 14; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: parent.hint; opacity: 0.45 }
    }

    FloatingWindow {
        title: "Бинды"
        implicitWidth: 780
        implicitHeight: 620
        color: "#14141a"
        onVisibleChanged: if (!visible) Qt.quit()

        Item {
            anchors.fill: parent
            anchors.margins: 16

            Field { id: search; width: parent.width - 300; hint: "Поиск по клавише или действию"; onTextChanged: root.find = text.toLowerCase() }
            Row {
                anchors.right: parent.right
                spacing: 8
                Btn { text: "+ Добавить"; onClicked: { root.editing = ""; root.adding = true; keyField.text = ""; cmdField.text = ""; root.mods = ["SUPER"] } }
                Btn { text: "Отменить последнее"; onClicked: if (root.changes.length) root.save(root.changes.slice(0, -1)) }
            }

            // форма: новый бинд или новая клавиша / команда для старого
            Rectangle {
                id: form
                y: 44
                width: parent.width
                height: visible ? 134 : 0
                visible: root.adding || root.editing !== ""
                radius: 16
                color: "#1c1c25"

                Column {
                    x: 12; y: 12
                    width: parent.width - 24
                    spacing: 8
                    Row {
                        spacing: 8
                        Repeater {
                            model: ["SUPER", "CTRL", "ALT", "SHIFT"]
                            Btn {
                                required property string modelData
                                text: modelData
                                active: root.mods.includes(modelData)
                                onClicked: root.mods = active ? root.mods.filter(m => m !== modelData) : [...root.mods, modelData]
                            }
                        }
                        Field { id: keyField; width: 180; hint: "клавиша: R, F5, TAB" }
                    }
                    Field { id: cmdField; width: parent.width; hint: root.editing ? "новая команда (пусто = оставить действие)" : "команда, например: kitty" }
                    Row {
                        spacing: 8
                        Btn {
                            text: "Сохранить"
                            active: true
                            onClicked: {
                                const key = keyField.text.trim().toUpperCase()
                                if (!key) return
                                const combo = [...root.mods, key].join(" + ")
                                const cmd = cmdField.text.trim()
                                if (root.adding) { if (cmd) root.change("set", "", combo, cmd) }
                                else if (cmd) root.change("replace", root.editing, combo, cmd)
                                else if (combo !== root.editing) root.change("move", root.editing, combo, "")
                            }
                        }
                        Btn { text: "Отмена"; onClicked: { root.adding = false; root.editing = "" } }
                        T { visible: root.editing !== ""; text: "меняем " + root.editing; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }

            ListView {
                anchors.fill: parent
                anchors.topMargin: form.visible ? 190 : 46
                clip: true
                spacing: 4
                model: root.binds.filter(b => (b.keys + " " + b.label).toLowerCase().includes(root.find))

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 40
                    radius: 12
                    color: "#1c1c25"
                    T { x: 12; width: 230; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.keys; font.bold: true }
                    T { x: 250; width: parent.width - 420; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.label; opacity: 0.7 }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Btn {
                            text: "Изменить"
                            onClicked: {
                                const parts = modelData.keys.split(" + ")
                                root.adding = false
                                root.editing = modelData.keys
                                keyField.text = parts[parts.length - 1]
                                root.mods = parts.slice(0, -1)
                                cmdField.text = ""
                            }
                        }
                        Btn { text: "Удалить"; onClicked: root.change("del", modelData.keys, "", "") }
                    }
                }
                T { anchors.centerIn: parent; visible: root.binds.length === 0; text: "Список пуст. Выполни hyprctl reload и открой заново" }
            }
        }
    }
}
