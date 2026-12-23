---
title: "Tableau's FIXED is not ALLEXCEPT"
heading: "Tableau's FIXED is not <em>ALLEXCEPT</em>."
description: "FIXED ignores most filters in a Tableau view. The usual DAX translation, ALLEXCEPT, ignores a different set. Here is where they split and how to test it."
author: amy-loomis
image: /assets/img/og/tableau-fixed-is-not-allexcept.png
date: 2026-12-08 07:30:00 -0500
last_modified_at: 2026-12-09 12:01:25 -0500
---

Ask anyone who has moved a Tableau workbook to Power BI how they translated a FIXED level of detail expression and you will hear the same answer. CALCULATE with ALLEXCEPT. It is a good answer. It is also right often enough that people stop checking it.

Here is the Tableau side. `{ FIXED [Region] : SUM([Sales]) }` computes sales per region "without reference to the view level of detail", in Tableau's words. It ignores most of what you do to the view. Tableau's documentation says FIXED expressions "ignore all the filters in the view other than context filters, data source filters, and extract filters."

And here is the usual DAX:

```dax
Region Sales =
CALCULATE ( SUM ( Sales[Amount] ), ALLEXCEPT ( Sales, Sales[Region] ) )
```

ALLEXCEPT, per Microsoft, "removes all context filters in the table except filters that have been applied to the specified columns." Read the two descriptions side by side. They are not the same sentence.

## FIXED has a list of filters it keeps. ALLEXCEPT has a table it clears.

Tableau's rule is a list: context filters, data source filters, extract filters survive, everything else goes. It does not care which field a filter is on.

DAX has no view and no filter types. Everything is a filter on a column, whether it came from a slicer, a visual, a row, or the report page. ALLEXCEPT clears the filters on one table, the one you name as its first argument. It does not say anything about the others.

So take a model where `Sales` relates to a `Product` table and the report has a slicer on `Product[Category]`. In the Tableau workbook that was a regular dimension filter, so FIXED ignored it. In Power BI, the slicer filters `Product`, which in turn filters `Sales` through the relationship. `ALLEXCEPT ( Sales, Sales[Region] )` clears filters on `Sales` columns. I read the documentation to mean the slicer on `Product` is still there, and so the measure that was supposed to ignore it does not. That is my reading, not a quoted statement, which is the reason to test it.

## Two places the numbers drift

**A slicer on another table.** As above. The fix is to name what you want ignored. `REMOVEFILTERS ( Product )` inside the same CALCULATE clears the product table's filters. Microsoft's CALCULATE page recommends REMOVEFILTERS over the ALL family when your tool supports it.

**A filter Tableau treated as context.** If the workbook uses context filters, FIXED honors them, so the measure must keep a matching filter in DAX. Before you translate anything, list which filters in the workbook are context filters. Each one needs its own decision in DAX.


## How I would test it

I have not run these two engines against each other. I have no Tableau or Power BI instance to do it on, so everything above comes from the vendors' documentation and from reading it carefully. Do not take it from me. Take one FIXED calculation from a workbook people trust and run this:

1. Record the value with no filters.
2. Apply one dimension filter on a field in the same table as the FIXED dimension. Record it.
3. Apply one filter on a field from a related table. Record it.
4. Apply one on the FIXED dimension itself. These two should agree, which makes it a useful sanity check on your test setup.
5. If the workbook uses context filters, add one and record it.

Do it in Tableau, then in Power BI, and compare the five rows. A migration that has a five-row table like this for every FIXED expression has a parity report. A migration that does not has an assumption, and [parity](/insights/proving-parity/) is where assumptions go to be found. The same applies when a converter quotes a percentage of calculations translated: a FIXED that becomes valid DAX has not necessarily kept its numbers, which is part of why [those percentages deserve a question about what they measure](/insights/tableau-converter-claims-compared/). For the sibling problem, calculations that live in the view and not the model, see [Tableau table calculations live in the view. DAX measures live in the model.](/insights/tableau-table-calculations-live-in-the-view/)

If your workbooks are headed for Power BI, the [Tableau calculations to DAX guide](/migration-guides/tableau-to-power-bi/) maps the functions and our [Tableau to Power BI migration](/tableau-to-power-bi/) page describes how we handle the rest. The same trap exists on the Domo side, and I wrote it up in [Beast Mode FIXED to DAX: where it bites](/insights/beast-mode-fixed-to-dax/).

The translation is one line. The decision about which filters count is the work.
