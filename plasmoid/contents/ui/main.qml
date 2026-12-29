import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "./lib/kz/toxesfoxes/masksetter"

PlasmoidItem {
    id: root
    readonly property bool editMode: Plasmoid.containment.corona?.editMode ?? false
    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    MaskSetter { id: ms }

    fullRepresentation: Item {
        Layout.preferredWidth: root.editMode ? Kirigami.Units.iconSizes.small : 0
        Layout.preferredHeight: root.editMode ? Kirigami.Units.iconSizes.small : 0
        Kirigami.Icon {
            anchors.fill: parent
            source: "input-mouse"
            visible: root.editMode
        }
    }

    Timer {
        interval: 500
        running: root.inPanel
        repeat: true
        onTriggered: update()
    }

    onEditModeChanged: update()
    Component.onCompleted: if (root.inPanel) update()

    function topItem() {
        let top = root;
        while (top.parent) top = top.parent;
        return top;
    }

    function update() {
        if (!root.inPanel) return;
        let top = topItem();
        ms.target = top;
        ms.rects = root.editMode ? [] : ms.computeMask(top);
        ms.apply();
    }
}
