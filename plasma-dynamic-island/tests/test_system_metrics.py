"""Deterministic Linux metrics tests; never touch the user's collector cache."""
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import unittest

HELPER = Path(__file__).resolve().parents[1] / 'scripts/di-system-metrics.py'
SPEC = importlib.util.spec_from_file_location('system_metrics', HELPER)
metrics = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(metrics)


class MetricsTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.proc, self.sys = self.root / 'proc', self.root / 'sys'
        self.now = 10.0
        self.devices = {'/': 1, '/home/test': 1}
        self.fs = SimpleNamespace(f_blocks=100, f_frsize=1024, f_bfree=40, f_bavail=30)
        self.metric = metrics.Metrics(self.proc, self.sys, '/home/test', clock=lambda: self.now,
                                      stat=lambda p: SimpleNamespace(st_dev=self.devices[p]),
                                      statvfs=lambda p: self.fs)
        self.put('proc/sys/kernel/random/boot_id', 'boot-one')
        self.put('proc/stat', 'cpu 100 20 30 400 10 5 5 0 20 10\n')
        self.put('proc/cpuinfo', 'processor : 0\nmodel name : Test CPU\nprocessor : 1\n')
        self.put('proc/meminfo', 'MemTotal: 1000 kB\nMemAvailable: 400 kB\nSwapTotal: 100 kB\nSwapFree: 70 kB\n')
        self.put('proc/self/mountinfo', '1 0 8:0 / / rw - ext4 /dev/sda rw\n')
        self.interface('eth0', 1000, 2000)
        self.disk('sda', 10, 20)

    def put(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def interface(self, name, rx, tx, physical=True, index='1', state='up'):
        self.put(f'sys/class/net/{name}/operstate', state)
        self.put(f'sys/class/net/{name}/ifindex', index)
        if physical:
            (self.sys / 'class/net' / name / 'device').mkdir(exist_ok=True)
        existing = self.metric.read(self.proc / 'net/dev')
        lines = [line for line in existing.splitlines() if line.partition(':')[0].strip() != name]
        lines.append(f'{name}: {rx} 0 0 0 0 0 0 0 {tx} 0 0 0 0 0 0 0')
        self.put('proc/net/dev', '\n'.join(lines))

    def disk(self, name, read, write, physical=True):
        if physical:
            (self.sys / 'block' / name / 'device').mkdir(parents=True, exist_ok=True)
        existing = self.metric.read(self.proc / 'diskstats')
        lines = [line for line in existing.splitlines() if line.split()[2] != name]
        lines.append(f'8 0 {name} 0 0 {read} 0 0 0 {write} 0 0 0 0')
        self.put('proc/diskstats', '\n'.join(lines))

    def test_first_sample_and_memory_and_identity(self):
        result, state = self.metric.collect(gpus=[{'name': 'GPU', 'util': 2}], user_name='A "quoted" name')
        self.assertIsNone(result['cpu'])
        self.assertIsNone(result['network']['download_bps'])
        self.assertIsNone(result['disk_io']['read_bps'])
        self.assertEqual(result['ram'], 60)
        self.assertEqual(result['memory'], dict(total_bytes=1024000, available_bytes=409600,
                         used_bytes=614400, swap_total_bytes=102400, swap_used_bytes=30720))
        self.assertEqual(result['cpu_model'], 'Test CPU')
        self.assertEqual(result['cpu_cores'], 2)
        self.assertEqual(result['gpus'][0]['util'], 2)
        self.assertEqual(result['user_name'], 'A "quoted" name')
        self.assertEqual(state['cpu'], [570, 410])

    def test_cpu_guest_accounting_and_rates_actual_elapsed(self):
        _, previous = self.metric.collect()
        self.now += 2.5
        self.put('proc/stat', 'cpu 120 20 40 460 20 5 5 0 999 999\n')
        self.interface('eth0', 1500, 2250)
        self.disk('sda', 15, 30)
        result, _ = self.metric.collect(previous)
        self.assertEqual(result['cpu'], 30)
        self.assertEqual(result['network']['download_bps'], 200)
        self.assertEqual(result['network']['upload_bps'], 100)
        self.assertEqual(result['disk_io']['read_bps'], 1024)
        self.assertEqual(result['disk_io']['write_bps'], 2048)

    def test_cpu_and_counter_resets_need_fresh_baseline(self):
        _, previous = self.metric.collect()
        self.now += 1
        self.put('proc/stat', 'cpu 1 1 1 1 1 1 1 1\n')
        self.interface('eth0', 1, 1)
        self.disk('sda', 1, 1)
        result, state = self.metric.collect(previous)
        self.assertIsNone(result['cpu'])
        self.assertIsNone(result['network']['download_bps'])
        self.assertIsNone(result['disk_io']['read_bps'])
        self.now += 1
        result, _ = self.metric.collect(state)
        self.assertEqual(result['network']['download_bps'], 0)

    def test_boot_or_monotonic_reset(self):
        _, previous = self.metric.collect()
        for timestamp, boot in ((11, 'boot-two'), (9, 'boot-one'), (10, 'boot-one')):
            with self.subTest(timestamp=timestamp, boot=boot):
                self.now = timestamp
                self.put('proc/sys/kernel/random/boot_id', boot)
                result, _ = self.metric.collect(previous)
                self.assertIsNone(result['cpu'])
                self.assertIsNone(result['network']['download_bps'])

    def test_hotplug_and_replaced_interface(self):
        _, previous = self.metric.collect()
        self.now += 1
        self.interface('eth1', 999999, 999999, index='2')
        result, added = self.metric.collect(previous)
        self.assertEqual(result['network']['interfaces'], ['eth0', 'eth1'])
        self.assertIsNone(result['network']['download_bps'])
        self.put('sys/class/net/eth1/operstate', 'down')
        self.now += 1
        result, removed = self.metric.collect(added)
        self.assertIsNone(result['network']['download_bps'])
        self.now += 1
        self.interface('eth0', 2000, 3000, index='99')
        result, _ = self.metric.collect(removed)
        self.assertIsNone(result['network']['download_bps'])

    def test_network_avoids_virtual_double_count(self):
        self.interface('lo', 9000, 9000)
        self.interface('docker0', 9000, 9000, physical=False)
        self.interface('tun0', 9000, 9000, physical=False)
        self.put('proc/net/route', 'Iface Destination Gateway Flags\ntun0 00000000 0 0001\n')
        self.assertEqual(list(self.metric.network()), ['eth0'])
        self.put('sys/class/net/eth0/operstate', 'down')
        self.assertEqual(list(self.metric.network()), ['tun0'])
        self.put('proc/net/route', '')
        self.put('proc/net/ipv6_route', '0' * 32 + ' 00 ' + '0' * 32 + ' 00 ' + '0' * 32 + ' 0 0 0 1 tun0\n')
        self.assertEqual(list(self.metric.network()), ['tun0'])

    def test_disk_excludes_partition_and_stacked_devices(self):
        self.disk('sda1', 100, 100)
        self.put('sys/block/sda1/partition', '1')
        for name in ('loop0', 'dm-0', 'md0'):
            self.disk(name, 100, 100, physical=False)
        self.assertEqual(self.metric.disk_io(), {'sda': [5120, 10240, '8:0']})

    def test_disk_capacity_dedup_and_separate_home(self):
        disks = self.metric.disks()
        self.assertEqual(len(disks), 1)
        self.assertEqual(disks[0], dict(mount='/', total_bytes=102400, used_bytes=61440,
                                       available_bytes=30720, used_percent=60))
        self.put('proc/self/mountinfo', '1 0 8:0 / / rw - ext4 /dev/sda rw\n2 1 8:1 / /home rw - xfs /dev/sdb rw\n')
        self.devices['/home/test'] = 2
        self.assertEqual([d['mount'] for d in self.metric.disks()], ['/', '/home'])

    def test_btrfs_subvolumes_share_capacity(self):
        self.put('proc/self/mountinfo', '1 0 0:1 /@ / rw - btrfs /dev/sda rw\n2 1 0:2 /@home /home rw - btrfs /dev/sda rw\n')
        self.devices['/home/test'] = 2
        self.assertEqual(len(self.metric.disks()), 1)

    def test_sysfs_permission_errors(self):
        with patch.object(Path, 'exists', side_effect=PermissionError('denied')):
            self.assertEqual(self.metric.network(), {})
            self.assertEqual(self.metric.disk_io(), {})

    def test_network_home_never_stat_calls_remote_path(self):
        self.put('proc/self/mountinfo', '1 0 8:0 / / rw - ext4 /dev/sda rw\n2 1 0:1 / /home rw - nfs server:/home rw\n')
        self.metric.stat = lambda path: SimpleNamespace(st_dev=1) if path == '/' else self.fail('remote stat')
        self.assertEqual(len(self.metric.disks()), 1)

    def test_missing_data_degrades(self):
        metric = metrics.Metrics(self.root / 'missing', self.root / 'missing', clock=lambda: 1)
        result, _ = metric.collect()
        self.assertIsNone(result['cpu'])
        self.assertIsNone(result['ram'])
        self.assertIsNone(result['memory'])
        self.assertEqual(result['network'], dict(available=False, interfaces=[], download_bps=None, upload_bps=None))
        self.assertEqual(result['disk_io'], dict(available=False, devices=[], read_bps=None, write_bps=None))
        self.assertEqual(result['disks'], [])

    def test_bad_proc_and_state_do_not_raise(self):
        self.put('proc/stat', 'cpu invalid\n')
        self.put('proc/meminfo', 'MemTotal: nope kB\n')
        self.put('proc/net/dev', 'eth0: invalid\n')
        self.put('proc/diskstats', '8 0 sda 0 0 bad 0 0 0 bad 0 0 0 0')
        for previous in (None, [], {'boot': 'boot-one', 'time': 0, 'cpu': ['bad', 1], 'network': {'eth0': None}},
                         {'boot': 'boot-one', 'time': float('nan')}):
            result, _ = self.metric.collect(previous)
            self.assertIsNone(result['cpu'])
            self.assertIsNone(result['memory'])
        self.assertEqual(metrics.Metrics.rates({'a': [1, 2, '1']}, {'a': ['bad', 2, '1']}, 1), (None, None))

    def test_permission_errors(self):
        def denied(path):
            raise PermissionError(path)
        self.metric.stat = denied
        self.assertEqual(self.metric.disks(), [])
        state_path = self.root / 'nonexistent/state.json'
        metrics.save_state(state_path, {'ok': 1})
        self.assertIsNone(metrics.load_state(state_path))

    def test_atomic_private_state_and_invalid_json(self):
        path = self.root / 'state.json'
        path.write_text('{bad')
        self.assertIsNone(metrics.load_state(path))
        metrics.save_state(path, {'time': 1})
        self.assertEqual(metrics.load_state(path), {'time': 1})
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        self.assertEqual(list(self.root.glob('.di-system-*')), [])

    def test_cli_real_one_shot_isolated_state(self):
        path = self.root / 'cli-state.json'
        name = 'User " $(echo unsafe)'
        completed = subprocess.run([sys.executable, str(HELPER), '--state-file', str(path),
                                   '--gpus=[NaN]', '--user-name=' + name], capture_output=True, text=True, check=True)
        result = json.loads(completed.stdout)
        self.assertEqual(result['user_name'], name)
        self.assertEqual(result['gpus'], [])
        self.assertIsNone(result['cpu'])
        self.assertEqual(set(result), {'cpu', 'ram', 'gpus', 'user_name', 'cpu_model', 'cpu_cores',
                                      'memory', 'network', 'disks', 'disk_io'})
        self.assertTrue(path.exists())


if __name__ == '__main__':
    unittest.main()
