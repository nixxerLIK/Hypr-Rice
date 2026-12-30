// Панель настроек рядом с меню островка
import Quickshell
import QtQuick

Rectangle {
    id: panel
    property int tab: 0
    width: 420
    height: Math.max(menu.implicitHeight, body.implicitHeight) + 24
    radius: 18
    color: "transparent"
    Skin { menu: true }

    component T: Text { color: "#ffffff"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
    component Chip: Rectangle {
        property alias text: t.text
        property bool active: false
        signal clicked()
        width: t.implicitWidth + 18
        height: 24
        radius: 12
        color: active ? "#66ffffff" : "#22ffffff"
        T { id: t; anchors.centerIn: parent }
        MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
    }
    component Toggle: Chip {
        property string key
        active: Config.s[key]
        onClicked: Config.s[key] = !Config.s[key]
    }
    component Slide: Item {
        id: sl
        property string title
        property string key
        property real from
        property real to
        property real step: 1
        width: 266
        height: 32
        T { text: sl.title }
        T { anchors.right: parent.right; text: Math.round(Config.s[sl.key] * 100) / 100 }
        Rectangle {
            y: 21
            width: parent.width
            height: 5
            radius: 3
            color: "#44ffffff"
            Rectangle { width: parent.width * (Config.s[sl.key] - sl.from) / (sl.to - sl.from); height: 5; radius: 3; color: "#ffffff" }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                function set(x) {
                    const k = Math.max(0, Math.min(1, (x - 8) / parent.width))
                    Config.s[sl.key] = Math.round((sl.from + k * (sl.to - sl.from)) / sl.step) * sl.step
                }
                onPressed: mouse => set(mouse.x)
                onPositionChanged: mouse => set(mouse.x)
            }
        }
    }
    component Swatches: Row {
        id: sw
        property string key
        property var colors: []
        spacing: 8
        Repeater {
            model: sw.colors
            Rectangle {
                required property string modelData
                width: 24
                height: 24
                radius: 12
                color: modelData
                border.color: "#ffffff"
                border.width: Config.s[sw.key] === modelData ? 3 : 1
                MouseArea { anchors.fill: parent; onClicked: { Config.s.autoColor = false; Config.s[sw.key] = parent.modelData; Config.s[sw.key + "2"] = parent.modelData } }
            }
        }
    }

    function theme(base, alpha, border, glow) {
        Config.s.autoColor = false
        Config.s.base = base
        Config.s.alpha = alpha
        Config.s.border = border
        Config.s.glow = glow
        Config.s.base2 = base
        Config.s.border2 = border
    }

    MouseArea { anchors.fill: parent }

    // заголовок раздела с пояснением
    component Head: Column {
        property string title
        property string hint
        width: 266
        spacing: 2
        T { text: parent.title; font.pixelSize: 15; font.bold: true }
        T { text: parent.hint; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 10; opacity: 0.75 }
    }
    component Page: Column {
        width: 266
        spacing: 10
    }

    // список разделов слева
    Column {
        id: menu
        x: 12
        y: 12
        spacing: 6
        Repeater {
            model: ["Цвета", "Обводка", "Панель", "Виджеты", "Островок", "Обновления", "Время"]
            Chip {
                required property string modelData
                required property int index
                width: 118
                height: 30
                text: modelData
                active: panel.tab === index
                onClicked: panel.tab = index
            }
        }
    }

    Item {
        id: body
        x: 142
        y: 12
        width: 266
        implicitHeight: [pageColors, pageOutline, pageBar, pageWidgets, pageIsland, pageUpdate, pageTime][panel.tab].implicitHeight

        Page {
            id: pageColors
            visible: panel.tab === 0
            Head { title: "Цвета"; hint: "Бар, островок, меню и уведомления" }
            Toggle { text: "Брать из обоев"; key: "autoColor" }
            T { text: "Готовые темы" }
            Row {
                spacing: 6
                Chip { text: "Стекло"; onClicked: panel.theme("#000000", 0.53, "#ffffff", false) }
                Chip { text: "Неон"; onClicked: panel.theme("#000000", 0.7, "#00e5ff", true) }
                Chip { text: "Тёмная"; onClicked: panel.theme("#11111b", 0.95, "#45475a", false) }
            }
            T { text: "Свой цвет фона" }
            Swatches { key: "base"; colors: ["#000000", "#11111b", "#0f2a43", "#2a1030", "#10261a"] }
            Slide { title: "Непрозрачность фона"; key: "alpha"; from: 0.1; to: 1; step: 0.01 }
        }

        Page {
            id: pageOutline
            visible: panel.tab === 1
            Head { title: "Обводка"; hint: "Линия вокруг пилюль и меню" }
            T { text: "Свой цвет обводки" }
            Swatches { key: "border"; colors: ["#ffffff", "#00e5ff", "#ff3df5", "#7cff6b", "#ffb347", "#45475a"] }
            Slide { title: "Толщина (0 = без обводки)"; key: "borderWidth"; from: 0; to: 4; step: 0.5 }
            Toggle { text: "Неоновое свечение"; key: "glow" }
        }

        Page {
            id: pageBar
            visible: panel.tab === 2
            Head { title: "Панель"; hint: "Размер и положение верхней панели" }
            Slide { title: "Высота пилюль"; key: "barHeight"; from: 28; to: 52 }
            Slide { title: "Отступ от верха экрана"; key: "barTop"; from: 0; to: 20 }
            Slide { title: "Отступ от краёв"; key: "barSide"; from: 0; to: 80 }
        }

        Page {
            id: pageWidgets
            visible: panel.tab === 3
            Head { title: "Виджеты"; hint: "Подсвеченные показываются, нажми, чтобы скрыть" }
            T { text: "В панели" }
            Flow {
                width: 266
                spacing: 6
                Toggle { text: "Cava"; key: "cava" }
                Toggle { text: "Плеер"; key: "player" }
                Toggle { text: "Рабочие столы"; key: "workspaces" }
                Toggle { text: "Трей"; key: "tray" }
                Toggle { text: "Wi-Fi"; key: "network" }
                Toggle { text: "Звук"; key: "volume" }
                Toggle { text: "Температура"; key: "temp" }
                Toggle { text: "Часы"; key: "clock" }
            }
            T { text: "В островке" }
            Flow {
                width: 266
                spacing: 6
                Toggle { text: "Время"; key: "islandTime" }
                Toggle { text: "Погода"; key: "islandWeather" }
                Toggle { text: "Текст песни"; key: "islandLyrics" }
            }
        }

        Page {
            id: pageTime
            visible: panel.tab === 6
            Head { title: "Экранное время"; hint: "Сегодня: " + Tracker.nice(Tracker.total(Tracker.today)) }
            Repeater {
                model: Object.entries(Tracker.today).sort((a, b) => b[1] - a[1]).slice(0, 6)
                Item {
                    required property var modelData
                    width: 266; height: 24
                    T { text: parent.modelData[0].split(".").pop(); width: 170; elide: Text.ElideRight }
                    T { anchors.right: parent.right; text: Tracker.nice(parent.modelData[1]) }
                    Rectangle { y: 18; height: 4; radius: 2; color: Config.s.border; width: 266 * parent.modelData[1] / Math.max(1, Tracker.total(Tracker.today)) }
                }
            }
            T { text: "За неделю" }
            Repeater {
                model: 7
                T {
                    required property int index
                    visible: Tracker.days[Tracker.key(index)] !== undefined
                    text: (index === 0 ? "сегодня" : Tracker.key(index).slice(5)) + "   " + Tracker.nice(Tracker.total(Tracker.days[Tracker.key(index)]))
                }
            }
        }

        Page {
            id: pageUpdate
            visible: panel.tab === 5
            onVisibleChanged: if (visible) Updater.check()
            Head { title: "Обновления"; hint: "Ничего не качается, пока не нажмёшь кнопку. Система спросит пароль" }
            T { text: "Доступно пакетов: " + Updater.count }
            Chip {
                text: Updater.state === "running" ? "Обновляется…" : "Обновить всё"
                onClicked: Updater.start()
            }
            T { visible: Updater.state === "error"; text: "Ошибка: ~/.cache/rice-update.log" }
            Chip {
                visible: Updater.state === "done"
                active: true
                text: "Готово. Перезагрузить"
                onClicked: Quickshell.execDetached(["systemctl", "reboot"])
            }
        }

        Page {
            id: pageIsland
            visible: panel.tab === 4
            Toggle { text: "Цвет под песню"; key: "songTint" }
            Head { title: "Островок"; hint: "Размеры пилюли и раскрытого меню. Ctrl + мышь двигает его, Ctrl + колёсико меняет масштаб" }
            Slide { title: "Ширина раскрытого меню"; key: "islandWidth"; from: 320; to: 460 }
            Slide { title: "Высота пилюли"; key: "islandHeight"; from: 28; to: 52 }
            Slide { title: "Строка песни вне панели"; key: "lyricWidth"; from: 80; to: 500 }
        }
    }
}
