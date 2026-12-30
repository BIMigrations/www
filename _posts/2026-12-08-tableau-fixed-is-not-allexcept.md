---
title: "Tableau FIXED LOD to DAX: ALLEXCEPT is not the same"
heading: "Tableau's FIXED is not <em>ALLEXCEPT</em>."
description: "Converting a Tableau FIXED LOD to DAX with CALCULATE and ALLEXCEPT? It clears a different set of filters. Where the two split, and how to test it."
author: amy-loomis
image: /assets/img/og/tableau-fixed-is-not-allexcept.png
date: 2026-12-08 07:30:00 -0500
last_modified_at: 2026-12-30 10:58:54 -0500
---

Ask anyone who has moved a Tableau workbook to Power BI how they translated a FIXED level of detail expression and you will hear the same answer. CALCULATE with ALLEXCEPT. It is a good answer. It is also right often enough that people stop checking it.

Here is the Tableau side. `{ FIXED [Region] : SUM([Sales]) }` computes sales per region "[without reference to the view level of detail](https://help.tableau.com/current/pro/desktop/en-us/calculations_calculatedfields_lod.htm)", in Tableau's words. It ignores most of what you do to the view. Tableau's documentation says FIXED expressions "ignore all the filters in the view other than context filters, data source filters, and extract filters."

And here is the usual DAX:

```dax
Region Sales =
CALCULATE ( SUM ( Sales[Amount] ), ALLEXCEPT ( Sales, Sales[Region] ) )
```

ALLEXCEPT, per Microsoft, "[removes all context filters in the table](https://learn.microsoft.com/en-us/dax/allexcept-function-dax) except filters that have been applied to the specified columns." Read the two descriptions side by side. They are not the same sentence.

## FIXED has a list of filters it keeps. ALLEXCEPT has a table it clears.

Tableau's rule is a list: context filters, data source filters, extract filters survive, everything else goes. It does not care which field a filter is on.

DAX has no view and no filter types. Everything is a filter on a column, whether it came from a slicer, a visual, a row, or the report page. ALLEXCEPT clears the filters on the table you name, and that table is bigger than it looks. Microsoft's relationships page describes how a table is [expanded](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-relationships-understand) to take in the tables it looks up to through ordinary relationships. ALLEXCEPT clears all of that, then keeps the columns you listed.

So take a model where `Sales` relates many-to-one to a `Product` table and the report has a slicer on `Product[Category]`. In the Tableau workbook that was a regular dimension filter, so FIXED ignored it. In Power BI, `ALLEXCEPT ( Sales, Sales[Region] )` clears it too, because `Product` is part of the expanded `Sales` table. So far the two agree, as long as Region is on the visual, or filtered to a single value. Group the visual by State alone and they can split. FIXED still computes by region. ALLEXCEPT keeps only the Region filter it finds. With none, it returns every region's sales. With two regions picked in a slicer, every state shows the two added together. `CALCULATE ( SUM ( Sales[Amount] ), REMOVEFILTERS ( Sales ), VALUES ( Sales[Region] ) )` handles both cases, and it needs the same testing as the rest.

Now make that Category filter a context filter in Tableau. FIXED honors it. ALLEXCEPT still throws it away. The Tableau number moved because someone promoted a filter, and nothing in your measure knows that happened.

## Two places the numbers drift

**A filter Tableau treated as context.** FIXED honors it, so the measure has to keep it. You can add the column to the list you keep, `ALLEXCEPT ( Sales, Sales[Region], 'Product'[Category] )`, or you can drop ALLEXCEPT and name only what you want gone with REMOVEFILTERS. Adding the column only matches while Category is not also on the visual, because ALLEXCEPT keeps a row header's filter as readily as a slicer's. Microsoft's CALCULATE page says to use REMOVEFILTERS for removing filters if your tool supports it. Before you translate anything, list which filters in the workbook are context filters. Each one needs its own decision in DAX.

**A filter that arrives across a limited relationship.** Many-to-many relationships, and relationships that cross source groups in a composite model, are limited, and Microsoft says table expansion never happens for them. A filter that reaches `Sales` that way survives `ALLEXCEPT ( Sales, ... )`. In Tableau, FIXED would have ignored it if it was a regular dimension filter. Name that table in REMOVEFILTERS.


## How I would test it

I have not run these two engines against each other, because I have no Tableau instance to do it on. I ran the DAX on [DAX.do](https://dax.do/), SQLBI's sample model. What FIXED does comes from Tableau's documentation. Do not take it from me. Take one FIXED calculation from a workbook people trust and run this:

1. Record the value with no filters.
2. Apply one dimension filter on a field in the same table as the FIXED dimension. Record it.
3. Apply one filter on a field from a related table. Record it.
4. Apply one on the FIXED dimension itself, picking a single value. With Region on the sheet these two should agree, which makes it a useful sanity check on your test setup. Then pick two values and group without Region.
5. If the workbook uses context filters, add one and record it.

Run the list once for each way the sheet groups the number, including one without Region and one grouped by the field you filtered. A translation can pass with Region on the visual and fail when grouped by State.

Do it in Tableau, then in Power BI, and compare the rows. A migration that has a five-row table like this for every FIXED expression has a parity report. A migration that does not has an assumption, and [parity](/insights/proving-parity/) is where assumptions go to be found. The same applies when a converter quotes a percentage of calculations translated: a FIXED that becomes valid DAX has not necessarily kept its numbers, which is part of why [those percentages deserve a question about what they measure](/insights/tableau-converter-claims-compared/). For the sibling problem, calculations that live in the view and not the model, see [Tableau table calculations live in the view. DAX measures live in the model.](/insights/tableau-table-calculations-live-in-the-view/)

If your workbooks are headed for Power BI, the [Tableau calculations to DAX guide](/migration-guides/tableau-to-power-bi/) maps the functions and our [Tableau to Power BI migration](/tableau-to-power-bi/) page describes how we handle the rest. The same trap exists on the Domo side, and I wrote it up in [Beast Mode FIXED to DAX: where it bites](/insights/beast-mode-fixed-to-dax/).

The translation is one line. The decision about which filters count is the work.

*Updated 2026-12-23: an earlier version said ALLEXCEPT on Sales leaves a filter on a related Product table in place. It clears it when the relationship is an ordinary many-to-one. The drift to watch first is Tableau's context filters.*

*Updated 2026-12-24: added the case where the visual is not grouped or filtered by Region, and the limit of adding a column to ALLEXCEPT.*

*Updated 2026-12-27: the test now repeats for each grouping of the sheet.*

*Updated 2026-12-29: ran the DAX. With Region filtered but not on the visual, ALLEXCEPT matches FIXED only when one region is picked. With two picked, it adds them together.*
