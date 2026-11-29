import "../../common"
import "../../services"
import "../parts"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Service of the task manager (AppPicker.qml in this folder): number formats and colours for CPU/RAM values.
// Logic only: the state stays in the core (picker), reached via picker.<name>;
// in the core this service is root.fmt, in parts picker.fmt.
QtObject {
    id: fmtSvc

    required property var picker

    function fmtMem(kb) {
        if (kb >= 1.048576e+06)
            return (kb / 1.048576e+06).toFixed(1) + " GB";

        return Math.round(kb / 1024) + " MB";
    }

    function fmtCpu(p) {
        if (p >= 10)
            return Math.round(p) + " %";

        if (p >= 0.1)
            return p.toFixed(1) + " %";

        return p > 0 ? "<0.1 %" : "0 %";
    }

    function cpuColor(p) {
        if (p > 50)
            return WalColors.color1;

        if (p > 20)
            return WalColors.color3;

        return WalColors.withAlpha(WalColors.color7, 0.5);
    }

    function cpuBarColor(p) {
        if (p > 50)
            return WalColors.withAlpha(WalColors.color1, 0.7);

        if (p > 20)
            return WalColors.withAlpha(WalColors.color3, 0.7);

        return WalColors.withAlpha(WalColors.color4, 0.55);
    }

    function memColor(kb) {
        if (kb > 3 * 1.048576e+06)
            return WalColors.color1;

        if (kb > 1.5 * 1.048576e+06)
            return WalColors.color3;

        return WalColors.withAlpha(WalColors.color7, 0.5);
    }

    function memBarColor(kb) {
        if (kb > 3 * 1.048576e+06)
            return WalColors.withAlpha(WalColors.color1, 0.7);

        if (kb > 1.5 * 1.048576e+06)
            return WalColors.withAlpha(WalColors.color3, 0.7);

        return WalColors.withAlpha(WalColors.color4, 0.55);
    }
}
