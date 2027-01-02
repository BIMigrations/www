---
title: "Tableau to DAX: LOD Expressions & Table Calcs"
crumb: Tableau calculations to DAX
heading: "Tableau calculations to <em>DAX.</em>"
description: "How Tableau calculated fields, LOD expressions, table calculations, parameters and user filters translate into DAX and Power BI, and where to take care."
from: Tableau
to: Power BI
order: 2
faqs:
  - q: How do Tableau LOD expressions translate to DAX?
    a: "`{FIXED ...}` usually becomes `CALCULATE` with `REMOVEFILTERS`, plus `VALUES` for each fixed column, `{INCLUDE ...}` becomes a measure that iterates a finer grain with `SUMX` over `VALUES`, and `{EXCLUDE ...}` is usually closest to `CALCULATE` with `ALLSELECTED` on that dimension, so that slicers still apply. The part that needs care is filters: Tableau computes `FIXED` before dimension filters but after context filters, while DAX applies filter context unless you remove it explicitly."
  - q: What replaces Tableau table calculations in Power BI?
    a: "`RUNNING_SUM` and `WINDOW_AVG` map to `WINDOW` or visual calculations, `LOOKUP` maps to `OFFSET`, and `RANK` maps to `RANK` or `RANKX`. `PREVIOUS_VALUE` is recursive and has to be redesigned. A table calculation's result depends on its addressing and partitioning, which can differ from sheet to sheet, so record the addressing for each use first. One Tableau calculation often becomes several DAX measures."
  - q: How do I write AVG of a FIXED expression in DAX?
    a: "An expression such as `AVG({FIXED [Customer] : SUM([Sales])})` needs an explicit iterator, for example `AVERAGEX(VALUES(Customer[Customer]), [Sales])`. That matches only if you also remove the filters `FIXED` ignores, because this measure keeps the visual's filters."
  - q: What happens to Tableau user filters and USERNAME()?
    a: "`USERNAME()` maps to `USERPRINCIPALNAME()` inside a row-level security filter. `ISMEMBEROF()` maps to role membership, usually through a security group. Test each role separately before cutover."
  - q: How should I test a migrated Tableau calculation?
    a: "Parity-test every measure at the slices each dashboard actually uses, with the same filters applied, not only at the grand total."
last_modified_at: 2027-01-02 09:04:01 -0500
---

This guide covers the part of a [Tableau to Power BI migration](/tableau-to-power-bi/) that takes the most time when it's done by hand: turning Tableau calculations into DAX. The two languages look similar, but they evaluate differently. Tableau calculates in the context of the marks in a view, while DAX calculates in the filter context of a semantic model.

## Concept *mapping*

| Tableau | Power BI | Notes |
|---|---|---|
| Row-level calculated field | Calculated column, or a column upstream | Compute it in the warehouse where possible. On Direct Lake, [calculated columns are limited](/insights/power-bi-storage-mode-before-migrating/). |
| Aggregate calculated field | DAX measure | |
| `{FIXED ...}` | `CALCULATE` with `REMOVEFILTERS` and `VALUES` | Tableau holds the grain whatever the view. Test that the DAX does too. |
| `{INCLUDE ...}` | Measure iterating a finer grain (`SUMX` over `VALUES`) | |
| `{EXCLUDE ...}` | `CALCULATE` with `ALLSELECTED` on the dimension | Dimension filters still apply. |
| `RUNNING_SUM`, `WINDOW_AVG` | `WINDOW`, or visual calculations | Partitioning becomes explicit. |
| `LOOKUP` | `OFFSET` | |
| `PREVIOUS_VALUE` | Redesigned, often as a cumulative window | It reads its own previous result. |
| `RANK` | `RANK` or `RANKX` | Check how ties are numbered. |
| `ZN()`, `IFNULL()` | `COALESCE()` | |
| `DATETRUNC`, `DATEPART` | Columns on a shared date table | |
| Parameter | Field parameter, what-if parameter or disconnected table | Depends on whether it swaps fields, sets a number or picks a value. |
| Set | Group, calculated table or measure filter | |
| `USERNAME()` | Row-level security with `USERPRINCIPALNAME()` | Tested role by role. |
| `ISMEMBEROF()` | Role membership by security group | Tested role by role. |

## Where to take *care*

### FIXED expressions and filters

In Tableau, `FIXED` expressions are computed before dimension filters but after context filters. In DAX, filter context applies unless it's removed explicitly. Decide which filters should affect the expression, write the `CALCULATE` accordingly, and parity-test the result with filters applied. The usual `ALLEXCEPT` translation ignores a different set of filters than `FIXED` does; [the post on where they split](/insights/tableau-fixed-is-not-allexcept/) shows how to test it.

### Table calculation addressing

A Tableau table calculation's result depends on its addressing and partitioning ("compute using"), which can differ from sheet to sheet for the same formula. Before translating, record the addressing for each use. It often means one Tableau calculation becomes several DAX measures. The longer explanation is in [Tableau table calculations live in the view](/insights/tableau-table-calculations-live-in-the-view/). If you are shortlisting converters, read [How much of a Tableau to Power BI migration can be automated?](/insights/tableau-converter-claims-compared/) before you compare numbers.

