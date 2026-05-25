# Power BI — M Language Query Notes

## How M Fits In

Every action you take in the Power Query Editor — changing a type, removing a column, merging tables — generates M code behind the scenes. You can see it by clicking **View → Advanced Editor** on any query. The Applied Steps pane on the right is just a friendly view of each line of M code.

Most of the time, you let Power BI write the M for you. The main reasons to write or edit M directly are:

- The UI doesn't expose the exact operation you need
- You want to parameterize a query (e.g., make a file path or filter value dynamic)
- You need to clean up or optimize auto-generated code

## M Basics

M is a functional, case-sensitive language. A query is a `let...in` expression:

```
let
    Source = Csv.Document(File.Contents("data.csv")),
    Filtered = Table.SelectRows(Source, each [Status] = "Active"),
    Result = Table.RemoveColumns(Filtered, {"TempColumn"})
in
    Result
```

Each line assigns a step name to an expression. Steps are separated by commas. The `in` clause specifies which step to return — almost always the last one.

## Data Types

M has the types you'd expect. You declare them with the `type` keyword:

- `type text` — strings
- `type number` — integers and decimals (M doesn't distinguish between them)
- `type logical` — `true` or `false`
- `type date`, `type time`, `type datetime`
- `type null` — missing values

You can test a value's type with `Value.Is(value, type number)` or check for null with `= null`.

## Operators

Arithmetic: `+`, `-`, `*`, `/` work as expected.

Comparison: `=`, `<>` (not equal), `<`, `>`, `<=`, `>=`. Note that equality is a single `=`, not `==`.

Logical: `and`, `or`, `not` — all lowercase.

Text concatenation: `&` joins strings. `"Hello" & " " & "World"` gives `"Hello World"`.

## Values and Literals

- Strings: `"double quotes only"` — single quotes don't work
- Numbers: `42`, `3.14` — no distinction between int and float
- Booleans: `true`, `false` — lowercase
- Null: `null`
- Lists: `{1, 2, 3}` — curly braces, comma-separated
- Records: `[Name = "Alice", Age = 30]` — square brackets, field = value pairs
- Dates: `#date(2024, 6, 15)` — year, month, day
- Times: `#time(14, 30, 0)` — hour, minute, second
- Datetimes: `#datetime(2024, 6, 15, 14, 30, 0)`

## Lists, Records, and Tables

These are the three main collection types:

A **list** is an ordered sequence of values: `{1, 2, 3}` or `{"a", "b", "c"}`. Access items by position with `{0}` (zero-indexed): `{10, 20, 30}{1}` returns `20`.

A **record** is a set of named fields: `[FirstName = "Alice", LastName = "Smith"]`. Access fields with square brackets: `[FirstName]` returns `"Alice"`.

A **table** is a list of records that share the same field names — basically rows and columns. Most of what you work with in Power Query are tables.

## Conditional Logic

M uses `if...then...else`:

```
if [Amount] > 1000 then "High"
else if [Amount] > 500 then "Medium"
else "Low"
```

There is no `else if` keyword — it's just `else` followed by another `if`. Every `if` must have an `else`.

## Functions

Functions are defined with `(parameters) => expression`:

```
let
    AddTax = (price) => price * 1.08,
    Result = AddTax(100)
in
    Result   // returns 108
```

The `each` keyword is shorthand for a function with one parameter called `_`. These are equivalent:

```
each [Amount] > 100
(_) => _[Amount] > 100
```

## Common Table Functions

- `Table.SelectRows(table, each [Column] = "value")` — filter rows
- `Table.RemoveColumns(table, {"Col1", "Col2"})` — drop columns
- `Table.AddColumn(table, "NewCol", each [A] * [B])` — add a calculated column
- `Table.TransformColumnTypes(table, {{"Col", type number}})` — change types
- `Table.ReplaceErrorValues(table, {{"Col", 0}})` — replace errors
- `Table.Sort(table, {{"Col", Order.Ascending}})` — sort rows
- `Table.Group(table, {"Col"}, {{"Total", each List.Sum([Amount]), type number}})` — group and aggregate
- `Table.RenameColumns(table, {{"OldName", "NewName"}})` — rename columns
- `Table.UnpivotColumns(table, {"Jan", "Feb", "Mar"}, "Month", "Value")` — unpivot
- `Table.NestedJoin(table1, "Key", table2, "Key", "Merged", JoinKind.LeftOuter)` — merge/join

## Key Things to Know

- `each` is shorthand for a one-parameter function — `each [Amount] > 100` means "for each row, check if Amount is greater than 100"
- Column names go in square brackets: `[Column Name]`
- Step names can reference any earlier step, not just the one immediately before
- M is case-sensitive — `Table.AddColumn` is not the same as `table.addcolumn`
- Strings use double quotes, not single quotes