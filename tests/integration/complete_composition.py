"""Source-free application dispatch, checked cells, query returns and durable views."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile

from integration.scalar_surfaces import build
from runner import capture
from integration.paths import ROOT, database_parent

SOURCE = ROOT / 'tests/fixtures/application-complete-composition'
STEPS = [
    ("1, STRUCT('machine', STRUCT(7), NULL), FALSE", 'machine'),
    ("2, STRUCT('site', NULL, STRUCT(9)), TRUE", None),
    ("3, STRUCT('machine', STRUCT(7), NULL), FALSE", None),
    ("2, STRUCT('site', STRUCT(7), STRUCT(9)), FALSE", None),
    ("2, STRUCT('site', NULL, STRUCT(7)), FALSE", None),
    ("2, STRUCT('site', NULL, STRUCT(9)), FALSE", 'site'),
]


def observe(fixture, prefix, tags):
    from interfaces.cli.table_console import records
    audit = fixture.console(f'SELECT id, tag FROM {prefix}_visible;')[-1]
    expected = [dict(id=str(i), tag=tag) for i, tag in enumerate(tags, 1)]
    assert sorted(records(audit), key=lambda r: r['id']) == expected, audit
    events = fixture.console(f'CONSUME * FROM {prefix}_events;')[-1]
    assert len(events['rows']) == 2 * len(tags), events
    fields = events['schema']['type']['structure']
    assert fields[4]['type'] == {'decimal': {'precision': 23, 'scale': 2}}, fields
    for index, row in enumerate(events['rows']):
        values = [cell['value'] for cell in row]
        assert values[0]['atom']['signed'] == str(1 + index // 2)
        assert values[1]['atom']['signed'] == str(1 + index % 2)
        assert values[2]['atom']['utf8'] == ('value', 'null')[index % 2], values[2]
        assert values[3]['atom']['date_days'] == '19782', values[3]
        assert values[4]['atom']['decimal'] == '900719925474099312', values[4]
        assert json.loads(values[5]['json']) == {'wide': 9007199254740993}, values[5]
        assert values[6]['atom']['interval'] == dict(months='1', days='-2', nanos='3'), values[6]
    return dict(view_schema=audit['schema'], view_rows=expected, event_schema=events['schema'], event_rows=events['rows'])


def main():
    compiler = Path(sys.argv[1]).resolve()
    runtime = Path(os.environ['TRANSIT_TEST_RUNTIME']).resolve()
    parent = ROOT / '.cache/checks/complete-composition'
    parent.mkdir(parents=True, exist_ok=True)
    dest = Path(tempfile.mkdtemp(prefix='run-', dir=parent))
    report = dict(provenance=capture.provenance(ROOT), complete=False, cases=[])
    capture.write_json(dest / 'evidence.json', report)
    with tempfile.TemporaryDirectory(prefix='transitc-journey-') as directory:
        root = Path(directory)
        shutil.copytree(SOURCE, root / 'source')
        assert build(compiler, root / 'source', root / 'artifact')['ok']
        sql = (root / 'artifact/application.sql').read_text()
    independent = (SOURCE / 'expected.sql').read_text()
    (dest / 'generated.sql').write_text(sql)
    (dest / 'independent.sql').write_text(independent)
    with compiler.open('rb') as compiler_file, runtime.open('rb') as runtime_file:
        binaries = {name: hashlib.file_digest(stream, 'sha256').hexdigest()
                    for name, stream in [('compiler', compiler_file), ('runtime', runtime_file)]}
    report['sha256'] = {
        **binaries,
        'generated_sql': hashlib.sha256(sql.encode()).hexdigest(),
        'independent_sql': hashlib.sha256(independent.encode()).hexdigest(),
    }
    capture.write_json(dest / 'evidence.json', report)
    sys.path.insert(0, str(Path(os.environ['TRANSIT_TEST_SOURCE']) / 'tests'))
    from harness import phases
    recorder = phases.Recorder(ROOT)
    phases.recorder = lambda: recorder
    from interfaces.installation.server import Fixture
    from interfaces.installation.server_managed_tables import await_head, program_control
    from interfaces.cli.migrate_lifecycle import disable_sql_credential
    results = []
    for statements, prefixes in [(sql, ['alpha', 'beta']), (independent, ['oracle'])]:
        fixture = Fixture(runtime, parent=database_parent(os.environ.get('TMPDIR', '/var/tmp')))
        fixture.use_private_runtime()
        passed = False
        try:
            fixture.start()
            fixture.ready()
            fixture.console(statements)
            for prefix in prefixes:
                observe(fixture, prefix, [])
            for prefix in prefixes:
                program_control(fixture, f'ACTIVATE DATAFLOW {prefix}_route')
                baseline = await_head(fixture, prefix + '_route', lambda h: h['control']['state'] == 'active')
                original = baseline['observation']['head']
                assert (original['completed'], original['refused']) == (0, 0), original
                tags = []
                for index, (request, tag) in enumerate(STEPS, 1):
                    report['current'] = dict(instance=prefix, request=index, stage='enqueue')
                    capture.write_json(dest / 'evidence.json', report)
                    fixture.console(f'ENQUEUE INTO {prefix}_jobs VALUES ({request});')
                    report['current']['stage'] = 'observe'
                    capture.write_json(dest / 'evidence.json', report)
                    snapshot = await_head(fixture, prefix + '_route',
                                          lambda h: h['completed'] + h['refused'] >= index,
                                          poll_seconds=2)
                    head = snapshot['observation']['head']
                    if tag:
                        tags.append(tag)
                    report['current'].update(completed=head['completed'], refused=head['refused'])
                    capture.write_json(dest / 'evidence.json', report)
                    assert (head['completed'], head['refused']) == (len(tags), index - len(tags)), report['current']
                    result = observe(fixture, prefix, tags)
                    report['cases'].append(report.pop('current'))
                    capture.write_json(dest / 'evidence.json', report)
                results.append(result)
                program_control(fixture, f'SUSPEND DATAFLOW {prefix}_route')
                await_head(fixture, prefix + '_route', lambda h: h['pending'] is None)
            fixture.stop(kill=True)
            fixture.start()
            fixture.ready()
            for prefix in prefixes:
                assert observe(fixture, prefix, ['machine', 'site']) == results[0]
            disable_sql_credential(fixture.root, fixture.config['ports'], installation=fixture.installation)
            fixture.console(f'SELECT id FROM {prefixes[0]}_visible;', expected=1)
            fixture.console(f"ENQUEUE INTO {prefixes[-1]}_jobs VALUES (3, STRUCT('site', NULL, STRUCT(9)), FALSE);", expected=1)
            passed = True
        finally:
            fixture.cleanup()
            if passed:
                shutil.rmtree(fixture.root)
            else:
                print(f'Failed complete composition installation retained at {fixture.root}', file=sys.stderr)
    assert results[0] == results[1] == results[2]
    capture.write_json(dest / 'rows.json', results[0])
    report.update(complete=True, restart=True, revoked=True, source_removed=True)
    capture.write_json(dest / 'evidence.json', report)
    print(f'PASS complete composition, source instances and independent SQL. Evidence {dest}')


if __name__ == '__main__':
    main()
