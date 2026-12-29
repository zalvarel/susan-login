import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    width: Screen.width > 0 ? Screen.width : 1920
    height: Screen.height > 0 ? Screen.height : 1080
    color: "#0a2a52"

    // Semua ukuran memakai satuan desain 1672x941, lalu diskalakan ke layar.
    readonly property real s: Math.min(width / 1672, height / 941)
    property date now: new Date()
    property string override: ""          // "", "day", "night" (dari tombol geser)
    readonly property int dayStart: parseInt(config.DayStart) || 6
    readonly property int nightStart: parseInt(config.NightStart) || 18
    readonly property bool night: {
        if (override !== "") return override === "night"
        if (config.Mode === "day") return false
        if (config.Mode === "night") return true
        var h = now.getHours()
        return h < dayStart || h >= nightStart
    }
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    property string message: ""

    readonly property string userName: users.count > 0 && users.itemAt(userIndex)
                                       ? users.itemAt(userIndex).login : userModel.lastUser
    readonly property string sessionName: sessions.count > 0 && sessions.itemAt(sessionIndex)
                                          ? sessions.itemAt(sessionIndex).label : ""

    // Animations=false di theme.conf mematikan semua animasi (tampilan akhir tetap sama)
    readonly property bool anim: String(config.Animations).toLowerCase() !== "false"
    function play(a) { if (anim) a.restart() }
    // Pergeseran latar mengikuti mouse, maks. 12 px layar (bukan satuan desain)
    readonly property real pmax: anim ? 12 : 0

    // Durasi peralihan siang/malam, dipakai semua warna supaya serempak
    readonly property int fade: 450
    property color ink: night ? "#f2f7ff" : "#0b2b57"
    property color inkSoft: night ? "#a9c0dd" : "#4a6791"
    Behavior on ink { enabled: root.anim; ColorAnimation { duration: root.fade } }
    Behavior on inkSoft { enabled: root.anim; ColorAnimation { duration: root.fade } }

    function doLogin() {
        if (busy) return
        if (password.text === "") { message = "Password belum diisi"; root.play(shake); return }
        busy = true
        message = ""
        sddm.login(userName, password.text, sessionIndex)
    }

    FontLoader { id: clockFont; source: "fonts/BebasNeue.ttf" }
    FontLoader { id: textFont; source: "fonts/Inter-Regular.ttf" }
    FontLoader { id: boldFont; source: "fonts/Inter-Bold.ttf" }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.message = "Password salah, coba lagi"
            password.text = ""
            password.forceActiveFocus()
            root.play(shake)
        }
    }

    // ---------- Animasi pembuka (0 = belum tampil, 1 = posisi akhir) ----------
    property real introBg: anim ? 0 : 1
    property real introClock: anim ? 0 : 1
    property real introCard: anim ? 0 : 1
    property real introPower: anim ? 0 : 1
    ParallelAnimation {
        running: root.anim
        NumberAnimation { target: root; property: "introBg"; to: 1; duration: 700; easing.type: Easing.OutQuad }
        SequentialAnimation {
            PauseAnimation { duration: 150 }
            NumberAnimation { target: root; property: "introClock"; to: 1; duration: 700; easing.type: Easing.OutCubic }
        }
        SequentialAnimation {
            PauseAnimation { duration: 250 }
            NumberAnimation { target: root; property: "introCard"; to: 1; duration: 750; easing.type: Easing.OutCubic }
        }
        SequentialAnimation {
            PauseAnimation { duration: 500 }
            NumberAnimation { target: root; property: "introPower"; to: 1; duration: 650; easing.type: Easing.OutCubic }
        }
    }

    // Ikon matahari/bulan berputar masuk saat mode berganti
    onNightChanged: play(night ? moonSpin : sunSpin)

    // Membaca nama user dan sesi dari model SDDM
    Repeater { id: users; model: userModel; Item { required property string name; property string login: name } }
    Repeater { id: sessions; model: sessionModel; Item { required property string name; property string label: name } }

    // ---------- Latar ----------
    // Mouse dibaca di seluruh layar, juga saat berada di atas tombol
    HoverHandler { id: hover; enabled: root.anim }
    function lean(pos, size) { return Math.max(-1, Math.min(1, (pos / size - 0.5) * 2)) * -pmax }
    property real px: hover.hovered ? lean(hover.point.position.x, width) : 0
    property real py: hover.hovered ? lean(hover.point.position.y, height) : 0
    Behavior on px { enabled: root.anim; SmoothedAnimation { duration: 700; velocity: -1 } }
    Behavior on py { enabled: root.anim; SmoothedAnimation { duration: 700; velocity: -1 } }

    // Latar dibuat pmax lebih lebar di tiap sisi, jadi geseran ±pmax tidak pernah
    // memperlihatkan tepi, juga saat zoom di 1. Zoom pelan 1 -> 1.05 tidak pernah di bawah 1.
    Item {
        id: bg
        anchors.fill: parent
        anchors.margins: -root.pmax
        opacity: root.introBg
        transform: Translate { x: root.px; y: root.py }
        SequentialAnimation on scale {
            running: root.anim
            loops: Animation.Infinite
            NumberAnimation { from: 1; to: 1.05; duration: 30000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.05; to: 1; duration: 30000; easing.type: Easing.InOutSine }
        }
        Image { anchors.fill: parent; source: "assets/bg-day.jpg"; fillMode: Image.PreserveAspectCrop }
        Image {
            anchors.fill: parent; source: "assets/bg-night.jpg"; fillMode: Image.PreserveAspectCrop
            opacity: root.night ? 1 : 0
            Behavior on opacity { enabled: root.anim; NumberAnimation { duration: root.fade } }
        }
        // Dua lapis kabut, arah dan kecepatan berbeda supaya terasa berlapis
        FogLayer {
            source: "assets/fog-2.png"
            y: parent.height * 0.20; height: parent.height * 0.38
            period: 150000; reverse: true
            opacity: root.night ? 0.30 : 0.45
        }
        FogLayer {
            source: "assets/fog-1.png"
            y: parent.height * 0.50; height: parent.height * 0.46
            period: 95000
            opacity: root.night ? 0.40 : 0.60
        }
    }
    MouseArea { anchors.fill: parent; onClicked: password.forceActiveFocus() }

    // ---------- Jam ----------
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: card.y - height - 26 * root.s
        spacing: -30 * root.s
        opacity: root.introClock
        transform: Translate { y: (1 - root.introClock) * -24 * root.s }
        Text {
            id: clockText
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: "white"
            font.family: clockFont.name
            font.pixelSize: 156 * root.s
            // Kedip halus tiap menit berganti
            onTextChanged: if (root.introClock === 1) root.play(tick)
            NumberAnimation { id: tick; target: clockText; property: "opacity"; from: 0.35; to: 1; duration: 500; easing.type: Easing.OutQuad }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.now.toLocaleDateString(Qt.locale("id_ID"), "dddd, d MMMM")
            color: "white"
            font.family: textFont.name
            font.pixelSize: 33 * root.s
        }
    }

    // ---------- Tombol siang / malam ----------
    Rectangle {
        id: toggle
        anchors { top: parent.top; right: parent.right; topMargin: 32 * root.s; rightMargin: 32 * root.s }
        width: 134 * root.s; height: 58 * root.s; radius: height / 2
        color: root.night ? "#59102c55" : "#591a5fa8"
        border { width: 2 * root.s; color: toggle.activeFocus ? "white" : "#59b9dcff" }
        Behavior on color { enabled: root.anim; ColorAnimation { duration: root.fade } }
        Behavior on border.color { enabled: root.anim; ColorAnimation { duration: 150 } }
        opacity: root.introClock
        scale: toggleArea.pressed ? 0.95 : 1
        Behavior on scale { enabled: root.anim; NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
        activeFocusOnTab: true
        function flip() { root.override = root.night ? "day" : "night" }
        Keys.onSpacePressed: flip()
        Keys.onReturnPressed: flip()
        Rectangle {
            width: 63 * root.s; height: parent.height - 6 * root.s; radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.night ? parent.width - width - 3 * root.s : 3 * root.s
            color: root.night ? "#129bef" : "#4fc9ff"
            Behavior on x { enabled: root.anim; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on color { enabled: root.anim; ColorAnimation { duration: root.fade } }
        }
        Icon {
            id: sunIcon
            name: "sun"; size: 36; x: 17 * root.s; anchors.verticalCenter: parent.verticalCenter
            RotationAnimation { id: sunSpin; target: sunIcon; from: -120; to: 0; duration: 600; easing.type: Easing.OutBack }
        }
        Icon {
            id: moonIcon
            name: "moon"; size: 34; x: parent.width - width - 17 * root.s; anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation {
                id: moonSpin
                RotationAnimation { target: moonIcon; from: 0; to: -25; duration: 180; easing.type: Easing.OutQuad }
                RotationAnimation { target: moonIcon; to: 0; duration: 450; easing.type: Easing.OutBack; easing.overshoot: 3 }
            }
        }
        MouseArea {
            id: toggleArea
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: { toggle.flip(); password.forceActiveFocus() }
        }
    }

    // ---------- Kartu ----------
    Image {
        source: "assets/shadow.png"
        x: card.x - 60 * root.s; y: card.y - 60 * root.s
        width: card.width + 120 * root.s; height: card.height + 120 * root.s
        opacity: root.introCard
        transform: Translate { y: (1 - root.introCard) * 40 * root.s }
    }
    Item {
        id: card
        width: 960 * root.s; height: 510 * root.s
        x: (root.width - width) / 2
        y: (root.height - height) / 2 + 36 * root.s
        opacity: root.introCard
        transform: [
            Scale { origin.x: card.width / 2; origin.y: card.height / 2
                    xScale: 0.96 + 0.04 * root.introCard; yScale: 0.96 + 0.04 * root.introCard },
            Translate { y: (1 - root.introCard) * 40 * root.s }
        ]

        Rectangle {
            anchors.fill: parent; radius: 40 * root.s
            gradient: Gradient {
                GradientStop {
                    position: 0; color: root.night ? "#d9183a66" : "#ebe6f3ff"
                    Behavior on color { enabled: root.anim; ColorAnimation { duration: root.fade } }
                }
                GradientStop {
                    position: 1; color: root.night ? "#e6081a36" : "#e0c4e0fb"
                    Behavior on color { enabled: root.anim; ColorAnimation { duration: root.fade } }
                }
            }
        }
        Item {
            id: art
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: 500 * root.s
            Image { anchors.fill: parent; source: "assets/day.png"; smooth: true; mipmap: true }
            Image {
                anchors.fill: parent; source: "assets/night.png"; smooth: true; mipmap: true
                opacity: root.night ? 1 : 0
                Behavior on opacity { enabled: root.anim; NumberAnimation { duration: root.fade } }
            }

            // ---------- Ilustrasi hidup ----------
            // Koordinat dalam satuan art 500x510 (dikali u). Efek dipotong di kotak art
            // dan dijaga di luar dua sudut membulat kanan (40 satuan), jadi tidak pernah
            // keluar dari kartu. Gambar art sendiri tidak digeser.
            Item {
                id: artFx
                anchors.fill: parent
                clip: true
                visible: root.anim
                readonly property real u: width / 500

                // Siang: berhenti begitu lapisannya selesai memudar keluar
                Item {
                    id: dayFx
                    anchors.fill: parent
                    opacity: root.night ? 0 : 1
                    visible: opacity > 0
                    readonly property bool live: root.anim && visible
                    Behavior on opacity { enabled: root.anim; NumberAnimation { duration: root.fade } }

                    Glints {
                        live: dayFx.live; peak: 0.55; thick: 4
                        spots: [[130,410,24], [185,412,30], [160,432,20], [60,440,26], [110,448,22],
                                [200,440,28], [260,440,24], [300,452,18], [30,470,28], [90,478,24],
                                [158,470,18], [210,482,26], [50,500,30], [130,498,24]]
                    }
                    ArtCloud { live: dayFx.live; y: 44 * artFx.u; size: 1.0; period: 75000 }
                    ArtCloud { live: dayFx.live; y: 112 * artFx.u; size: 0.7; period: 100000; gap: 20000 }
                }

                // Malam
                Item {
                    id: nightFx
                    anchors.fill: parent
                    opacity: root.night ? 1 : 0
                    visible: opacity > 0
                    readonly property bool live: root.anim && visible
                    Behavior on opacity { enabled: root.anim; NumberAnimation { duration: root.fade } }

                    // 18 bintang di langit kosong (di luar gunung dan awan)
                    Repeater {
                        id: stars
                        model: [[28,22,9], [72,48,7], [118,16,8], [160,62,10], [205,30,7], [248,74,8],
                                [292,22,9], [40,96,8], [96,128,7], [142,104,9], [188,140,7], [230,116,8],
                                [276,132,7], [310,96,8], [60,160,7], [120,160,7], [175,10,7], [262,8,7]]
                        Image {
                            id: star
                            required property var modelData
                            readonly property real base: 0.2 + Math.random() * 0.3
                            source: "assets/fx-star.png"; smooth: true
                            width: modelData[2] * artFx.u; height: width
                            x: modelData[0] * artFx.u - width / 2; y: modelData[1] * artFx.u - height / 2
                            opacity: base
                            function twinkle() {
                                if (tw.running) return
                                up.duration = 300 + Math.random() * 700
                                down.duration = 600 + Math.random() * 1400
                                up.to = 0.75 + Math.random() * 0.25
                                tw.start()
                            }
                            SequentialAnimation {
                                id: tw
                                ParallelAnimation {
                                    NumberAnimation { id: up; target: star; property: "opacity"; easing.type: Easing.InOutSine }
                                    NumberAnimation { target: star; property: "scale"; to: 1.35; duration: up.duration; easing.type: Easing.InOutSine }
                                }
                                ParallelAnimation {
                                    NumberAnimation { id: down; target: star; property: "opacity"; to: star.base; easing.type: Easing.InOutSine }
                                    NumberAnimation { target: star; property: "scale"; to: 1; duration: down.duration; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                    Timer {   // memilih bintang acak untuk berkedip
                        running: nightFx.live; repeat: true; interval: 400
                        onTriggered: {
                            stars.itemAt(Math.floor(Math.random() * stars.count)).twinkle()
                            interval = 150 + Math.random() * 450
                        }
                    }

                    // Bintang jatuh tiap 8-15 detik, dari kanan atas ke kiri bawah
                    Item {
                        id: meteor
                        anchors.fill: parent
                        property real p: 0          // 0..1 sepanjang lintasan
                        property real sx; property real sy; property real ang; property real dist; property real len
                        readonly property real rad: ang * Math.PI / 180
                        function launch() {
                            sx = 140 + Math.random() * 150          // kepala mulai x 140-290
                            sy = 18 + Math.random() * 50            // y 18-68
                            ang = 18 + Math.random() * 12           // 18-30 derajat ke bawah
                            len = 60 + Math.random() * 25           // ekor <= 85, jadi ujung ekor <= x 375
                            var d = 120 + Math.random() * 50
                            // berhenti sebelum tepi kiri dan di atas gunung/awan (y <= 150)
                            dist = Math.min(d, (sx - 20) / Math.cos(rad), (150 - sy) / Math.sin(rad))
                            fall.duration = 900 + dist * 3
                            fall.restart()
                        }
                        Image {
                            source: "assets/fx-meteor.png"; smooth: true
                            visible: meteor.p > 0 && meteor.p < 1
                            height: 7 * artFx.u
                            width: meteor.len * artFx.u * Math.min(1, meteor.p * 3)
                            transformOrigin: Item.Left
                            rotation: -meteor.ang
                            x: (meteor.sx - meteor.p * meteor.dist * Math.cos(meteor.rad)) * artFx.u
                            y: (meteor.sy + meteor.p * meteor.dist * Math.sin(meteor.rad)) * artFx.u - height / 2
                            opacity: Math.min(1, meteor.p / 0.12, (1 - meteor.p) / 0.4)
                        }
                        NumberAnimation { id: fall; target: meteor; property: "p"; from: 0; to: 1; easing.type: Easing.OutSine }
                        Timer {
                            running: nightFx.live; repeat: true
                            interval: 8000 + Math.random() * 7000
                            onTriggered: { meteor.launch(); interval = 8000 + Math.random() * 7000 }
                        }
                    }

                    // Cahaya lentera torii berdenyut di sekitar (388, 446)
                    Image {
                        id: lantern
                        source: "assets/fx-glow.png"; smooth: true
                        width: 120 * artFx.u; height: width
                        x: 388 * artFx.u - width / 2; y: 446 * artFx.u - height / 2
                        opacity: 0.35
                        SequentialAnimation on opacity {
                            running: nightFx.live; loops: Animation.Infinite
                            NumberAnimation { to: 0.55; duration: 1700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0.30; duration: 2300; easing.type: Easing.InOutSine }
                        }
                        SequentialAnimation on scale {
                            running: nightFx.live; loops: Animation.Infinite
                            NumberAnimation { to: 1.06; duration: 1700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0.94; duration: 2300; easing.type: Easing.InOutSine }
                        }
                    }

                    Glints {
                        live: nightFx.live; peak: 0.45; thick: 3
                        spots: [[100,484,16], [135,487,14], [165,483,18], [200,485,16], [255,483,14],
                                [300,484,16], [130,494,10], [185,489,12]]
                    }
                }
            }
        }
        Rectangle {
            anchors.fill: parent; radius: 40 * root.s; color: "transparent"
            border { width: 4 * root.s; color: root.night ? "#8c7fb0ea" : "#d9ecf8ff" }
            Behavior on border.color { enabled: root.anim; ColorAnimation { duration: root.fade } }
        }

        Item {
            id: form
            width: 372 * root.s
            x: 45 * root.s; height: parent.height

            Row {
                y: 48 * root.s
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14 * root.s
                Image {
                    source: "assets/arch.png"
                    visible: status === Image.Ready
                    width: 80 * root.s; height: width
                    fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.StyledText
                    text: "<b>Arch</b> Linux"
                    color: root.ink
                    font.family: textFont.name; font.pixelSize: 34 * root.s
                }
            }
            Text {
                y: 160 * root.s
                anchors.horizontalCenter: parent.horizontalCenter
                text: config.Greeting || "Welcome back!"
                color: root.ink
                font { family: boldFont.name; bold: true; pixelSize: 43 * root.s }
            }

            Rectangle {
                id: field
                property real shift: 0
                x: shift; y: 241 * root.s
                width: parent.width; height: 65 * root.s; radius: height / 2
                color: root.night ? "#40335a88" : "#66ffffff"
                border {
                    width: 2 * root.s
                    color: password.activeFocus ? "#1ea2f1" : (root.night ? "#667fa6d2" : "#80a5c4ea")
                }
                Behavior on color { enabled: root.anim; ColorAnimation { duration: root.fade } }
                Behavior on border.color { enabled: root.anim; ColorAnimation { duration: 250 } }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: field; property: "shift"; to: -10 * root.s; duration: 50 }
                    NumberAnimation { target: field; property: "shift"; to: 10 * root.s; duration: 80 }
                    NumberAnimation { target: field; property: "shift"; to: -6 * root.s; duration: 70 }
                    NumberAnimation { target: field; property: "shift"; to: 0; duration: 60 }
                }
                Icon {
                    id: lockIcon
                    name: root.night ? "lock" : "lock-dark"; size: 30; x: 24 * root.s; anchors.verticalCenter: parent.verticalCenter
                    // Gembok berdenyut kecil tiap ketukan
                    SequentialAnimation {
                        id: lockPop
                        NumberAnimation { target: lockIcon; property: "scale"; to: 1.15; duration: 70; easing.type: Easing.OutQuad }
                        NumberAnimation { target: lockIcon; property: "scale"; to: 1; duration: 160; easing.type: Easing.OutQuad }
                    }
                }
                Text {
                    x: 68 * root.s; anchors.verticalCenter: parent.verticalCenter
                    // Memudar dan bergeser saat mulai mengetik, bukan hilang mendadak
                    opacity: password.text === "" ? 1 : 0
                    Behavior on opacity { enabled: root.anim; NumberAnimation { duration: 180 } }
                    transform: Translate {
                        x: password.text === "" ? 0 : 14 * root.s
                        Behavior on x { enabled: root.anim; NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                    }
                    text: "Password"; color: root.inkSoft
                    font { family: textFont.name; pixelSize: 22 * root.s }
                }
                TextInput {
                    id: password
                    x: 68 * root.s; width: parent.width - 136 * root.s
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true; clip: true
                    enabled: !root.busy
                    property bool shown: false
                    echoMode: shown ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "\u2022"
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    color: root.ink; selectionColor: "#1ea2f1"
                    font { family: textFont.name; pixelSize: 22 * root.s }
                    KeyNavigation.tab: loginButton
                    onAccepted: root.doLogin()
                    onTextEdited: { root.message = ""; root.play(lockPop) }
                }
                Icon {
                    id: eyeIcon
                    name: (password.shown ? "eye" : "eye-off") + (root.night ? "" : "-dark"); size: 31
                    x: parent.width - width - 24 * root.s; anchors.verticalCenter: parent.verticalCenter
                    SequentialAnimation {
                        id: eyePop
                        NumberAnimation { target: eyeIcon; property: "scale"; to: 0.75; duration: 80; easing.type: Easing.InQuad }
                        NumberAnimation { target: eyeIcon; property: "scale"; to: 1; duration: 220; easing.type: Easing.OutBack }
                    }
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -10 * root.s; cursorShape: Qt.PointingHandCursor
                        onClicked: { password.shown = !password.shown; root.play(eyePop); password.forceActiveFocus() }
                    }
                }
            }

            Rectangle {
                id: loginButton
                y: 326 * root.s
                width: parent.width; height: 65 * root.s; radius: height / 2
                activeFocusOnTab: true
                opacity: root.busy ? 0.7 : 1
                Behavior on opacity { enabled: root.anim; NumberAnimation { duration: 200 } }
                scale: loginArea.pressed ? 0.97 : (loginArea.containsMouse && !root.busy ? 1.02 : 1)
                Behavior on scale { enabled: root.anim; NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
                border { width: activeFocus ? 3 * root.s : 0; color: "white" }
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0; color: loginArea.containsMouse ? "#0a80dc" : "#0878d0"
                        Behavior on color { enabled: root.anim; ColorAnimation { duration: 150 } }
                    }
                    GradientStop {
                        position: 1; color: loginArea.containsMouse ? "#0e8ee4" : "#0b85d9"
                        Behavior on color { enabled: root.anim; ColorAnimation { duration: 150 } }
                    }
                }
                Keys.onReturnPressed: root.doLogin()
                Keys.onSpacePressed: root.doLogin()
                Text {
                    id: loginLabel
                    anchors.centerIn: parent
                    text: root.busy ? "Memeriksa..." : (config.LoginText || "Masuk")
                    color: "white"
                    font { family: boldFont.name; bold: true; pixelSize: 23 * root.s }
                    // Berdenyut selama menunggu SDDM
                    SequentialAnimation on opacity {
                        running: root.busy && root.anim
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.45; duration: 600; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutSine }
                        onRunningChanged: if (!running) loginLabel.opacity = 1
                    }
                }
                MouseArea {
                    id: loginArea
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.doLogin()
                }
            }
            Text {
                id: note
                // Teks terakhir ditahan supaya sempat memudar keluar
                readonly property string wanted: root.message !== "" ? root.message : (keyboard.capsLock ? "Caps Lock aktif" : "")
                property string held: ""
                Component.onCompleted: held = wanted
                onWantedChanged: if (wanted !== "") { held = wanted; root.play(notePop) }
                y: 408 * root.s
                anchors.horizontalCenter: parent.horizontalCenter
                text: held
                opacity: wanted !== "" ? 1 : 0
                Behavior on opacity { enabled: root.anim; NumberAnimation { duration: 200 } }
                transform: Translate { id: noteShift }
                NumberAnimation { id: notePop; target: noteShift; property: "y"; from: -8 * root.s; to: 0; duration: 300; easing.type: Easing.OutBack }
                color: root.night ? "#ffc2b8" : "#a3231a"
                Behavior on color { enabled: root.anim; ColorAnimation { duration: root.fade } }
                font { family: textFont.name; pixelSize: 19 * root.s }
            }
            // Hanya muncul kalau ada lebih dari satu user
            Text {
                y: 448 * root.s
                visible: users.count > 1
                anchors.horizontalCenter: parent.horizontalCenter
                text: "User: " + root.userName + "  (ganti)"
                color: root.inkSoft
                font { family: textFont.name; pixelSize: 18 * root.s }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -8 * root.s; cursorShape: Qt.PointingHandCursor
                    onClicked: { root.userIndex = (root.userIndex + 1) % users.count; password.text = ""; password.forceActiveFocus() }
                }
            }
        }
    }

    // ---------- Suspend / Restart / Shutdown ----------
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: card.y + card.height + 40 * root.s
        spacing: 32 * root.s
        opacity: root.introPower
        transform: Translate { y: (1 - root.introPower) * 24 * root.s }
        PowerButton { icon: "suspend"; label: "Suspend"; visible: sddm.canSuspend; onTriggered: sddm.suspend() }
        PowerButton { icon: "restart"; label: "Restart"; visible: sddm.canReboot; onTriggered: sddm.reboot() }
        PowerButton { icon: "power"; label: "Shutdown"; visible: sddm.canPowerOff; onTriggered: sddm.powerOff() }
    }

    // ---------- Sesi (hanya kalau ada lebih dari satu) ----------
    Text {
        id: sessionText
        anchors { left: parent.left; bottom: parent.bottom; margins: 32 * root.s }
        visible: sessions.count > 1
        opacity: root.introPower
        text: "Sesi: " + root.sessionName
        color: "white"
        font { family: textFont.name; pixelSize: 20 * root.s }
        onTextChanged: if (root.introPower === 1) root.play(sessionPop)
        NumberAnimation { id: sessionPop; target: sessionText; property: "opacity"; from: 0.3; to: 1; duration: 300 }
        MouseArea {
            anchors.fill: parent; anchors.margins: -10 * root.s; cursorShape: Qt.PointingHandCursor
            onClicked: { root.sessionIndex = (root.sessionIndex + 1) % sessions.count; password.forceActiveFocus() }
        }
    }

    // Kabut: dua salinan PNG yang bersambung mulus, digeser tepat satu lebar lalu
    // diulang, jadi titik ulangnya tidak terlihat. Tanpa blur saat jalan.
    component FogLayer: Item {
        id: fl
        property url source
        property int period: 90000        // ms untuk bergeser satu lebar layar
        property bool reverse: false
        width: parent.width
        Behavior on opacity { enabled: root.anim; NumberAnimation { duration: root.fade } }
        // Kalau ukuran layar berubah, ulang dari awal dengan jarak yang baru
        onWidthChanged: root.play(drift)
        Row {
            NumberAnimation on x {
                id: drift
                running: root.anim
                loops: Animation.Infinite
                from: fl.reverse ? -fl.width : 0
                to: fl.reverse ? 0 : -fl.width
                duration: fl.period
            }
            Repeater {
                model: 2
                Image { source: fl.source; width: fl.width; height: fl.height; smooth: true }
            }
        }
    }

    // Awan lembut melintas di ilustrasi siang. Bergerak dari tepi kiri art (masih pudar)
    // sampai x 460 satuan, sebelum sudut kanan, sambil memudar masuk dan keluar.
    component ArtCloud: Image {
        id: cl
        property bool live
        property real size: 1
        property int period: 80000        // ms untuk satu lintasan
        property int gap: 0               // jeda sebelum tiap lintasan
        property real t: 0
        source: "assets/fx-cloud.png"; smooth: true
        width: 130 * size * artFx.u; height: 55 * size * artFx.u
        x: -0.4 * width + t * (460 * artFx.u - 0.6 * width)
        opacity: 0.7 * Math.max(0, Math.min(1, t / 0.2, (1 - t) / 0.2))
        SequentialAnimation {
            running: cl.live; loops: Animation.Infinite
            PauseAnimation { duration: cl.gap }
            NumberAnimation { target: cl; property: "t"; from: 0; to: 1; duration: cl.period }
        }
    }

    // Kilau di permukaan danau: satu titik acak menyala lalu padam sambil bergeser sedikit
    component Glints: Item {
        id: gl
        property bool live
        property var spots: []            // [x, y, lebar] dalam satuan art
        property real peak: 0.5
        property real thick: 4
        anchors.fill: parent
        Repeater {
            id: glr
            model: gl.spots
            Image {
                id: g
                required property var modelData
                property real drift: 0
                source: "assets/fx-glint.png"; smooth: true
                width: modelData[2] * artFx.u; height: gl.thick * artFx.u
                x: (modelData[0] + drift) * artFx.u - width / 2; y: modelData[1] * artFx.u - height / 2
                opacity: 0
                function shine() { if (!shineAnim.running) shineAnim.start() }
                ParallelAnimation {
                    id: shineAnim
                    SequentialAnimation {
                        NumberAnimation { target: g; property: "opacity"; to: gl.peak; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { target: g; property: "opacity"; to: 0; duration: 1100; easing.type: Easing.InOutSine }
                    }
                    NumberAnimation { target: g; property: "drift"; from: -3; to: 4; duration: 1800 }
                }
            }
        }
        Timer {
            running: gl.live; repeat: true; interval: 500
            onTriggered: {
                glr.itemAt(Math.floor(Math.random() * glr.count)).shine()
                interval = 200 + Math.random() * 500
            }
        }
    }

    component Icon: Image {
        property string name
        property real size: 32
        source: "assets/" + name + ".png"
        width: size * root.s; height: width
        smooth: true; mipmap: true
    }

    component PowerButton: Column {
        id: pb
        property string icon
        property string label
        signal triggered()
        spacing: 6 * root.s
        width: 78 * root.s
        Rectangle {
            width: 76 * root.s; height: width; radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            activeFocusOnTab: true
            color: pbArea.containsMouse || activeFocus ? "#66ffffff" : "#26ffffff"
            border { width: 3 * root.s; color: activeFocus ? "white" : "#80b9dcff" }
            Behavior on color { enabled: root.anim; ColorAnimation { duration: 180 } }
            Behavior on border.color { enabled: root.anim; ColorAnimation { duration: 180 } }
            scale: pbArea.pressed ? 0.92 : (pbArea.containsMouse || activeFocus ? 1.08 : 1)
            Behavior on scale { enabled: root.anim; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Keys.onReturnPressed: pb.triggered()
            Keys.onSpacePressed: pb.triggered()
            Icon { name: pb.icon; size: 42; anchors.centerIn: parent }
            MouseArea {
                id: pbArea
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: pb.triggered()
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: pb.label; color: "white"
            font { family: textFont.name; pixelSize: 16 * root.s }
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
