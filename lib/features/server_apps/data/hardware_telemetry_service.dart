import '../domain/hardware_metrics.dart';
import '../domain/hardware_metrics_parser.dart';
import 'remote_exec_service.dart';

/// Collects CPU, RAM, temperature and disk usage with a single `exec` call.
///
/// One round trip keeps the poll cheap and avoids interleaving several partial
/// snapshots in the UI. The script is POSIX `sh` + `awk` only, so it works on
/// minimal images without Bash.
class HardwareTelemetryService {
  HardwareTelemetryService(this.exec);

  final RemoteExecService exec;

  /// CPU is sampled twice with a 500 ms gap (GNU `sleep`); BusyBox falls back
  /// to one second, which does not change the percentage because only the
  /// counter deltas matter.
  static const _command = r'''
printf '===CPU===\n'
awk '/^cpu /{for(i=2;i<=9;i++) printf "%s ", $i; print ""}' /proc/stat 2>/dev/null
sleep 0.5 2>/dev/null || sleep 1
awk '/^cpu /{for(i=2;i<=9;i++) printf "%s ", $i; print ""}' /proc/stat 2>/dev/null
printf '===MEM===\n'
awk '/^(MemTotal|MemFree|MemAvailable|Buffers|Cached):/{print $1, $2}' /proc/meminfo 2>/dev/null
printf '===TEMP===\n'
for z in /sys/class/thermal/thermal_zone*/temp; do
  [ -r "$z" ] || continue
  t=$(cat "${z%temp}type" 2>/dev/null)
  printf '%s %s\n' "${t:-thermal}" "$(cat "$z" 2>/dev/null)"
done
for h in /sys/class/hwmon/hwmon*/temp*_input; do
  [ -r "$h" ] || continue
  l=$(cat "${h%_input}_label" 2>/dev/null)
  [ -n "$l" ] || l=$(cat "$(dirname "$h")/name" 2>/dev/null)
  printf '%s %s\n' "${l:-hwmon}" "$(cat "$h" 2>/dev/null)"
done
printf '===DISK===\n'
df -P -T -B1 -x tmpfs -x devtmpfs -x squashfs -x overlay -x efivarfs 2>/dev/null
''';

  Future<HardwareMetrics> fetch() async {
    final result = await exec.run(
      _command,
      timeout: const Duration(seconds: 12),
    );
    if (result.stdout.trim().isEmpty) return const HardwareMetrics();
    return HardwareMetricsParser.parse(result.stdout);
  }
}
