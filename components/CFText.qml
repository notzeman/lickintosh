import Quickshell
import QtQuick
import qs.services

Text {
    id: uitext
    property bool gray: false
    renderType: Text.NativeRendering
    renderTypeQuality: Text.VeryHighRenderTypeQuality
    font.family: "SF Pro Display"
    color: Theme.ink(uitext, gray)
    Behavior on color { ColorAnimation { duration: 300 } }

    // Native (hinted bitmap) glyphs blur when an ancestor is scaled, e.g. the
    // Control Center grid (objectName "scaledUi"). Distance-field text stays
    // sharp at any scale, so switch to it there.
    Component.onCompleted: {
        for (var p = uitext.parent; p; p = p.parent) {
            if (p.objectName === "scaledUi") { uitext.renderType = Text.CurveRendering; break }
        }
    }
}
