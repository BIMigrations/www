---
title: Qlik to Power BI migration guide
crumb: Qlik to Power BI
heading: "Qlik to Power BI, <em>mapped.</em>"
description: From Qlik load scripts, QVDs and set analysis to star schemas, pipelines and DAX in Power BI, for both Qlik Sense and QlikView, and where the mapping breaks.
from: Qlik
to: Power BI
order: 3
faqs:
  - q: How does Qlik set analysis translate to DAX?
    a: Simple expressions with a modifier, such as `Sum({<Year={2024}>} Sales)`, become `CALCULATE` with a filter argument. A plain filter argument replaces any filter on that column, including one from the chart's axis; `KEEPFILTERS` keeps it, so test each one against the chart's dimensions. Expressions that use `P()`, `E()`, set operators or nested sets need explicit filter logic, often with `TREATAS` or `EXCEPT`, and are the calculations to parity-test first.
  - q: What does Qlik's {1} set identifier become in DAX?
    a: There is no one-function equivalent. `{1}` drops the user's selections but keeps the chart's dimension, so `ALL` on a table can drop too much and `ALLSELECTED` drops the wrong side. The safer translation names the columns to clear, with `REMOVEFILTERS` on the columns the slicers use or `ALLEXCEPT` with the columns the visual groups by. `ALLEXCEPT` names what to keep, so a slicer on one of those columns still applies. See [Qlik's {1} ignores selections, not the axis](/insights/qlik-set-analysis-identifier/).
  - q: Does Power BI have an equivalent of the Qlik associative model?
    a: No. Power BI relies on explicit relationships in a star schema, so synthetic keys and link tables are reshaped into facts and dimensions with a clear grain before any DAX is written. Users also lose the gray "excluded values" view, so analyses that depend on it need explicit measures or visuals.
  - q: What happens to QVD files?
    a: A QVD is a storage layer, not a report. The usual target is a warehouse table, or files in a lakehouse, with incremental-load patterns rebuilt as scheduled pipelines.
  - q: How do you test a migrated Qlik measure?
    a: Compare the Qlik chart and the Power BI visual cell by cell with a selection applied, grouped by the chart's real dimensions. With nothing selected, `{1}` and `{$}` return the same records, so an unfiltered check can pass on a wrong translation.
last_modified_at: 2027-01-02 10:03:13 -0500
---

Qlik and Power BI both have powerful in-memory engines, but they're built on different ideas. Qlik's associative model [links tables automatically on shared field names](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Scripting/associations-between-logical-tables.htm) and lets users explore through selections. Power BI relies on explicit relationships and measures evaluated in filter context. The migration is as much remodeling as translation.

## Concept *mapping*

| Qlik | Power BI | Notes |
|---|---|---|
| Load script | Warehouse SQL pipeline or Power Query | Business logic in scripts is moved upstream where possible. |
| QVD | Warehouse table (or files in a lakehouse) | Incremental-load patterns become scheduled pipelines. |
| Mapping load / `ApplyMap` | Join or lookup in SQL | |
| Associative model | Star schema with relationships | Link tables and synthetic keys are removed. |
| Master dimension | Column or hierarchy | |
| Master measure | DAX measure | |
| Set analysis | `CALCULATE` with filter arguments | [Patterns below](#set-analysis-in-dax). |
| `Aggr()` | An iterator over a virtual table (`VALUES`, `SUMMARIZE`) | [Patterns below](#aggr-in-dax). |
| Variable / `$(...)` expansion | Measure or parameter | |
| Sheet | Report page | |
| Bookmark | Bookmark | |
| Alternate states | Disconnected tables or calculation groups | No direct equivalent. |
| Section Access | Row-level security, plus object-level security for `OMIT` fields | Tested role by role. |

## Where to take *care*

### Set analysis

Simple set expressions such as `Sum({<Year={2024}>} Sales)` translate directly to `CALCULATE`. Expressions that use `P()`, `E()`, set operators or nested sets need explicit filter logic, often with `TREATAS` or `EXCEPT`. These are the calculations that most need parity tests. Even the simple ones can change meaning once a chart axis is involved; [this post explains where and how to test it](/insights/qlik-set-analysis-identifier/).

### Associative selections

Users may rely on seeing *excluded* (gray) values to answer questions like "which customers didn't buy this product?". Power BI doesn't show exclusions the same way, so identify these analyses early and build explicit measures or visuals for them.

### Synthetic keys and link tables

Qlik tolerates models Power BI can't use as-is. Reshape them into facts and dimensions with a clear grain before writing any DAX.

### Logic hidden in scripts

Business rules often live in `IF` statements and mapping tables inside load scripts. Translating scripts into SQL models makes those rules visible and reviewable, often for the first time.

### Capital letters

Power BI's engine [ignores capitals](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types), so `Closed` and `CLOSED` are one value. I put 10 against the first and 20 against the second in a query on [DAX.do](https://dax.do/). A filter for `Closed` returned 30. So did `EXACT`, which is case-sensitive but had only one spelling left to look at. Nothing errors, and the grand total still matches.

Before you build, group each filtered text column by its lower-cased value and count the spellings, in a database that compares text case-sensitively. Spellings that mean the same thing can be merged, with the change written into your reconciliation. Spellings that mean different things need a column, made before the load, that tells them apart by more than capitals.

## Set analysis in *DAX*

The patterns below use one `Sales` table with `Region`, `Country`, `Customer`, `Product`, `Year`, `Amount` and `UnitPrice` columns, and a measure `[Total Sales] = SUM ( Sales[Amount] )`. They are read from Qlik's and Microsoft's documentation and have not been run side by side, so treat each one as a first draft to parity-test.

Each Qlik expression here starts from the current selection. A [set modifier](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/SetAnalysis/set-modifiers.htm) written with `=` replaces the selection on that field. The chart [stays split by its dimensions](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/define-aggregation-scope.htm). A plain `CALCULATE` filter replaces both the selection and the axis, so wrap it in `KEEPFILTERS` when that column is on the axis. `KEEPFILTERS` also keeps a slicer on the column, which Qlik would have overridden, so test both. The `{1}` identifier has [its own traps](/insights/qlik-set-analysis-identifier/).

| Qlik set | Start with this DAX | Check this |
|---|---|---|
| `Sum({<Year={2024}>} Amount)` | `CALCULATE ( [Total Sales], Sales[Year] = 2024 )` | A chart with Year on the axis. |
| `Sum({<Country={'Sweden','Norway'}>} Amount)` | `CALCULATE ( [Total Sales], Sales[Country] IN { "Sweden", "Norway" } )` | Qlik matches single-quoted values by exact case. Power BI's engine [ignores case](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types). |
| `Sum({<Country={"S*"}>} Amount)` | `CALCULATE ( [Total Sales], FILTER ( ALL ( Sales[Country] ), LEFT ( Sales[Country], 1 ) = "S" ) )` | [Qlik searches](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/SetAnalysis/set-modifiers.htm) take double quotes and ignore case. |
| `Sum({<Year={">2015"}>} Amount)` | `CALCULATE ( [Total Sales], Sales[Year] > 2015 )` | The same axis rule as the first row. |
| `Sum({<Year=>} Amount)` | `CALCULATE ( [Total Sales], REMOVEFILTERS ( Sales[Year] ) )` | It also clears Year from the axis, where Qlik keeps the split. |
| `Sum({<Country-={'Sweden'}>} Amount)` | `CALCULATE ( [Total Sales], KEEPFILTERS ( Sales[Country] <> "Sweden" && NOT ISBLANK ( Sales[Country] ) ) )` | `-=` [subtracts from the current selection](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/SetAnalysis/set-modifiers-using-assignments-implicit-set-operators.htm). The blank test is there because [a Qlik selection on a field leaves out its nulls](https://community.qlik.com/discussion/1471704/excluding-values-in-set-analysis). Test with nothing selected, and with Sweden selected. |

A [dollar-sign expansion](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/SetAnalysis/set-modifiers-dollar-sign-expansions.htm) such as `Sum({<Year={$(=Max(Year))}>} Amount)` is worked out from the current selection before the chart is drawn, so every row gets the same year. In DAX, hold that year in a variable:

```dax
VAR LastYear =
    CALCULATE ( MAX ( Sales[Year] ), ALLSELECTED ( Sales ) )
RETURN
    CALCULATE ( [Total Sales], KEEPFILTERS ( Sales[Year] = LastYear ) )
```

Without `KEEPFILTERS`, every row of a chart by Year shows the last year's total.

[`P()` and `E()`](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/SetAnalysis/set-modifiers-implicit-field-value-definitions.htm) build a list of values from another set. `Sum({<Customer=P({1<Product={'Shoe'}>} Customer)>} Amount)` is sales to customers who have ever bought a shoe, across whatever products are selected:

```dax
VAR Buyers =
    CALCULATETABLE (
        VALUES ( Sales[Customer] ),
        REMOVEFILTERS ( Sales ),
        Sales[Product] = "Shoe",
        NOT ISBLANK ( Sales[Customer] )
    )
RETURN
    CALCULATE ( [Total Sales], KEEPFILTERS ( Buyers ) )
```

For `E()`, the customers who never bought one, keep the `Buyers` variable and [subtract it from everyone](https://learn.microsoft.com/en-us/dax/except-function-dax):

```dax
VAR Buyers =
    CALCULATETABLE (
        VALUES ( Sales[Customer] ),
        REMOVEFILTERS ( Sales ),
        Sales[Product] = "Shoe",
        NOT ISBLANK ( Sales[Customer] )
    )
VAR Everyone =
    CALCULATETABLE (
        VALUES ( Sales[Customer] ),
        REMOVEFILTERS ( Sales ),
        NOT ISBLANK ( Sales[Customer] )
    )
RETURN
    CALCULATE ( [Total Sales], KEEPFILTERS ( EXCEPT ( Everyone, Buyers ) ) )
```

Both lists drop the blank customer, because a Qlik selection can't pick a null. `KEEPFILTERS` keeps a chart by customer split by customer. It also keeps a Customer slicer, which the Qlik set would have overridden.

## `Aggr()` in *DAX*

[`Aggr()`](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/aggr.htm) builds a temporary table, one row per value of its dimensions, and an outer function summarizes it. In DAX the iterator is the outer function and its first argument is the table.

| Qlik | Start with this DAX | Check this |
|---|---|---|
| `Avg(Aggr(Sum(Amount), Customer))` | `AVERAGEX ( VALUES ( Sales[Customer] ), [Total Sales] )` | Use the measure. A bare `SUM` inside the iterator [does not filter to the current customer](https://learn.microsoft.com/en-us/dax/calculate-function-dax). A blank customer key is averaged in as one more customer. |
| `Max(Aggr(Sum(Amount), Customer))` | `MAXX ( VALUES ( Sales[Customer] ), [Total Sales] )` | Blank customer keys. |
| `Count(Aggr(If(Sum(Amount) > 1000, Customer), Customer))` | `COUNTROWS ( FILTER ( VALUES ( Sales[Customer] ), NOT ISBLANK ( Sales[Customer] ) && [Total Sales] > 1000 ) )` | With no match, DAX returns [blank, not 0](https://learn.microsoft.com/en-us/dax/countrows-function-dax). |
| `Avg(Aggr(Sum(Amount), Customer, Year))` | `AVERAGEX ( SUMMARIZE ( Sales, Sales[Customer], Sales[Year] ), [Total Sales] )` | Only pairs that have rows are averaged. |
| `Avg(TOTAL Aggr(Sum(Amount), Customer))`, in a chart by Region | `CALCULATE ( AVERAGEX ( VALUES ( Sales[Customer] ), [Total Sales] ), ALLSELECTED ( Sales[Region] ) )` | Name every column on the chart's axis. |

`Aggr()` with `NODISTINCT` or with a sort order on its dimension has no line-for-line form. Rewrite it from what the number is supposed to mean.

## Qlik chart functions in *DAX*

| Qlik | Start with this DAX | Check this |
|---|---|---|
| `Count(DISTINCT Customer)` | `DISTINCTCOUNTNOBLANK ( Sales[Customer] )` | `DISTINCTCOUNT` would count the blank. Test empty strings too. |
| `Only(Region)` | `SELECTEDVALUE ( Sales[Region] )` | Both give nothing [when there is more than one value](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/BasicAggregationFunctions/only.htm). Test nulls. |
| `Sum(TOTAL Amount)`, in a chart by Region and Product | `CALCULATE ( [Total Sales], ALLSELECTED ( Sales[Region], Sales[Product] ) )` | [`TOTAL` drops the chart's dimensions](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/define-aggregation-scope.htm) and keeps selections. |
| `Sum(TOTAL <Region> Amount)`, same chart | `CALCULATE ( [Total Sales], ALLSELECTED ( Sales[Product] ) )` | A dimension added to the chart later must be added here. |
| `Above(Sum(Amount))`, by month | `CALCULATE ( [Total Sales], OFFSET ( -1, ORDERBY ( 'Date'[Month Start] ) ) )` | Qlik follows the chart's sort order. This fixes it to month. |
| `RangeSum(Above(Sum(Amount), 0, RowNo()))`, by month | `SUMX ( WINDOW ( 1, ABS, 0, REL, ORDERBY ( 'Date'[Month Start] ) ), [Total Sales] )` | Where the running total should restart. |
| `Rank(Sum(Amount))`, by customer | `IF ( NOT ISBLANK ( [Total Sales] ), RANKX ( ALLSELECTED ( Sales[Customer] ), [Total Sales] ) )` | Ties. By default Qlik [shows a tied group as a range](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/RelationalFunctions/rank.htm), such as 3-4, and the number behind it depends on where the tie falls. [`RANKX`](https://learn.microsoft.com/en-us/dax/rankx-function-dax) gives one number, the lowest of the group. |
| `Concat(DISTINCT Product, ', ')` | `CONCATENATEX ( FILTER ( VALUES ( Sales[Product] ), NOT ISBLANK ( Sales[Product] ) ), Sales[Product], ", ", Sales[Product] )` | The filter drops a blank product, which would otherwise leave the list starting with a comma. Keep the last argument. Without it the [order is not guaranteed](https://learn.microsoft.com/en-us/dax/concatenatex-function-dax). |

The two monthly rows need a Date table, unlike the one-table model above, with `'Date'[Month Start]` itself on the axis. [`OFFSET`](https://learn.microsoft.com/en-us/dax/offset-function-dax) and `WINDOW` also count months with no sales, which a Qlik chart usually leaves out. To match that, pass `FILTER ( ALLSELECTED ( 'Date'[Month Start] ), NOT ISBLANK ( [Total Sales] ) )` as the argument before `ORDERBY`.

[`FirstSortedValue(Product, UnitPrice)`](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/BasicAggregationFunctions/firstsortedvalue.htm), the product with the lowest price, returns null on a tie. [`TOPN` returns every tied row](https://learn.microsoft.com/en-us/dax/topn-function-dax), so count before you pick:

```dax
VAR Cheapest =
    TOPN (
        1,
        FILTER ( Sales, NOT ISBLANK ( Sales[UnitPrice] ) ),
        Sales[UnitPrice], ASC
    )
RETURN
    IF (
        COUNTROWS ( SUMMARIZE ( Cheapest, Sales[Product] ) ) = 1,
        MAXX ( Cheapest, Sales[Product] )
    )
```

If one product holds the lowest price on two rows, this still returns it. Qlik's [`DISTINCT` option](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/BasicAggregationFunctions/firstsortedvalue.htm) changes how duplicates count, so test that case against the chart.

This returns the name when the tied rows are all the same product, which is how I would expect `FirstSortedValue(DISTINCT ...)` to behave. Check which form the old app used.

*Updated December 2026: corrected the DAX patterns for how Qlik treats the chart's axis and null values. On 29 December the `Concat` pattern gained a filter for blank products. A section on capital letters was added on 2 January 2027.*

## A migration *checklist*

1. Inventory apps and documents with usage; retire what isn't opened.
2. Translate load scripts and QVD chains into SQL models and pipelines. Decide [who owns the QVD layer](/insights/power-bi-has-no-qvd/) before you start.
3. Remodel into star schemas; replace synthetic keys and link tables.
4. Translate master measures and set analysis into DAX; parity-test them.
5. Rebuild sheets as report pages and bookmarks.
6. Map Section Access to row-level security, and any `OMIT` fields to [object-level security](https://learn.microsoft.com/en-us/fabric/security/service-admin-object-level-security), then test each role. Read every `*` in a reduction field with care: Qlik Sense's [documentation](https://help.qlik.com/en-US/sense/November2026/Subsystems/Hub/Content/Sense_Hub/Scripting/Security/manage-security-with-section-access.htm) says it refers only to the values listed in the security table, not every value in the data, so do not turn it into a role that sees everything.
7. Run both platforms in parallel, sign off each wave, then cut over.

## Qlik to Power BI *FAQs*

{% include faq.html items=page.faqs %}

See also: [Qlik](/platforms/qlik/) · [Power BI](/platforms/power-bi/) · [Rationalization](/services/rationalization/)
