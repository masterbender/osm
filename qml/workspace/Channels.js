.pragma library

/**
 * Display name for an input channel index.
 *
 * names: channel names reported by the device (DeviceModel.channelNames), or null when the
 *        device isn't available. The index right after the last channel is the generator loop.
 * Plain numeric names ("3") become "In 3"; real names from the driver are kept.
 */
function label(names, index) {
    if (!names || names.length === 0) {
        return "In " + (index + 1);
    }
    if (index === names.length) {
        return "Loop";
    }
    if (index > names.length) {
        return "In " + (index + 1);
    }
    var name = names[index];
    return !name || /^\d+$/.test(name) ? "In " + (index + 1) : name;
}

/// True when the device is known and doesn't have this channel (and it isn't Loop).
function missing(names, index) {
    return !!names && names.length > 0 && index > names.length;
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
