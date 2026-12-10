.pragma library

/// Channel value for the generator loop: Meta::Measurement::LOOP_CHANNEL in C++.
var LOOP = 65535;

/**
 * Display name for an input channel.
 *
 * names: channel names reported by the device (DeviceModel.channelNames), or null when the
 *        device isn't available.
 * Plain numeric names ("3") become "In 3"; real names from the driver are kept.
 */
function label(names, index) {
    if (index === LOOP) {
        return "Loop";
    }
    if (!names || index >= names.length) {
        return "In " + (index + 1);
    }
    var name = names[index];
    return !name || /^\d+$/.test(name) ? "In " + (index + 1) : name;
}

/// True when the device is known and doesn't have this channel (Loop is never missing).
function missing(names, index) {
    return index !== LOOP && !!names && names.length > 0 && index >= names.length;
}

/// Labels for a channel dropdown: every device channel, then Loop.
function list(names) {
    var labels = [];
    for (var i = 0; i < (names ? names.length : 0); ++i) {
        labels.push(label(names, i));
    }
    labels.push("Loop");
    return labels;
}

/// Row in a list() dropdown for a stored channel, or -1 when the device doesn't have it.
/// count: number of rows (device channels + Loop).
function rowOf(count, channel) {
    if (channel === LOOP) {
        return count - 1;
    }
    return channel < count - 1 ? channel : -1;
}

/// Stored channel for a row of a list() dropdown with `count` rows.
function channelAt(count, row) {
    return row === count - 1 ? LOOP : row;
}
