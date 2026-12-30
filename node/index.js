const fs = require('fs');
const path = require('path');

module.exports = ctx => {
    const root = path.join(ctx.dir, 'Scripts', 'NavCopilot');
    const read = f => fs.readFileSync(path.join(root, f), 'utf8');

    // Each DCS beacons file becomes a function; the loader runs only the mission's theatre
    function beacons() {
        return fs.readdirSync(path.join(root, 'beacons')).filter(f => f.endsWith('.lua'))
            .map(f => `files["${f.slice(0, -4)}"] = function()\n${read('beacons/' + f)}\nend`).join('\n');
    }

    return {
        inject(s) {
            const on = s.moduleNavCopilot === true;
            const values = `\n-- NavCopilot\nMODULE_NAVCOPILOT = ${on}\nNAVCOPILOT_AUTO_CALLOUTS = ${!!s.navAutoCallouts}\nNAVCOPILOT_HELOS_ONLY = ${s.navHelosOnly !== false}\n`;
            if (!on) return { values };
            const setup = `NAVCOPILOT_CONFIG = (function()\n${read('config.lua')}\nend)()\n` +
                'NAVCOPILOT_CONFIG.autoCallouts = NAVCOPILOT_AUTO_CALLOUTS\nNAVCOPILOT_CONFIG.helicoptersOnly = NAVCOPILOT_HELOS_ONLY\n' +
                `local files = {}\n${beacons()}\n` + fs.readFileSync(path.join(__dirname, 'beacons-loader.lua'), 'utf8');
            return { values, luaFiles: [
                { name: 'aem-mod-navcopilot-setup.lua', content: setup },
                { name: 'aem-mod-navcopilot.lua', content: read('copilot.lua') },
                { name: 'aem-mod-navcopilot-routes.lua', content: fs.readFileSync(path.join(__dirname, 'aem-routes.lua'), 'utf8') }
            ] };
        },
        readSettings(lua) {
            const get = k => { const m = lua.match(new RegExp(`${k}\\s*=\\s*(true|false)`)); return m ? m[1] === 'true' : null; };
            return { moduleNavCopilot: get('MODULE_NAVCOPILOT'), navAutoCallouts: get('NAVCOPILOT_AUTO_CALLOUTS'), navHelosOnly: get('NAVCOPILOT_HELOS_ONLY') };
        }
    };
};
