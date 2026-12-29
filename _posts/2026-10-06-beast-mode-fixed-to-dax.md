---
title: "Beast Mode FIXED to DAX: where it bites"
heading: "Beast Mode FIXED to DAX, <em>honestly.</em>"
description: "Domo FIXED functions look like they map straight onto DAX CALCULATE. Here is where the translation changes the number, and how to catch it before cutover."
author: amy-loomis
image: /assets/img/og/beast-mode-fixed-to-dax.png
last_modified_at: 2026-12-28 13:08:15 -0500
---

A Domo Beast Mode that uses FIXED is the one most likely to look right after migration and be wrong. It returns a number. The number is plausible. It just answers a slightly different question than the old card did.

The reason is that FIXED and DAX describe the same idea from opposite ends. FIXED says "compute this at a grain I name, whatever the card is grouped by." DAX says "start from whatever filters are in play, then tell me which ones to drop." Translate one into the other mechanically and you get the same formula shape with a different meaning.

## What FIXED actually *says*

Domo's documentation describes [FIXED functions as level of detail expressions](https://www.domo.com/docs/s/article/4408174643607): they calculate against the DataSet rather than row by row, and they need two aggregations, because you are aggregating over an aggregated expression. The documented forms are:

```
SUM(SUM(`Total Sales`) FIXED ())                 total for the whole DataSet
SUM(SUM(`Total Sales`) FIXED (BY `Region`))      total per region
MAX(SUM(`Total Sales`) FIXED (ADD `City`))       card grain plus city
... FIXED (REMOVE `City`)                        card grain minus city
```

The first two are the ones people reach for, usually to build a share of total: this region's sales divided by all sales.

## The DAX version, and the part that *changes*

The tidy translation of a share of total looks like this:

```dax
Region share =
DIVIDE(
    SUM(Sales[Total Sales]),
    CALCULATE(SUM(Sales[Total Sales]), ALL(Sales))
)
```

`ALL(Sales)` removes every filter on the Sales table and on the tables it looks up to, including the ones a report reader sets in a slicer. Whether the Domo card did the same is written in the Beast Mode itself, if you know where to look. Domo's FIXED functions take an optional filter argument: `FILTER NONE` ignores every filter on the card, `FILTER ALLOW` ignores all but the fields you list, and `FILTER DENY` applies all but the fields you list. Domo's documentation says that when you do not set the filter logic, all filters are applied.

So the check is per card. A FIXED expression with no filter argument computed its denominator from the filtered data, and `ALL` will make the new denominator the unfiltered total. Under any filter, the shares now come out too small. Nothing errors. The percentages simply stop adding up to 100. A FIXED expression with `FILTER NONE` is the opposite case: `ALL` is the faithful translation there, and `ALLSELECTED` would be the mistake.

The fix is usually `ALLSELECTED` or `ALLEXCEPT`, and the choice is a decision about intent, not syntax. That is why I'd argue this pattern should never be converted without a person looking at the card's filters first.

## Two smaller ways it goes *wrong*

**Division by zero.** `DIVIDE(numerator, denominator)` [returns BLANK when the denominator is zero](https://learn.microsoft.com/en-us/dax/divide-function-dax), and you can pass an alternate result as a third argument, though it has to be a constant. Missing inputs behave differently again, which I cover in [Domo's NULL is not Power BI's BLANK](/insights/domo-null-is-not-power-bi-blank/). If the old Beast Mode produced a zero or an error in that case, the visual now shows an empty cell, or [drops the row altogether](https://learn.microsoft.com/en-us/power-bi/create-reports/desktop-show-items-no-data). Check what the source returns for empty groups, then choose the alternate result on purpose.

**ADD and REMOVE.** These are relative to the card's own grain, so the same Beast Mode means different things on different cards. DAX can work relative to the visual too, with an iterator over `VALUES` for ADD, or `ALLSELECTED` on the dropped column for REMOVE. Whether one measure is enough depends on how each card used it, so test it against every card, and expect that a shared Beast Mode will sometimes become several measures.

## How to *catch* it

Don't review these by eye. Pick the slices the card is actually used with: the default view, each page filter combination, and one slice that returns almost nothing. Run the old card and the new measure against each and compare. For a share of total written with no filter argument, include a check that the shares sum to 1 at every slice. That single assertion catches the `ALL` problem on the first filtered run. With `FILTER NONE` the shares are not meant to sum to 1 under a filter, so compare against the old card instead.

The [Beast Mode to DAX mapping guide](/migration-guides/domo-to-power-bi/) covers how the rest of a Domo estate maps, including [a starting DAX form for common Beast Mode functions](/migration-guides/domo-to-power-bi/#beast-mode-functions-in-dax). Tableau has a FIXED of its own, and its usual DAX translation ignores a different set of filters: see [FIXED is not ALLEXCEPT](/insights/tableau-fixed-is-not-allexcept/). This is the same approach behind [proving parity](/insights/proving-parity/) after any migration, and it is where a [Domo to Power BI migration](/domo-to-power-bi/) spends more of its time than the formula count suggests. Our automated migration tool converts the bulk of an estate. The cards that need a human decision, like these, are worth writing down in [open specifications](/open-specifications/) so the intent survives the next platform change.

*Updated 2026-10-28: added the FILTER NONE, FILTER ALLOW and FILTER DENY arguments, which are where a FIXED expression records how it treats card filters. Updated 2026-12-23: ALL(Sales) also clears filters on the tables Sales looks up to.*

*Updated 2026-12-24: corrected how ADD and REMOVE can be written in DAX, and limited the sum-to-1 check to shares with no filter argument.*
