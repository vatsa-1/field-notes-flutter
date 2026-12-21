"""Summarize measured LCOV line coverage; no external Python packages needed."""
from pathlib import Path

report = Path(__file__).resolve().parent.parent / 'coverage' / 'lcov.info'
if not report.exists():
    raise SystemExit('Run flutter test --coverage first.')
groups = {}
source = ''
for line in report.read_text().splitlines():
    if line.startswith('SF:'):
        source = line[3:].replace('\\', '/')
    elif line.startswith('DA:'):
        _, hits, *_ = line[3:].split(',')
        group = next((part for part in ('domain', 'application', 'data', 'presentation')
                      if f'/{part}/' in source), 'app/core')
        hit, total = groups.get(group, (0, 0))
        groups[group] = (hit + (int(hits) > 0), total + 1)
for group, (hit, total) in sorted(groups.items()):
    print(f'{group:14} {hit:4}/{total:<4} lines  {100 * hit / total:.1f}%')
print('Coverage measures executed lines, not correctness. See docs/testing.md.')
