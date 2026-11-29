# Declare and use a view

Use a view to give a query a name and expose selected columns from one Table.
This declaration keeps the source column's type and nullability when it renames
`id` to `item`. A row with a different ID is filtered out before the caller
reads its note.

```sql
CREATE PUBLIC VIEW selected_items AS
  SELECT id AS item, note FROM view_items WHERE id = 2;
```

Inside a module, write `EXPORT VIEW selected_items AS selected;` to make the
view available to its callers. A module that reads it can require the exact
descriptor, including the nominal domain of a directly projected column.

```sql
CREATE MODULE Inspect(chosen VIEW(item ItemId NOT NULL, note TEXT)) AS BEGIN
  SELECT item, note FROM $chosen;
END;
```

The example creates two independently named Tables and views. Run it from the
repository root.

```sh
transitc build -f tests/fixtures/application-ordinary-views/build.transit --check
transitc test -f tests/fixtures/application-ordinary-views/build.transit
```

Change `chosen VIEW(...)` to `chosen TABLE(...)` and run the build again.
The call fails because the exported view supplies read access. Restore the
`VIEW` parameter to check the application successfully.

Use explicit projected names. The native view owner checks rights on the view
and the bound Table when executing a standalone query. Drop the view before
retiring its source Table. Atomic program reads and synthesized Table
migrations each require their own resource profile.

A prepared read can bind a key while returning typed columns from the view.
For example, a projection of DATE, NUMERIC, JSON and INTERVAL preserves the
date, decimal precision and scale, JSON number lexemes and signed interval
components from the Table. Preparing `SELECT day, amount, doc, span FROM
reading_view WHERE reading_id = $1` accepts a BIGINT key when the view
projects its Table's BIGINT key as `reading_id`. The view filter still
applies when a bound key identifies a row in the base Table.
