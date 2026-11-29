# Captured Table cells

The installed fixture calls an imported procedure that returns a bounded ordered
collection of cells. A second procedure accepts that collection and inspects
each note. The first row contains text and the second contains SQL NULL. The
success case verifies both emitted states and payloads in key order. The strict
case requires a present value, refuses on the second row and verifies that the
first row's staged append also rolled back.

| Native revision | Success case | Strict rollback case | Report |
| --- | --- | --- | --- |
| `f3de0120d177` | passed | TestDeadline | [initial](results/captured-cells/initial.json) |
| `0d9604ace49f` | TestDeadline | not_run | [corrected-contended](results/captured-cells/corrected-contended.json) |
| `0d9604ace49f` | passed | passed | [corrected-isolated](results/captured-cells/corrected-isolated.json) |

All attempts used 30 seconds per case, 300 seconds per suite and 5 seconds for
cleanup. The last run used a private tmpfs directory and CPU affinity. The
corrected host classifies checked extraction failures as durable refusals.
The earlier runs retain their reported outcomes.

The native logical-value fixtures supply missing fields, type errors and
conflict alternatives, including their descriptors and alternative identities.
The installed Table cases exercise values and SQL NULL. Table row validation
rejects stored type errors and conflicts. Five-state installed correspondence,
restart and the full milestone campaign remain open.
