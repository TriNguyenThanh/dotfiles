#!/usr/bin/env python3
"""One Linux system sample. Rates use private, atomic snapshots, never network probes."""
import argparse
import json
import math
import os
from pathlib import Path
import tempfile
import time


def nonnegative(value):
    if isinstance(value, bool):
        return False
    return (isinstance(value, int) and value >= 0) or (
        isinstance(value, float) and math.isfinite(value) and value >= 0)


class Metrics:
    def __init__(self, proc='/proc', sys='/sys', home=None, clock=time.monotonic,
                 stat=os.stat, statvfs=os.statvfs):
        self.proc, self.sys = Path(proc), Path(sys)
        self.home = os.path.abspath(home or os.path.expanduser('~'))
        self.clock, self.stat, self.statvfs = clock, stat, statvfs

    @staticmethod
    def read(path):
        try:
            return Path(path).read_text(encoding='utf-8', errors='replace')
        except OSError:
            return ''

    @staticmethod
    def exists(path):
        try:
            return path.exists()
        except OSError:
            return False

    def cpu(self):
        for line in self.read(self.proc / 'stat').splitlines():
            fields = line.split()
            if fields and fields[0] == 'cpu':
                try:
                    values = [int(x) for x in fields[1:9]]
                    if len(values) != 8 or min(values) < 0:
                        return None
                    # user/nice already include guest/guest_nice; do not add them again.
                    return [sum(values), values[3] + values[4]]
                except ValueError:
                    return None
        return None

    def cpu_info(self):
        model, cores = '', 0
        for line in self.read(self.proc / 'cpuinfo').splitlines():
            key, _, value = line.partition(':')
            if key.strip() == 'processor':
                cores += 1
            if not model and key.strip() in ('model name', 'Hardware', 'Processor'):
                model = value.strip()
        return model, cores

    def memory(self):
        fields = {}
        for line in self.read(self.proc / 'meminfo').splitlines():
            key, _, rest = line.partition(':')
            parts = rest.split()
            try:
                if len(parts) == 2 and parts[1] == 'kB' and int(parts[0]) >= 0:
                    fields[key] = int(parts[0]) * 1024
            except ValueError:
                continue
        required = ('MemTotal', 'MemAvailable', 'SwapTotal', 'SwapFree')
        if any(k not in fields for k in required) or fields['MemTotal'] <= 0:
            return None
        total, available = fields['MemTotal'], min(fields['MemTotal'], fields['MemAvailable'])
        return dict(total_bytes=total, available_bytes=available, used_bytes=total - available,
                    swap_total_bytes=fields['SwapTotal'],
                    swap_used_bytes=max(0, fields['SwapTotal'] - fields['SwapFree']))

    def network(self):
        defaults = set()
        for line in self.read(self.proc / 'net/route').splitlines()[1:]:
            fields = line.split()
            try:
                if len(fields) > 3 and fields[1] == '00000000' and int(fields[3], 16) & 1:
                    defaults.add(fields[0])
            except ValueError:
                pass
        # IPv6 default routes are relevant on IPv6-only systems too.
        for line in self.read(self.proc / 'net/ipv6_route').splitlines():
            fields = line.split()
            if len(fields) >= 10 and fields[0] == '0' * 32 and fields[1] == '00':
                defaults.add(fields[-1])
        candidates, physical = {}, set()
        for line in self.read(self.proc / 'net/dev').splitlines():
            name, sep, rest = line.partition(':')
            name = name.strip()
            if not sep or name == 'lo':
                continue
            base = self.sys / 'class/net' / name
            if self.read(base / 'operstate').strip() not in ('up', 'unknown'):
                continue
            try:
                fields = rest.split()
                rx, tx = int(fields[0]), int(fields[8])
                identity = self.read(base / 'ifindex').strip()
                if min(rx, tx) < 0 or not identity:
                    continue
                candidates[name] = [rx, tx, identity]
                if self.exists(base / 'device'):
                    physical.add(name)
            except (ValueError, IndexError):
                continue
        # Count one layer: physical links, or routed virtual links when no physical link exists.
        selected = physical or (defaults & candidates.keys())
        return {name: candidates[name] for name in sorted(selected)}

    def disk_io(self):
        result = {}
        for line in self.read(self.proc / 'diskstats').splitlines():
            fields = line.split()
            if len(fields) < 14:
                continue
            name = fields[2]
            base = self.sys / 'block' / name
            # Whole physical devices only, avoiding partitions and stacked dm/md/loop totals.
            if not self.exists(base / 'device') or self.exists(base / 'partition'):
                continue
            try:
                read_bytes, write_bytes = int(fields[5]) * 512, int(fields[9]) * 512
                if min(read_bytes, write_bytes) >= 0:
                    result[name] = [read_bytes, write_bytes, ':'.join(fields[:2])]
            except ValueError:
                pass
        return result

    def disks(self):
        local_types = {'ext2', 'ext3', 'ext4', 'btrfs', 'xfs', 'f2fs', 'zfs', 'bcachefs',
                       'vfat', 'exfat', 'ntfs', 'ntfs3', 'fuseblk', 'overlay', 'tmpfs'}
        mounts = []
        for line in self.read(self.proc / 'self/mountinfo').splitlines():
            left, sep, right = line.partition(' - ')
            fields, details = left.split(), right.split()
            if sep and len(fields) >= 5 and len(details) >= 2:
                mount = fields[4]
                for escaped, plain in (('\\040', ' '), ('\\011', '\t'), ('\\012', '\n'), ('\\134', '\\')):
                    mount = mount.replace(escaped, plain)
                mounts.append((mount, details[0], details[1]))
        result, seen = [], set()
        for path in ('/', self.home):
            matches = [(mount, kind, source) for mount, kind, source in mounts
                       if path == mount or path.startswith(mount.rstrip('/') + '/')]
            if not matches:
                continue
            mount, kind, source = max(matches, key=lambda entry: len(entry[0]))
            if kind not in local_types:
                continue
            try:
                device = self.stat(path).st_dev
                # Btrfs subvolumes can expose distinct st_dev on the same filesystem.
                identity = ('btrfs', source) if kind == 'btrfs' else ('device', device)
                if identity in seen:
                    continue
                fs = self.statvfs(path)
                total = fs.f_blocks * fs.f_frsize
                used = max(0, total - fs.f_bfree * fs.f_frsize)
                available = max(0, fs.f_bavail * fs.f_frsize)
                if total <= 0:
                    continue
                seen.add(identity)
                result.append(dict(mount=mount, total_bytes=total, used_bytes=used,
                                   available_bytes=available, used_percent=round(used / total * 100, 1)))
            except OSError:
                continue
        return result

    @staticmethod
    def rates(current, previous, elapsed):
        if not current or not isinstance(previous, dict) or elapsed is None:
            return None, None
        # Membership changes need a fresh baseline rather than a partial/falsely zero total.
        if current.keys() != previous.keys():
            return None, None
        totals = [0, 0]
        for name, values in current.items():
            old = previous[name]
            if not isinstance(old, list) or len(old) != 3 or values[2] != old[2]:
                return None, None
            for index in (0, 1):
                if not nonnegative(old[index]) or values[index] < old[index]:
                    return None, None
                totals[index] += values[index] - old[index]
        return tuple(round(value / elapsed, 2) for value in totals)

    def collect(self, previous=None, gpus=None, user_name=''):
        previous = previous if isinstance(previous, dict) else {}
        now = self.clock()
        boot = self.read(self.proc / 'sys/kernel/random/boot_id').strip()
        old_time = previous.get('time')
        elapsed = None
        if boot and boot == previous.get('boot') and nonnegative(old_time) and now > old_time:
            elapsed = now - old_time
        cpu, memory, network, disk_io = self.cpu(), self.memory(), self.network(), self.disk_io()
        cpu_percent = None
        old_cpu = previous.get('cpu')
        if cpu and elapsed is not None and isinstance(old_cpu, list) and len(old_cpu) == 2 and all(nonnegative(v) for v in old_cpu):
            total, idle = cpu[0] - old_cpu[0], cpu[1] - old_cpu[1]
            if total > 0 and 0 <= idle <= total:
                cpu_percent = round((1 - idle / total) * 100, 1)
        download, upload = self.rates(network, previous.get('network'), elapsed)
        read, write = self.rates(disk_io, previous.get('disk_io'), elapsed)
        model, cores = self.cpu_info()
        result = dict(cpu=cpu_percent, ram=round(memory['used_bytes'] / memory['total_bytes'] * 100, 1) if memory else None,
                      gpus=gpus if isinstance(gpus, list) else [], user_name=user_name,
                      cpu_model=model, cpu_cores=cores, memory=memory,
                      network=dict(available=bool(network), interfaces=sorted(network), download_bps=download, upload_bps=upload),
                      disks=self.disks(), disk_io=dict(available=bool(disk_io), devices=sorted(disk_io), read_bps=read, write_bps=write))
        state = dict(boot=boot, time=now, cpu=cpu, network=network, disk_io=disk_io)
        return result, state


def load_state(path):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return None


def save_state(path, state):
    temporary = None
    try:
        # mkstemp creates mode 0600; replace keeps that mode and avoids partial state.
        with tempfile.NamedTemporaryFile(mode='w', dir=Path(path).parent, prefix='.di-system-', delete=False) as stream:
            temporary = stream.name
            json.dump(state, stream, allow_nan=False)
        os.replace(temporary, path)
    except (OSError, ValueError):
        pass
    finally:
        if temporary:
            try:
                os.unlink(temporary)
            except OSError:
                pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    default_state = os.path.expanduser('~/.cache/dynamic-island-system-state.json')
    parser.add_argument('--state-file', default=default_state)
    parser.add_argument('--gpus', default='[]')
    parser.add_argument('--user-name', default='')
    args = parser.parse_args()
    try:
        gpus = json.loads(args.gpus)
        json.dumps(gpus, allow_nan=False)
    except ValueError:
        gpus = []
    result, state = Metrics().collect(load_state(args.state_file), gpus, args.user_name)
    save_state(args.state_file, state)
    print(json.dumps(result, allow_nan=False))


if __name__ == '__main__':
    main()