### Aggregations of aggregations

Expressions such as `AVG({FIXED [Customer] : SUM([Sales])})` need an explicit iterator in DAX, such as `AVERAGEX(VALUES(Customer[Customer]), [Sales])`. The iterator is only half of it. [`FIXED` ignores the view's dimensions and most filters](https://help.tableau.com/current/pro/desktop/en-us/calculations_calculatedfields_lod.htm), while this measure keeps them, so decide which filters to remove before you trust the number. [Why FIXED is not ALLEXCEPT](/insights/tableau-fixed-is-not-allexcept/) covers that choice.

### Blended data sources

Calculations that mix fields from a primary and a secondary data source rely on blending semantics. Model the relationship properly first; the DAX is usually simpler afterwards.

### Capital letters

Power BI's engine [ignores capitals](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types), so `Closed` and `CLOSED` are one value. I put 10 against the first and 20 against the second in a query on [DAX.do](https://dax.do/). A filter for `Closed` returned 30. So did `EXACT`, which is case-sensitive but had only one spelling left to look at. Nothing errors, and the grand total still matches.

Before you build, group each filtered text column by its lower-cased value and count the spellings, in a database that compares text case-sensitively. Spellings that mean the same thing can be merged, with the change written into your reconciliation. Spellings that mean different things need a column, made before the load, that tells them apart by more than capitals.

## LOD expressions in *DAX*

The patterns below use a `Sales` table with `Region`, `Customer` and `Amount` columns. They are read from the [Tableau](https://help.tableau.com/current/pro/desktop/en-us/calculations_calculatedfields_lod_filters.htm) and Microsoft documentation and have not been run side by side, so treat each one as a first draft to parity-test.

`{FIXED [Region] : SUM([Sales])}`

```dax
CALCULATE (
    SUM ( Sales[Amount] ),
    REMOVEFILTERS ( Sales ),
    VALUES ( Sales[Region] )
)
```

This clears the filters on `Sales`, then puts the current region back. It also clears anything you had set as a context filter in Tableau, which `FIXED` would have kept, so add each of those back with `ALLSELECTED ( column )`, which keeps the selection and ignores the current row. `VALUES` there would tie it to the row. Parity-test any view that groups by a context column. A bare [`ALLEXCEPT`](https://learn.microsoft.com/en-us/dax/allexcept-function-dax) keeps only filters that are actually applied to the columns you list, so a visual grouped by state alone can return every region's total.

`{SUM([Sales])}`, fixed at the whole table, is the same pattern without the `VALUES` line.

`AVG({INCLUDE [Customer] : SUM([Sales])})`

```dax
AVERAGEX (
    VALUES ( Sales[Customer] ),
    CALCULATE ( SUM ( Sales[Amount] ) )
)
```

`{EXCLUDE [Region] : SUM([Sales])}`

```dax
CALCULATE (
    SUM ( Sales[Amount] ),
    ALLSELECTED ( Sales[Region] )
)
```

The tempting translation is `REMOVEFILTERS ( Sales[Region] )`. Tableau applies dimension filters before `EXCLUDE`, so a user who filters to two regions expects the total of those two. [`ALLSELECTED`](https://learn.microsoft.com/en-us/dax/allselected-function-dax) keeps the outer filter and ignores the grouping inside the visual. `REMOVEFILTERS` would total every region.

## Table calculations in *DAX*

These assume a monthly visual on `'Date'[Month Start]` and a measure called `[Total Sales]`. If your addressing runs across something else, the `ORDERBY` changes with it.

| Tableau | Start with this DAX | Check this |
|---|---|---|
| `RUNNING_SUM(SUM([Sales]))` | `SUMX ( WINDOW ( 1, ABS, 0, REL, ORDERBY ( 'Date'[Month Start] ) ), [Total Sales] )` | Where it should restart. |
| `WINDOW_AVG(SUM([Sales]), -2, 0)` | `AVERAGEX ( WINDOW ( -2, REL, 0, REL, ORDERBY ( 'Date'[Month Start] ) ), [Total Sales] )` | The first two rows average fewer than three values, in both tools. |
| `LOOKUP(SUM([Sales]), -1)` | `CALCULATE ( [Total Sales], OFFSET ( -1, ORDERBY ( 'Date'[Month Start] ) ) )` | It counts calendar months, empty ones included. See below. |
| `LOOKUP(SUM([Sales]), FIRST())` | `CALCULATE ( [Total Sales], INDEX ( 1, ORDERBY ( 'Date'[Month Start] ) ) )` | For `LAST()`, use position `-1`. |
| `TOTAL(SUM([Sales]))` | `CALCULATE ( [Total Sales], ALLSELECTED ( 'Date'[Month Start] ) )` | Which fields partition the total. |
| `INDEX()` | `ROWNUMBER ( ORDERBY ( 'Date'[Month Start] ) )` | Sort direction. |
| `RANK(SUM([Sales]))` | `IF ( NOT ISBLANK ( [Total Sales] ), RANKX ( ALLSELECTED ( 'Date'[Month Start] ), [Total Sales] ) )` | [`RANKX`](https://learn.microsoft.com/en-us/dax/rankx-function-dax) treats a blank as 0; [Tableau ignores nulls](https://help.tableau.com/current/pro/desktop/en-us/functions_functions_tablecalculation.htm) when ranking. The `IF` leaves empty months unranked. |
| `RANK_DENSE(SUM([Sales]))` | `IF ( NOT ISBLANK ( [Total Sales] ), RANKX ( ALLSELECTED ( 'Date'[Month Start] ), [Total Sales], , DESC, Dense ) )` | The same blank rule. |

[`OFFSET`](https://learn.microsoft.com/en-us/dax/offset-function-dax), `WINDOW`, `INDEX` and `ROWNUMBER` count every month the Date table has in the selection, including months with no sales, which a Tableau view usually has no mark for. To match such a view, pass this as the argument before `ORDERBY`, and use it in place of `ALLSELECTED` inside `RANKX`:

```dax
FILTER ( ALLSELECTED ( 'Date'[Month Start] ), NOT ISBLANK ( [Total Sales] ) )
```

`RANK_UNIQUE` and `RANK_MODIFIED` have no matching tie option in `RANKX`, and `PREVIOUS_VALUE` needs a redesign. Where a calculation only ever serves one visual, a [visual calculation](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-visual-calculations-overview) such as `RUNNINGSUM ( [Total Sales] )` is shorter. It lives in that visual, so it is not a reusable model measure.

## Tableau functions in *DAX*

In the table, `x` and `y` are values, `s` is text and `d`, `a` and `b` are dates.

| Tableau | Start with this DAX | Check this |
|---|---|---|
| `ZN(x)`, `IFNULL(x, y)` | `COALESCE ( x, 0 )`, `COALESCE ( x, y )` | Where a blank was hiding an empty row. |
| `ISNULL(x)` | `ISBLANK ( x )` | |
| `IIF(x < 10, ...)` | `IF ( x < 10, ... )` | A blank passes `x < 10`, because DAX [compares it as 0](https://learn.microsoft.com/en-us/dax/dax-operator-reference). Test `ISBLANK` first, on both sides when you compare two fields. |
| `COUNTD(x)` | `DISTINCTCOUNTNOBLANK ( Sales[Customer] )` | `DISTINCTCOUNT` counts the blank. |
| `ATTR(x)` | `IF ( NOT ISEMPTY ( Sales ), SELECTEDVALUE ( Sales[Region], "*" ) )` | Columns with nulls, which `ATTR` ignores. |
| `CONTAINS(s, "abc")` | `CONTAINSSTRING ( s, "abc" )` | DAX [ignores case and reads `?` and `*` as wildcards](https://learn.microsoft.com/en-us/dax/containsstring-function-dax). `NOT CONTAINSSTRING` is true on a blank, so test `ISBLANK` first if blanks should stay out. |
| `FIND(s, "-")` | `FIND ( "-", s, 1, 0 )` | The first two arguments swap. [DAX `FIND`](https://learn.microsoft.com/en-us/dax/find-function-dax) is case-sensitive. With that 0, a blank `s` returns 0, not blank. |
| `MID(s, 3)` | `MID ( s, 3, LEN ( s ) )` | DAX [requires the length](https://learn.microsoft.com/en-us/dax/mid-function-dax). |
| `INT(x)` | `TRUNC ( x )` | Not DAX `INT`, which [rounds down](https://learn.microsoft.com/en-us/dax/int-function-dax): -9.7 becomes -10, where Tableau gives -9. |
| `ROUND(x)` | `ROUND ( x, 0 )` | |
| `DATEDIFF('month', a, b)` | `DATEDIFF ( a, b, MONTH )` | DAX has no week-start argument. |
| `DATEADD('month', 1, d)` | `EDATE ( d, 1 )` | `EDATE` [drops any time of day](https://dax.guide/edate/). DAX `DATEADD` is a different thing: it shifts a column of dates. |
| `DATEPART('month', d)` | `MONTH ( d )` | Fiscal calendars belong in the date table. |

*Updated December 2026: corrected the ranking and context filter patterns, and the handling of empty months. On 1 January 2027 a line on comparing two fields was added. On 2 January a warning on negated text tests was added. Later that day a section on capital letters was added.*

## A migration *checklist*

1. Inventory workbooks and data sources with view counts; retire stale content.
2. Consolidate duplicated data sources into shared semantic models.
3. Classify calculations: row-level, aggregate, LOD or table calculation.
4. Translate each class with the patterns above, and record addressing for table calculations.
5. Parity-test every measure at the slices each dashboard uses.
6. Rebuild dashboards and actions as report pages, cross-filtering and drill-through.
7. Map user filters to row-level security, test each role, then cut over in waves.

## Tableau to Power BI *FAQs*

{% include faq.html items=page.faqs %}

See also: [Tableau to Power BI migration](/tableau-to-power-bi/) · [Tableau](/platforms/tableau/) · [Power BI](/platforms/power-bi/)
