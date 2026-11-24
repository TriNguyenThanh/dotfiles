.pragma library

function number(value) {
    return typeof value === "number" && isFinite(value) && value >= 0;
}

function percent(value) {
    return number(value) && value <= 100 ? value : null;
}

function percentLabel(value) {
    return value === null ? "Unavailable" : Math.round(value) + "%";
}

function bytes(value) {
    if (!number(value)) return "Unavailable";
    var units = ["B", "KiB", "MiB", "GiB", "TiB", "PiB"];
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
        value /= 1024;
        unit++;
    }
    return (unit === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
}

function rate(value, available) {
    if (!available) return "Unavailable";
    if (value === null) return "Collecting…";
    return number(value) ? bytes(value) + "/s" : "Unavailable";
}

function object(value) {
    return value && typeof value === "object" && !Array.isArray(value) ? value : {};
}

function names(value) {
    return Array.isArray(value) ? value.filter(function(name) {
        return typeof name === "string" && name.trim().length > 0;
    }).join(", ") : "";
}

function capacity(value) {
    var item = object(value);
    if (!number(item.total_bytes) || item.total_bytes <= 0 || !number(item.used_bytes)
            || item.used_bytes > item.total_bytes) return "Unavailable";
    return bytes(item.used_bytes) + " / " + bytes(item.total_bytes);
}

function readings(value) {
    var data = object(value);
    var memory = object(data.memory);
    var network = object(data.network);
    var io = object(data.disk_io);
    var ram = percent(data.ram);
    if (capacity(memory) !== "Unavailable") ram = memory.used_bytes / memory.total_bytes * 100;
    var disks = Array.isArray(data.disks) ? data.disks.filter(function(disk) {
        return disk && typeof disk === "object" && typeof disk.mount === "string" && disk.mount.length > 0;
    }).slice(0, 2) : [];
    var gpus = Array.isArray(data.gpus) ? data.gpus.filter(function(gpu) {
        return gpu && typeof gpu === "object" && typeof gpu.name === "string" && gpu.name.length > 0;
    }).slice(0, 2) : [];
    return {
        cpu: percent(data.cpu),
        cpuCollecting: data.cpu === null,
        cpuModel: typeof data.cpu_model === "string" && data.cpu_model.trim() ? data.cpu_model : "CPU model unavailable",
        cpuCores: number(data.cpu_cores) && data.cpu_cores > 0 && Math.floor(data.cpu_cores) === data.cpu_cores ? data.cpu_cores + " logical CPUs" : "Core count unavailable",
        ram: ram,
        ramCollecting: ram === null && data.ram === null,
        memory: capacity(memory),
        swap: number(memory.swap_total_bytes) && memory.swap_total_bytes > 0
            && number(memory.swap_used_bytes) && memory.swap_used_bytes <= memory.swap_total_bytes
            ? bytes(memory.swap_used_bytes) + " / " + bytes(memory.swap_total_bytes) : "",
        interfaces: names(network.interfaces),
        download: rate(network.download_bps, network.available === true),
        upload: rate(network.upload_bps, network.available === true),
        devices: names(io.devices),
        read: rate(io.read_bps, io.available === true),
        write: rate(io.write_bps, io.available === true),
        disks: disks,
        gpus: gpus
    };
}
