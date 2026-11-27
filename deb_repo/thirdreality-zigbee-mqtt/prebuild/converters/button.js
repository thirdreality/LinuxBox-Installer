const {} = require('zigbee-herdsman-converters/lib/modernExtend');
const fz = require('zigbee-herdsman-converters/converters/fromZigbee');
const tz = require('zigbee-herdsman-converters/converters/toZigbee');
const exposes = require('zigbee-herdsman-converters/lib/exposes');
const reporting = require('zigbee-herdsman-converters/lib/reporting');
const utils = require('zigbee-herdsman-converters/lib/utils');
const globalStore = require('zigbee-herdsman-converters/lib/store');
const e = exposes.presets;
const ea = exposes.access;
const {deviceAddCustomCluster} = require('zigbee-herdsman-converters/lib/modernExtend');
const m = require('zigbee-herdsman-converters/lib/modernExtend');

// zigbee-herdsman-converters 26.125.0 moved itcmdr_clicks out of
// converters/fromZigbee into devices/third_reality.js (fzLocal), so it is no
// longer reachable as fz.itcmdr_clicks. Keep a local copy here.
const fzLocal = {
    itcmdr_clicks: {
        cluster: "genMultistateInput",
        type: ["readResponse", "attributeReport"],
        convert: (model, msg, publish, options, meta) => {
            // No presentValue means no button press; otherwise the lookup below
            // would fall through to "many"
            if (msg.data.presentValue === undefined)
                return;
            const lookup = {0: "hold", 1: "single", 2: "double", 3: "triple", 4: "quadruple", 255: "release"};
            const clicks = msg.data.presentValue;
            const action = lookup[clicks] ? lookup[clicks] : "many";
            return {action};
        },
    },
};


module.exports = [{
    zigbeeModel: ["3RSB22BZ"],
    model: "3RSB22BZ",
    vendor: "Third Reality",
    description: "Smart button",
    fromZigbee: [fzLocal.itcmdr_clicks],
    ota: true,
    exposes: [e.action(["single", "double", "hold", "release"])],
    extend: [
        m.battery(),
        m.forcePowerSource({powerSource: "Battery"}),
        m.deviceAddCustomCluster("3rButtonSpecialCluster", {
            ID: 0xff01,
            manufacturerCode: 0x1233,
            attributes: {
                cancelDoubleClick: {ID: 0x0000, type: 0x20},
            },
            commands: {},
            commandsResponse: {},
        }),
        m.text({
            name: "location_describe",
            cluster: "genBasic",
            attribute: "locationDesc",
            description: "Location of equipment",
            access: "STATE_GET",
        }),
    ],
}, ];