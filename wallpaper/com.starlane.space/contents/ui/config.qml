import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page
    property alias cfg_Speed: speed.value
    property alias cfg_NebulaIntensity: nebula.value
    property alias cfg_StarDensity: stars.value
    property alias cfg_ShowPlanet: planet.checked
    property alias cfg_ShowStarlane: lane.checked
    property alias cfg_HyperJumps: jumps.checked
    property alias cfg_PauseWhenCovered: pause.checked
    property alias cfg_Fps: fps.value
    property alias cfg_PanoramaOffset: pOff.value
    property alias cfg_PanoramaSpan: pSpan.value

    QQC2.Slider { id: speed; Kirigami.FormData.label: "Animation speed:"; from: 0; to: 400; stepSize: 10 }
    QQC2.Slider { id: nebula; Kirigami.FormData.label: "Nebula brightness:"; from: 0; to: 200; stepSize: 5 }
    QQC2.Slider { id: stars; Kirigami.FormData.label: "Star density:"; from: 20; to: 200; stepSize: 5 }
    QQC2.CheckBox { id: planet; Kirigami.FormData.label: "Scene:"; text: "Gas giant and moon" }
    QQC2.CheckBox { id: lane; text: "Starlane traffic" }
    QQC2.CheckBox { id: jumps; text: "Hyperspace arrivals" }
    QQC2.CheckBox { id: pause; Kirigami.FormData.label: "Performance:"; text: "Pause while a window is maximised" }
    QQC2.SpinBox { id: pSpan; Kirigami.FormData.label: "Panorama width (screens):"; from: 1; to: 6 }
    QQC2.SpinBox { id: pOff; Kirigami.FormData.label: "This screen's position (0 = leftmost):"; from: 0; to: 5 }
    QQC2.SpinBox { id: fps; Kirigami.FormData.label: "Frame rate:"; from: 10; to: 120 }
}
