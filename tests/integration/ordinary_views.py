"""Install independently authored and generated view SQL after removing source."""
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile

from integration.scalar_surfaces import build
from runner import capture

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'tests/fixtures/application-ordinary-views'
VIEWS = ('selected_items', 'other_selected')
EXPECTED = [[{'item': str(value), 'note': 'visible'}] for value in (2, 4)]


def observe(fixture, records):
    results = [fixture.console(f'SELECT item, note FROM {name};')[-1] for name in VIEWS]
    assert [records(result) for result in results] == EXPECTED, results
    return [{'schema': result['schema'], 'rows': result['rows']} for result in results]


def install(runtime, sql):
    from interfaces.installation.server import Fixture
    from interfaces.cli.table_console import records
    from interfaces.cli.migrate_lifecycle import disable_sql_credential

    fixture = Fixture(runtime, parent='/var/tmp')
    fixture.use_private_runtime()
    passed = False
    try:
        fixture.start()
        fixture.ready()
        fixture.console(sql)
        initial = observe(fixture, records)
        fixture.stop()
        fixture.start()
        fixture.ready()
        assert observe(fixture, records) == initial
        fixture.console('DROP TABLE view_items RESTRICT;', expected=1)
        assert observe(fixture, records) == initial
        fixture.console('DROP VIEW other_selected RESTRICT;')
        fixture.console('DROP TABLE other_items;')
        fixture.console('SELECT item FROM other_selected;', expected=1)
        disable_sql_credential(fixture.root, fixture.config['ports'], installation=fixture.installation)
        fixture.console('SELECT item FROM selected_items;', expected=1)
        passed = True
        return initial
    finally:
        fixture.cleanup()
        if passed:
            shutil.rmtree(fixture.root)
        else:
            print(f'Failed view installation retained at {fixture.root}', file=sys.stderr)


def main():
    compiler = Path(sys.argv[1]).resolve()
    runtime = Path(os.environ['TRANSIT_TEST_RUNTIME']).resolve()
    parent = ROOT / '.cache/checks/ordinary-views'
    parent.mkdir(parents=True, exist_ok=True)
    evidence = Path(tempfile.mkdtemp(prefix='run-', dir=parent))
    report = {'complete': False, 'provenance': capture.provenance(ROOT)}
    capture.write_json(evidence / 'evidence.json', report)
    with tempfile.TemporaryDirectory(prefix='transitc-view-') as directory:
        root = Path(directory)
        source = root / 'source'
        shutil.copytree(SOURCE, source)
        entry = source / 'build.transit'
        working = entry.read_text()
        assert build(compiler, source, root / 'application')['ok']
        generated = (root / 'application/application.sql').read_text()
        for name, text, reason in [
            ('wildcard', working.replace('SELECT id AS item, note FROM $items', 'SELECT * FROM $items'), 'UnsupportedCatalogView'),
            ('unknown-column', working.replace('SELECT id AS item, note FROM $items', 'SELECT unknown_column AS item, note FROM $items'), 'UnknownColumn'),
            ('parameter-kind', working.replace('chosen VIEW(', 'chosen TABLE('), 'SourceTypeMismatch'),
            ('wrong-nominal', working.replace('item ItemId NOT NULL', 'item BIGINT NOT NULL'), 'TableInterfaceMismatch'),
            ('write', working.replace('SELECT item, note FROM $chosen;', "INSERT INTO $chosen VALUES (1, 'write');"), 'SourceTypeMismatch'),
            ('migration', """CREATE MIGRATION TARGET default FROM EMPTY FOR DATABASE 'transit' SCHEMA 'public' VERSION '0001' NAME 'views' AS BEGIN
                CREATE PUBLIC TABLE items (id BIGINT PRIMARY KEY);
                CREATE PUBLIC VIEW selected AS SELECT id FROM items;
                END;""", 'UnsupportedMigrationDefinition'),
        ]:
            entry.write_text(text)
            out = root / name
            refusal = build(compiler, source, out, expected=1)
            assert reason in json.dumps(refusal) and not out.exists(), (name, refusal)
        shutil.rmtree(source)
    independent = (SOURCE / 'expected.sql').read_text()
    sys.path.insert(0, str(Path(os.environ['TRANSIT_TEST_SOURCE']) / 'tests'))
    from harness import phases
    recorder = phases.Recorder(ROOT)
    phases.recorder = lambda: recorder
    results = {}
    for name, sql in [('generated', generated), ('independent', independent)]:
        (evidence / (name + '.sql')).write_text(sql)
        results[name] = install(runtime, sql)
        capture.write_json(evidence / (name + '.json'), results[name])
    assert results['generated'] == results['independent'], results
    report.update(complete=True, instances=2, restart=True, denied=True, restricted_drop=True)
    capture.write_json(evidence / 'evidence.json', report)
    print(f'PASS generated and independent view SQL, exact descriptors, restart and retirement. Evidence {evidence}')


if __name__ == '__main__':
    main()
