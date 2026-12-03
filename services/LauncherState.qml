pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property string pendingAction: ""
    signal requested()
}
