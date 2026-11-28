# Typed composition and executable SQL qualification

Milestone 5 is **In Progress**. This record tracks execution against the
[completion plan](../roadmap/05-completion-plan.md). Reports below identify
individual development candidates. Merge qualification is open.

## Revisions and results

All local process tests in this record ran on x86_64 Linux. The executable
revision, SHA-256, definition, input and SQL digests, limits and per-case
outcomes for compiled cases are in the linked JSON. Locally built compiler
executables identify themselves as `development`. The frozen comparison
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

## Reproduction

Use the compiler and native source revisions for the profile being exercised.
`TRANSIT_TEST_RUNTIME` selects an immutable native executable.
`TRANSIT_TEST_SOURCE` selects its matching upstream fixture library.
The combined installation honors `TMPDIR` and defaults to `/var/tmp`.

```sh
nix develop --command just test::cell-states test::composition 3
nix develop --command just test::grammar test::types test::documentation
```

The final three-pass inventory, installed schedule, exact shared distributions,
toolchain gates and root/prefixed handbook checks must be recorded on the
qualified candidate before updating the roadmap status.
