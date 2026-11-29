"""Execute generated and independent SQL against Transit's five-state test source."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from integration.scalar_surfaces import build
from runner import capture
from runner.paths import ROOT


def main():
    compiler = Path(sys.argv[1]).resolve()
    native = Path(os.environ['TRANSIT_TEST_SOURCE']).resolve()
    parent = ROOT / '.cache/checks/cell-states'
    parent.mkdir(parents=True, exist_ok=True)
    dest = Path(tempfile.mkdtemp(prefix='run-', dir=parent))
    with tempfile.TemporaryDirectory() as directory:
        source = Path(directory) / 'source'
        shutil.copytree(ROOT / 'tests/fixtures/application-cell-states', source)
        assert build(compiler, source, dest / 'artifact')['ok']
    inputs = [native / 'tests/fixtures/application-programs/captured-states.sql',
              dest / 'artifact/application.sql']
    report = dict(complete=False, provenance=capture.provenance(ROOT),
                  compiler=capture.identity(compiler), inputs=[])
    cache = ROOT / '.cache/zig/native-cell-source'
    env = os.environ.copy()
    package_args = []
    if packages := env.get('TRANSIT_TEST_ZIG_PACKAGES'):
        # A compiler-local package directory would override Zig's --system path.
        env.pop('ZIG_LOCAL_PKG_DIR', None)
        package_args = ['--system', packages]
    for sql in inputs:
        case = dict(sql=capture.identity(sql), passed=False)
        report['inputs'].append(case)
        capture.write_json(dest / 'evidence.json', report)
        subprocess.run(['zig', 'build', '--build-file', str(native / 'build.zig'),
                        '--cache-dir', str(cache), *package_args, 'test-application-cell-source',
                        '-Doptimize=ReleaseSafe', '--', str(sql)], env=env, check=True)
        case['passed'] = True
    report['complete'] = True
    capture.write_json(dest / 'evidence.json', report)
    print(f'PASS generated and independent five-state programs. Evidence {dest}')


if __name__ == '__main__':
    main()
