# Typed composition and executable SQL qualification

Milestone 5 is **In Progress**. This record tracks execution against the
[completion plan](../roadmap/05-completion-plan.md). Reports below identify
individual development candidates. Merge qualification is open.

## Review and native integration

| Area | Transit | Compiler |
| --- | --- | --- |
| ONE, OPTIONAL and MANY callable contracts | Existing native collections | [#8](https://github.com/spoke-sh/transitc/pull/8) |
| Explicit cell capture and extraction | [#483](https://github.com/spoke-sh/transit/pull/483) | [#9](https://github.com/spoke-sh/transitc/pull/9) |
| Exact ordered scalar programs | [#484](https://github.com/spoke-sh/transit/pull/484) | [#10](https://github.com/spoke-sh/transitc/pull/10) |
| Typed Table parameters | [#485](https://github.com/spoke-sh/transit/pull/485) | [#11](https://github.com/spoke-sh/transitc/pull/11) |
| Bounded relational queries | [#486](https://github.com/spoke-sh/transit/pull/486) | [#12](https://github.com/spoke-sh/transitc/pull/12) |
| Ordinary SQL views | [#487](https://github.com/spoke-sh/transit/pull/487) | [#13](https://github.com/spoke-sh/transitc/pull/13) |
| Five-state execution and integrated qualification | [#488](https://github.com/spoke-sh/transit/pull/488) | [#14](https://github.com/spoke-sh/transitc/pull/14) |

All six original native changes merged. Their final merge commit
`acb10e6f247fbe7416fb48a32f02b8bd1a235b32` and the compiler's original native pin
`552748f9bdf9377d008a918b3343a48f3322e93f` have the same Git tree,
`6f8533d9d4a748379a84cba44a83aeb14d6a1895`.

Compiler PRs #8 through #14 merged to main at
`9b864625e9bdb4a3d89c7eff0af60933293c714d`, with the same tree as the
tested compiler head `409852f`. Transit merged the maintained-result
correction at `84d7d98db9f45b9f7beaa2f75c8939d7ffe61e7f`, with the
same tree as the pinned `429c24c`. The following compiler test changes
address the read-only native source and the installed database path.

### Maintained results and view grammar

The compiler now uses Transit `429c24cdbf090d67a7ce2f7c4c52c8ea362538e9`.
Repeated reads that yield identical missing, type-error or conflict cells must
leave the maintained result unchanged. The regression reproduced with the
previous comparison. The corrected Fuze suite passed, including the cases
for a changed type, replica, counter or value. Six added view fixtures passed
the native parser and binder and brought reference grammar coverage to 789
cases and 1,201 obligations. The public frontend archive at the corrected
revision retains SHA-256
`b54e7fce31f8dfe60499a761aad91353f9b98471bb5f20b3a753831ace63f03d`.
[Transit correction](https://github.com/spoke-sh/transit/pull/489)

Before this correction, the four release archives for compiler `b05200f`
passed archive, embedded binary and GitHub build-provenance verification. The
record identifies the tested merge revision and native pin for each target.
[Signed archives](results/milestone-5/signed-archives-b05200f.json) ·
[Original native checks by revision](results/milestone-5/native-committed-checks.json)

On the corrected native pin, the hosted console passed all 70 comparisons.
Fresh readiness took 1.453 seconds against a 6.661-second limit. The hosted
relational checks passed. The earlier captured-cell and scalar revisions each
passed all 32 hosted storage tasks, including the Station transaction caller.
[Corrected console](https://github.com/spoke-sh/transit/actions/runs/46203794200/job/141162379428) ·
[Original storage reports](results/milestone-5/hosted-storage.json)

All four signed compiler archives at `409852f` verified against the same
native pin. Its hosted integration run stopped before the first five-state
SQL program when Zig tried to fetch packages into the read-only Nix source
tree. The corrected test uses the packages exported by the pinned Transit
derivation. Both the independent and generated SQL then passed on that
read-only source, including with an unrelated compiler package directory in
the environment. [Failed CI](https://github.com/spoke-sh/transitc/actions/runs/46203843751/job/141161928949) ·
[Archive verification](results/milestone-5/signed-archives-409852f.json) ·
[Five-state results](results/milestone-5/cell-source-nix.json)

## Revisions and results

All local process tests in this record ran on x86_64 Linux. The executable
revision, SHA-256, definition, input and SQL digests, limits and per-case
outcomes for compiled cases are in the linked JSON. The early local builds
report `development`. The 60-case executable embeds its full compiler Git
revision. The frozen comparison
compiler is `e7434306334e3692c6f3e123cba0d278fa412196` and the native
growth definition is `dd6352c075f480dabbc2d1349cc79c9a5c85687ecafd33055d6a2d56f28251d0`.

| Profile | Executed evidence |
| --- | --- |
| Query callable parameters and returns | Two isolated cases against Transit `d65f7c656c8e311806132ca894059b43b52051ee` exercised ordered results, present SQL NULL, an absent row and rollback. [Compiled cases](results/milestone-5/query-parameters-runtime.json) |
| Explicit cells | Two cases against `0d9604ace49f4117c2781a2172893da2fdf4389b` inspected value and SQL NULL and checked strict extraction rollback. Earlier deadlines and unrun cases are retained. [Cell qualification](captured-cells.md) |
| Ordered scalar programs | Two cases against `717f1279c135281c2bf1c3461bd22d5e1d4a7142` checked four typed scalar values through imported helpers and late inexact-decimal refusal after an append. [Compiled cases](results/milestone-5/scalar-pinned-runtime.json) |
| Relational projection and sorting | The combined scalar projection originally returned SQL service `WriteFailed` during a disk-backed sort. Transit `fb256f9619cb` corrected variable-size JSON spill records. Generated SQL and an independent query then returned identical ordered schema and rows, including after restart. [Queries, row payloads and environment](results/milestone-5/relational/) |
| Ordinary views | Generated and independent SQL produced equal schemas and rows in two named instances after restart. Restricted dependency drops and revoked credentials were refused. The listener-free host at `a4eff15463fb` initially refused view DDL with `TestUnexpectedStatementOwner`. The case passed after host dispatch used the native view owner at `6ba658419e75`. [Installed comparison](results/milestone-5/views/) · [Original failure](results/milestone-5/installed-view.json) · [Corrected compiled case](results/milestone-5/view-isolated2.json) |
| Combined application | Two isolated cases on `6ba658419e75` exercised dispatch, collected cell inspection, four typed scalar values, a committed view and rollback across a Table and Stream. [Compiled cases](results/milestone-5/journey-isolated.json) |

The first two installed combined-application runs refused the first valid
request on `alpha`. The durable Queue owner recorded `lease_expired` in each
installation. The first used the default Queue lease, the second an explicit
120-second lease. Both reports preserve the generated and independent SQL
hashes. [Default lease](results/milestone-5/journey-failed-default.json) ·
[Explicit lease](results/milestone-5/journey-failed-120s.json)

A third run completed all six requests on `alpha` and five on `beta`.
The native observation deadline expired with SQL `Conflict` while waiting
for the sixth `beta` outcome. The oracle and restart stages were unrun.
[Partial request report](results/milestone-5/journey-observation-conflict.json)

The separate-installation run with a suspended second instance completed six
requests on `alpha`; the first valid `beta` request was reported refused after
resuming its worker. The report records that observation without attributing
a cause. The revised fixture explicitly activates each declared worker when
its requests begin. Both revised isolated cases passed on the same host.
[Resume run](results/milestone-5/journey-resume-refusal.json)

With each route explicitly activated on first use, all 18 requests passed.
Each generated instance and the independent SQL installation produced the
same view schema, rows and Stream contents. The observations survived process
restart. Revoking the credential denied the final view read and Queue write
in both installations. The report records the development checkout and
executable digests. [Installed journey and SQL](results/milestone-5/installed-journey/)

The case, suite and cleanup deadlines remain 30, 300 and 5 seconds. Earlier
merged qualification and its recorded local failures remain in the
[bounded-result report](bounded-many.md).

## Three-pass candidate

The inventory at compiler checkout `06ae7ad` contained 17 isolated suites
with 58 cases. All 174 cases passed on the same immutable compiler and host,
in three fresh-database passes, using CPU affinity 16–23 and a private tmpfs.
The runner recorded all 51 phases and checked the executable digests in every
report. The installed schedule was a separate run. Later fixture changes
require their own candidate run. [Inventory, digests and per-case reports](results/milestone-5/58-case-candidate/)

### Complete 60-case inventory

Compiler `be8c0e2766299df5d592327c87aa4dbba4078795` and Transit
`552748f9bdf9377d008a918b3343a48f3322e93f` passed all 60 cases
in each of three fresh-database passes. The 54 suite reports contain 180
passing outcomes. The two added cases exercise DATE, NUMERIC, JSON and
INTERVAL through stored fields and runtime variant payloads. This local
x86_64-linux run used CPU affinity 16–23, an executable-specific install
prefix and a private tmpfs. The case, suite and cleanup limits remained
30, 300 and 5 seconds. The archive contains the full reports and standard
error streams, verified against the index. [Inventory](results/milestone-5/60-case-candidate/inventory.json) ·
[Execution index](results/milestone-5/60-case-candidate/evidence.json) ·
[Raw reports](results/milestone-5/60-case-candidate/reports.tar.gz)

The scalar view profile prepared a read with a BIGINT parameter against a
view projecting DATE, NUMERIC, JSON and INTERVAL. One binding selected a
filtered row and returned an empty batch. The other returned the exact wire
values from the underlying Table. Generated and independently authored
definitions agreed before and after restart. [SQL and results](results/milestone-5/prepared-scalar-views/)

## Five-state application execution

The native program fixture supplies a nested optional field at the logical
read boundary and restores the saved environment before the application
inspects it. Independent SQL and compiler-generated SQL each exercised
value, NULL, missing, type error and conflict in three modes. They compared
the exact alternatives, including counter, replica and recorded type. The
state-only path commits all five. Strict extraction commits the integer value.
Nullable extraction also commits SQL NULL. The other conversions refuse before
the pending append can commit. Stored Table and Stream rollback is exercised
by the separate installed cases above. [Execution and SQL digests](results/milestone-5/five-state-source.json)

## Proof scope

The independent type check executed 14 Lean laws and 136 finite equalities.
The laws cover nominal and program substitution, preservation of ordered
actions, guard refusal order, procedure inlining, module sharing, binding
isolation and reference export. The source and installed tests exercise
cardinality, captured native cells, exact scalar representations, current
authority, rollback and restart on their declared inputs. The invariant
inventory identifies the model and executable evidence for each claim.
[Invariant inventory](../../tests/query/application_source/invariants.json) ·
[Lean model](../../contracts/application-source/TypedTarget.lean)

## Toolchain and installed controls

The first integrated candidate pinned its shared distribution and runtime to Transit
`552748f9bdf9377d008a918b3343a48f3322e93f`. Its archive SHA-256 is
`b54e7fce31f8dfe60499a761aad91353f9b98471bb5f20b3a753831ace63f03d`.
On x86_64-linux, the flake checks and the explicit source verification
passed with the same commit supplied as a local Git input. The empty-cache
build, unit tests and public embedding consumer passed with this archive served
over loopback. The 58-fixture formatter check, 13 documentation task mappings
and all 88 browser checks under each of the root and prefixed base URLs passed.

After publication, all six compiler pins downloaded the expected native archive
bytes directly from GitHub. That public pin passed `nix flake check`, the
explicit `checks.x86_64-linux.source` build and the clean build with empty Zig
caches, including unit tests and the public embedding consumer.
[Published distributions and SHA-256 digests](results/milestone-5/public-distributions.json)

The first full installed schedule passed four of its twelve installations and
all 60 isolated cases. Its eight failures cover the catalog diagnostic, four
fixture-root errors, a failed JSON-helper observation, a bounded Queue count
and the combined application's socket path. Each phase retains its original
diagnostics and exit status. [Execution index](results/milestone-5/installed-original/evidence.json) ·
[Original reports](results/milestone-5/installed-original/reports.tar.gz)

One installed schedule selected a long Unix socket path under a nested
temporary directory. All 12 installations refused startup with `NameTooLong`.
The separate isolated phase of that schedule passed all 60 cases. The report
retains the selected directory, original diagnostics and every case outcome.
[Execution index](results/milestone-5/installed-socket-path/evidence.json) ·
[Original reports](results/milestone-5/installed-socket-path/reports.tar.gz)

The corrected `just test::integration` run passed all 12 installed phases
and all 60 isolated cases on Transit `552748f9`. It began at compiler
checkout `98fff7c0c01125ce4a641d9ecac9daaf25119a65` using the development
binary identified in the index. The installations used short private paths
under `/dev/shm`. The comparison with the frozen compiler passed all 12 parity
cases and 24 negative controls. Each named instance and the independent SQL
installation completed six requests. They produced equal results after restart
and denied access after revocation. The resulting SQL and row payloads are byte-identical
to the earlier retained journey. The build and test CLI suites, handbook
examples and 13 documentation task mappings passed separately on the same
native pin. [Phase index](results/milestone-5/installed-schedule/evidence.json) ·
[Raw reports](results/milestone-5/installed-schedule/reports.tar.gz) ·
[Combined application](results/milestone-5/installed-schedule/journey.json) ·
[Compared SQL and rows](results/milestone-5/installed-journey/)

The native captured-cell candidate's disk-backed storage check passed the
local catalog tests and failed in the Queue retention observer with
`HttpConnectionClosing`. The native owner recorded `WalRecoveryRequired`.
The focused Queue recovery check subsequently passed on the same revision.
[Native commands and recovery report](results/milestone-5/native-storage/queue-recovery.json)

In a second clean checkout, that revision passed the complete direct Table
service and Queue suite. The scalar-program revision also passed those checks.
Both clean storage runs completed their first 17 tasks, then the Station
transaction caller exceeded its 180-second limit. The persistent installations
used `/var/tmp` in both runs. [Task outcomes](results/milestone-5/native-storage/station-transactions.json)

The focused Station caller exceeded the same 180-second deadline on both the
captured-cell candidate and its unchanged base. The base passed the storage
lane on GitHub. [Focused controls](results/milestone-5/native-storage/station-calls-control.json) ·
[Hosted base storage check](https://github.com/spoke-sh/transit/actions/runs/46179201527/job/141084827953)

### Native console timing

On this x86_64-linux machine the captured-cell revision
`0d9604ace49f4117c2781a2172893da2fdf4389b` missed 48 time budgets in the
five-sample console gate. Four were startup budgets, nine were statement-class
budgets and 35 were individual statement budgets. All measured resource budgets
passed. [Candidate report](results/milestone-5/native-console/candidate-local/report.json)

The fresh-readiness limit was 6.661 seconds. The candidate took 20.713 seconds
locally. Unchanged Transit `49dd4fe3eb96ccb0abfe6eb3a92a6f24e969fea5` took
35.916 seconds on the same machine and 1.340 seconds in its passing GitHub job.
Both local revisions exceeded the startup limit. The hosted job qualifies only
the unchanged revision. [Candidate startup](results/milestone-5/native-console/candidate-local/startup.jsonl) ·
[Local main startup](results/milestone-5/native-console/main-local/startup.jsonl) ·
[Hosted main report](results/milestone-5/native-console/main-hosted/report.json) ·
[Hosted job](https://github.com/spoke-sh/transit/actions/runs/46179201527/job/141084827577)

The local base run ended during its fifth statement sample with
`SqlOutcomeUnknown`. The gate recorded an incomplete result. On GitHub, the
captured-cell candidate passed all 70 comparisons with fresh readiness at
2.100 seconds. The scalar-program candidate also passed all 70 at 1.922
seconds. Its local run measured 21.329 seconds and missed 49 budgets.
[Local base failure](results/milestone-5/native-console/main-local/observations.json) ·
[Captured-cell report](results/milestone-5/native-console/candidate-hosted/report.json) ·
[Local scalar report](results/milestone-5/native-console/scalars-local/report.json) ·
[Hosted scalar report](results/milestone-5/native-console/scalars-hosted/report.json)

The unchanged base also failed the hosted Board declaration generator because
it could not import `schema_types` after the SDK extraction. The pinned SDK job
could not find `nixfmt`. Both generators verified the checked-in declarations
locally when given the pinned SDK bindings directory. The hosted failures
remain part of the native CI record.
[Base Board job](https://github.com/spoke-sh/transit/actions/runs/46179201527/job/141084827910) ·
[Base SDK job](https://github.com/spoke-sh/transit/actions/runs/46179201527/job/141088358459)

## Reproduction

Use the compiler and native source revisions for the profile being exercised.
`TRANSIT_TEST_RUNTIME` selects an immutable native executable.
`TRANSIT_TEST_SOURCE` selects its matching upstream fixture library.
`TRANSITC_TEST_DATABASE_ROOT` selects the existing parent directory for the
installed composition databases. Each installation creates a fresh private
directory there. All installed phases default to `/var/tmp`. Choose a short path for native
Unix sockets when selecting another database directory.
On Linux, `TRANSITC_TEST_DATABASE_ROOT=/dev/shm` gives every installation a
fresh directory on tmpfs. The composition report records an explicit selection.

```sh
nix develop --command just test::cell-states test::composition 3
nix develop --command just test::grammar test::types test::documentation
```

The three isolated passes, full installed schedule and public dependency checks
are complete on the recorded inputs. Qualification of the compiler test fixes
and the remaining native CI lanes is still in progress.
