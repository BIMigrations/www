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
    a: "`{FIXED ...}` usually becomes `CALCULATE` with `ALLEXCEPT` or `REMOVEFILTERS`, `{INCLUDE ...}` becomes a measure that iterates a finer grain with `SUMX` over `VALUES`, and `{EXCLUDE ...}` becomes `CALCULATE` removing that dimension's filters. The part that needs care is filters: Tableau computes `FIXED` before dimension filters but after context filters, while DAX applies filter context unless you remove it explicitly."
  - q: What replaces Tableau table calculations in Power BI?
    a: "`RUNNING_SUM` and `WINDOW_AVG` map to `WINDOW` or visual calculations, `LOOKUP` maps to `OFFSET`, and `RANK` maps to `RANK` or `RANKX`. `PREVIOUS_VALUE` is recursive and has to be redesigned. A table calculation's result depends on its addressing and partitioning, which can differ from sheet to sheet, so record the addressing for each use first. One Tableau calculation often becomes several DAX measures."
  - q: How do I write AVG of a FIXED expression in DAX?
    a: "An expression such as `AVG({FIXED [Customer] : SUM([Sales])})` needs an explicit iterator, for example `AVERAGEX(VALUES(Customer[Customer]), [Sales])`. That matches only if you also remove the filters `FIXED` ignores, because this measure keeps the visual's filters."
  - q: What happens to Tableau user filters and USERNAME()?
    a: "`USERNAME()` maps to `USERPRINCIPALNAME()` inside a row-level security filter. `ISMEMBEROF()` maps to role membership, usually through a security group. Test each role separately before cutover."
  - q: How should I test a migrated Tableau calculation?
    a: "Parity-test every measure at the slices each dashboard actually uses, with the same filters applied, not only at the grand total."
last_modified_at: 2026-12-24 09:09:24 -0500
---

This guide covers the part of a [Tableau to Power BI migration](/tableau-to-power-bi/) that takes the most time when it's done by hand: turning Tableau calculations into DAX. The two languages look similar, but they evaluate differently. Tableau calculates in the context of the marks in a view, while DAX calculates in the filter context of a semantic model.

## Concept *mapping*

| Tableau | Power BI | Notes |
|---|---|---|
| Row-level calculated field | Calculated column, or a column upstream | Compute it in the warehouse where possible. |
| Aggregate calculated field | DAX measure | |
| `{FIXED ...}` | `CALCULATE` with `ALLEXCEPT` or `REMOVEFILTERS` | Tableau holds the grain whatever the view. Test that the DAX does too. |
| `{INCLUDE ...}` | Measure iterating a finer grain (`SUMX` over `VALUES`) | |
| `{EXCLUDE ...}` | `CALCULATE` removing a dimension's filters | |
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

A Tableau table calculation's result depends on its addressing and partitioning ("compute using"), which can differ from sheet to sheet for the same formula. Before translating, record the addressing for each use. It often means one Tableau calculation becomes several DAX measures. The longer explanation is in [Tableau table calculations live in the view](/insights/tableau-table-calculations-live-in-the-view/). If you are shortlisting converters, read [Tableau converters quote a percentage. Of what?](/insights/tableau-converter-claims-compared/) before you compare numbers.

### Aggregations of aggregations

Expressions such as `AVG({FIXED [Customer] : SUM([Sales])})` need an explicit iterator in DAX, such as `AVERAGEX(VALUES(Customer[Customer]), [Sales])`. The iterator is only half of it. [`FIXED` ignores the view's dimensions and most filters](https://help.tableau.com/current/pro/desktop/en-us/calculations_calculatedfields_lod.htm), while this measure keeps them, so decide which filters to remove before you trust the number. [Why FIXED is not ALLEXCEPT](/insights/tableau-fixed-is-not-allexcept/) covers that choice.

### Blended data sources

Calculations that mix fields from a primary and a secondary data source rely on blending semantics. Model the relationship properly first; the DAX is usually simpler afterwards.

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
