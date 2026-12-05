// Starlane desktop + panel layout.
// Run through org.kde.PlasmaShell.evaluateScript. The installer substitutes
// the @@...@@ placeholders before running it.
const SENSOR_GPU  = '@@GPU@@';
const SENSOR_DISK = '@@DISK@@';
const SENSOR_FANS = '@@FANS@@';
const REBUILD_PANELS = @@REBUILD@@;

function configureTelemetry(w) {
    w.currentConfigGroup = ['General'];
    w.writeConfig('GpuSensor', SENSOR_GPU);
    w.writeConfig('DiskTempSensor', SENSOR_DISK);
    w.writeConfig('FanSensors', SENSOR_FANS);
}

// ---------------------------------------------------------------- wallpaper
// side-by-side monitors are treated as one panorama
let leftMost = 1e9, rightMost = -1e9, unitW = 0;
for (const d of desktops()) {
    if (d.screen < 0) continue;
    const g = screenGeometry(d.screen);
    leftMost = Math.min(leftMost, g.x); rightMost = Math.max(rightMost, g.x + g.width); unitW = Math.max(unitW, g.width);
}
const span = unitW > 0 ? Math.max(1, Math.round((rightMost - leftMost) / unitW)) : 1;

for (const d of desktops()) {
    const g = d.screen >= 0 ? screenGeometry(d.screen) : null;
    d.wallpaperPlugin = 'com.starlane.space';
    d.currentConfigGroup = ['Wallpaper', 'com.starlane.space', 'General'];
    d.writeConfig('PauseWhenCovered', true);
    d.writeConfig('HyperJumps', true);
    d.writeConfig('Fps', 30);
    d.writeConfig('PanoramaSpan', span);
    d.writeConfig('PanoramaOffset', g ? Math.round((g.x - leftMost) / unitW) : 0);
}

// ---------------------------------------------------------------- desktop widgets
for (const d of desktops())
    for (const w of d.widgets())
        if (w.type.indexOf('com.starlane.') === 0) w.remove();

const desk0 = desktopForScreen(0);
const desk1 = screenCount > 1 ? desktopForScreen(1) : null;
if (desk0) desk0.addWidget('com.starlane.chrono', 64, 64, 540, 230);
const teleDesk = desk1 || desk0;
if (teleDesk) {
    const g = screenGeometry(teleDesk.screen);
    configureTelemetry(teleDesk.addWidget('com.starlane.telemetry', g.width - 340 - 64, 80, 340, 580));
}

// ---------------------------------------------------------------- panels
function dockSetup(p, launchers) {
    p.height = 56;
    p.floating = true;
    p.lengthMode = 'fit';
    p.alignment = 'center';
    p.hiding = 'dodgewindows';
    let tasks = p.widgets().find(w => w.type === 'org.kde.plasma.icontasks');
    if (!tasks) tasks = p.addWidget('org.kde.plasma.icontasks');
    tasks.currentConfigGroup = ['General'];
    tasks.writeConfig('showOnlyCurrentScreen', true);
    tasks.writeConfig('iconSpacing', 2);
    if (launchers !== null) tasks.writeConfig('launchers', launchers);
}

function topIslandSetup(p) {
    p.height = 36;
    p.floating = true;
    p.lengthMode = 'fit';
    p.alignment = 'center';
    p.hiding = 'none';
    for (const w of p.widgets()) {
        if (w.type === 'org.kde.plasma.kickoff') {
            w.currentConfigGroup = ['General'];
            w.writeConfig('icon', 'starlane');
        }
        if (w.type === 'org.kde.plasma.digitalclock') {
            w.currentConfigGroup = ['Appearance'];
            w.writeConfig('showDate', true);
            w.writeConfig('dateFormat', 'custom');
            w.writeConfig('customDateFormat', 'ddd  d MMM');
            w.writeConfig('dateDisplayFormat', 'BesideTime');
            w.writeConfig('autoFontAndSize', false);
            w.writeConfig('fontFamily', 'Rajdhani');
            w.writeConfig('fontWeight', 600);
            w.writeConfig('fontSize', 13);
        }
        if (w.type === 'com.starlane.telemetry') configureTelemetry(w);
    }
}

if (REBUILD_PANELS) {
    // keep the user's pinned apps from whatever task manager existed
    let launchers = [];
    for (const p of panels()) {
        for (const w of p.widgets()) {
            if (w.type === 'org.kde.plasma.icontasks' || w.type === 'org.kde.plasma.taskmanager') {
                w.currentConfigGroup = ['General'];
                let l = w.readConfig('launchers', []);
                if (typeof l === 'string') l = l.split(',');
                l = Array.from(l).map(String).filter(x => x.length > 0);
                if (l.length > launchers.length) launchers = l;
            }
        }
    }
    if (!launchers.length)
        launchers = ['applications:systemsettings.desktop', 'preferred://filemanager', 'preferred://browser',
                     'applications:org.kde.konsole.desktop'];
    for (const p of panels()) p.remove();

    // top command island on the primary screen
    const top = new Panel;
    top.screen = 0;
    top.location = 'top';
    for (const t of ['org.kde.plasma.kickoff', 'org.kde.plasma.pager', 'org.kde.plasma.marginsseparator',
                     'org.kde.plasma.digitalclock', 'org.kde.plasma.marginsseparator',
                     'com.starlane.telemetry', 'com.starlane.control',
                     'org.kde.plasma.systemtray', 'org.kde.plasma.showdesktop'])
        top.addWidget(t);
    topIslandSetup(top);

    // a dock on every screen
    for (let sc = 0; sc < screenCount; ++sc) {
        const dock = new Panel;
        dock.screen = sc;
        dock.location = 'bottom';
        dockSetup(dock, sc === 0 ? launchers : []);
    }
} else {
    // just restyle the panels that are already there (and add the Starlane buttons)
    for (const p of panels()) {
        if (p.location === 'top') {
            p.currentConfigGroup = ['General'];
            let order = String(p.readConfig('AppletOrder', '')).split(';').filter(x => x !== '').map(Number);
            if (!order.length) order = p.widgetIds.slice();
            const tray = p.widgets().find(w => w.type === 'org.kde.plasma.systemtray');
            for (const t of ['com.starlane.telemetry', 'com.starlane.control']) {
                if (p.widgets().some(w => w.type === t)) continue;
                const w = p.addWidget(t);
                order = order.filter(id => id !== w.id);
                const at = tray ? order.indexOf(tray.id) : -1;
                order.splice(at < 0 ? order.length : at, 0, w.id);
            }
            p.currentConfigGroup = ['General'];
            p.writeConfig('AppletOrder', order.join(';'));
            topIslandSetup(p);
        }
        else if (p.location === 'bottom') dockSetup(p, null);
    }
}
