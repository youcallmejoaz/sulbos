import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: root
    twinFormLayouts: parentLayout
    property alias formLayout: root
    property alias cfg_PlayOnBattery: battery.checked
    property alias cfg_PauseWhenCovered: covered.checked

    QQC2.CheckBox {
        id: battery
        Kirigami.FormData.label: i18n("Motion:")
        text: i18n("Also play on battery (uses more power)")
    }
    QQC2.CheckBox {
        id: covered
        text: i18n("Pause while a window fills the screen")
    }
}
