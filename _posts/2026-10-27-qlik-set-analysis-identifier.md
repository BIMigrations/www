---
title: "Qlik's {1} ignores selections, not the axis"
heading: "Set analysis edits the <em>selection.</em> CALCULATE can edit the axis too."
description: "Qlik set analysis to DAX looks like a one-to-one swap until a set sits under a chart axis. Where {1} and a plain modifier change meaning, and how to test it."
author: amy-loomis
image: /assets/img/og/qlik-set-analysis-identifier.png
last_modified_at: 2026-12-28 15:04:54 -0500
---

Here is a Qlik measure that migrates badly while looking like the easiest thing in the app: `Sum({1} Sales)`. Put it in a chart by region and it returns each region's sales, ignoring whatever the user has selected. Qlik's documentation puts it as total sales "[disregarding selections but not the dimension](https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/ChartFunctions/SetAnalysis/set-identifiers.htm)."

Port it the way most checklists say to, as `CALCULATE(SUM(Sales[Amount]), ALL(Sales))`, and the visual shows the grand total on every row, even when Region sits in its own table with an ordinary relationship to Sales. Nothing in the Qlik expression warns you.

## What does a set expression actually have?

Two layers. The first is the identifier, which names a starting set of records. `1` is every record in the app, `$` is the current selection, `$1` is the previous selection, and a bookmark name points at a saved one. The second is the modifiers in angle brackets, which edit that set: `{$<Year={2021}>}` means the current selection with Year changed to 2021.

Then the chart does its own thing. Each row of a chart is a dimension value, and the aggregation runs over the set intersected with that value. Selections, set, dimension: three separate inputs.

Power BI has one input. A slicer, a row header and a column header all arrive as filters on the same filter context, and `CALCULATE` edits that context. Microsoft's description of the filter modifiers shows how it thinks about the job: `REMOVEFILTERS` and `ALL` work on columns or tables, `ALLEXCEPT` removes everything but the columns you name, `KEEPFILTERS` adds a filter without removing the existing ones on the same column. None of them is described in terms of where a filter came from.

That is the whole migration problem in one sentence. Qlik lets you say "ignore the selections." DAX makes you say which columns.

## Where does it change meaning?

Three places, none of them exotic.

**`{1}` under an axis.** Qlik drops the selections and keeps the axis. `ALL(Sales)` drops both. It clears Sales and every table Sales looks up to through ordinary relationships, so moving Region into its own dimension table does not save you. The safe version names what to clear: `REMOVEFILTERS` on the columns the slicers use, or `ALLEXCEPT` with the columns the visual groups by. `ALLEXCEPT` names what to keep, so a slicer on one of those columns still applies. Both need someone to decide which columns those are. Neither works for the ordinary case of a chart by Region with a Region slicer beside it: `REMOVEFILTERS` on Region clears the row too, so every row shows the total, and `ALLEXCEPT` keeps the slicer. The axis and the slicer are filters on one column, and these functions cannot tell them apart. If everything in that visual should ignore the slicer, turn off the slicer's interaction with it. If not, treat it as a modeling change and test it.

**A plain modifier under an axis.** `{$<Year={2021}>}` replaces the Year selection. The direct DAX translation, `CALCULATE(SUM(Sales[Amount]), 'Date'[Year] = 2021)`, replaces the Year filter too, and Microsoft's documentation says that when the column is already in the filter context, the existing filters "[are overwritten by the new filters](https://learn.microsoft.com/en-us/dax/calculate-function-dax)." Put Year on the axis and every row shows 2021. If the Qlik chart behaves the other way for your measure, the one that respects the axis, the DAX that matches it is `KEEPFILTERS('Date'[Year] = 2021)`. That also keeps a Year slicer, which the Qlik set would override, so put Year on the axis and select a different year when you test. I have only Qlik's sentence about `{1}` to go on, so run this case against your own app and compare before you pick.

**`ALLSELECTED` as a stand-in.** It is the function people reach for, because the name sounds like selections. Microsoft's definition is close to the reverse of `{1}`: it ignores filters applied inside the query (the rows and columns of the visual) and keeps filters that come from outside it, such as slicers. Qlik's `{1}` drops the selections and keeps the axis. `ALLSELECTED` drops the axis and keeps the slicers. It has a proper use, visual totals and percent of visible total. It is not the translation of `{1}`.

One more category has no clean target. Set operators can build sets like `{1-$}`, everything except the current selection. Qlik's own documentation says a set like that cannot always be defined by a selection, and that a measure built on it cannot always be attributed to the right dimension value when the data model has many tables. If the source behavior is that loosely defined, a literal port will not be exact either. Rewrite those from the business question, not the expression.

## How do you test it?

Not on a clean app. This is the part I would underline. With nothing selected, `{1}` and `{$}` return the same records, so an unfiltered comparison between the Qlik chart and the Power BI visual can pass even when the translation is wrong. Some differences only show once someone picks a value.

Build the test around that:

1. List every measure with a set expression. Record the identifier, the fields it modifies, and every chart where it is used with its dimensions.
2. For each, pick a selection that should matter (a region, a year, a product line) and one that should not.
3. Export the Qlik chart grouped by its real dimensions, with the selection on. Do the same from Power BI with the equivalent slicer on.
4. Compare cell by cell, not by grand total. A total can match while every row is off, because rows that are wrong in opposite directions cancel.

That is the argument in [proving parity after a BI migration](/insights/proving-parity/), applied to one construct. The same habit catches the calculation differences in [Tableau table calculations](/insights/tableau-table-calculations-live-in-the-view/), where the problem is also that the meaning lived in the view, not the formula.

Our [Qlik to Power BI guide](/migration-guides/qlik-to-power-bi/) says simple set expressions translate directly to `CALCULATE`, and for a simple modifier that is mostly true, provided you test it under the axis and against a slicer. The identifier and the axis are the part that is not direct, and they are the part to put in the plan. The guide also has [a starting DAX form for the common sets](/migration-guides/qlik-to-power-bi/#set-analysis-in-dax). The [Qlik platform page](/platforms/qlik/) lists what else needs care.

Qlik's model lets a user say "ignore my selections." Power BI makes you name the columns. The names are the work. The data layer under the app is the other half of a Qlik move: [Power BI has no QVD](/insights/power-bi-has-no-qvd/), so decide who owns it first.

*Updated 2026-12-23: an earlier version said ALL(Sales) leaves a filter on a related Region table alone. It does not. With an ordinary relationship every row shows the grand total.*

*Updated 2026-12-24: added that ALLEXCEPT still applies a slicer on any column it names.*

*Updated 2026-12-24: added that KEEPFILTERS also respects a Year slicer, and that an unfiltered comparison can catch some errors but not all.*

*Updated 2026-12-27: added the case where the same column is on the axis and in a slicer.*
