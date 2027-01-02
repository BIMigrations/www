---
title: "Domo's NULL is not Power BI's BLANK"
heading: "A gap in Domo can turn into a <em>number</em> in Power BI."
description: "Beast Mode authors guard against NULL with IFNULL. DAX often treats BLANK like zero, so a literal port can turn an empty cell into a number."
author: amy-loomis
image: /assets/img/og/domo-null-is-not-power-bi-blank.png
date: 2026-12-29 07:55:00 -0500
last_modified_at: 2027-01-02 08:04:55 -0500
---

Anyone who has built Beast Modes for a few years has a reflex. Before you add two columns, you wrap each one in `IFNULL(col, 0)`. Domo's own FAQ teaches it: its answer to "How do I deal with NULL values when adding columns?" is to convert the NULLs to zero with IFNULL before you sum. The reflex exists because a missing value can spoil a calculation, and you learned it by getting a blank card once.

DAX authors have a different habit, because DAX is more forgiving. Which is the problem when you translate. The guarded formulas tend to survive the trip, as long as the translator keeps the guards. The unguarded ones, where a gap was allowed to show as a gap, can quietly change what they say.

My position: the null handling is the first thing to test in a Beast Mode to DAX translation, and the test rows should be the incomplete ones.

## What Domo asks of you

Two pieces of Domo's [Beast Mode FAQ](https://www.domo.com/docs/s/article/360043430053) matter here.

The first is the IFNULL advice above, which the FAQ gives for summing a column with NULLs in it. The second is how to divide safely. The FAQ's pattern is:

```
CASE WHEN IFNULL(`value2`,0) = 0 THEN 0 ELSE `value1` / `value2` END
```

Read that closely. When the divisor is missing or zero, the answer is 0. Not empty, 0. And the FAQ also notes that a CASE with no ELSE returns NULL when nothing matches.

What the FAQ does not spell out is the difference between a row and a column. In standard SQL, arithmetic on one row with a NULL in it returns NULL, while `SUM` skips the NULLs and adds what is left. A `SUM` with nothing at all to add is NULL. Which of those your card relies on depends on how the Beast Mode was written. I have not run any of it in Domo, so check the Beast Mode side in your own instance before you rely on it. The difference between plain SQL and DAX you can [run yourself](#run-it-yourself) on two rows.

## What DAX does instead

Microsoft's [BLANK page](https://learn.microsoft.com/en-us/dax/blank-function-dax) says it plainly: blanks are not equivalent to nulls, and DAX uses blanks for database nulls and for blank cells in Excel. SQLBI's [article on blank handling](https://www.sqlbi.com/articles/blank-handling-in-dax/) says the same thing from the other side: it is not like the special null value in SQL.

Its table of results is worth keeping next to your desk:

| Expression | Result |
|---|---|
| `BLANK() + 4` | 4 |
| `BLANK() - 4` | -4 |
| `BLANK() + BLANK()` | Blank |
| `BLANK() - BLANK()` | Blank |
| `BLANK() * 4` | Blank |
| `BLANK() / 4` | Blank |
| `4 / BLANK()` | Infinity |
| `BLANK() / BLANK()` | Blank |
| `BLANK() = 0` | True |

Look at the pattern. Addition and subtraction treat a blank as zero when the other side has a value, and stay blank when both sides are empty. Multiplying a blank, or dividing it, gives a blank. A number divided by a blank gives infinity. The rules are not one rule, so you cannot hold a single mental model of "blank acts like zero" or "blank acts like null". Microsoft's [operator reference](https://learn.microsoft.com/en-us/dax/dax-operator-reference) adds the comparison side: every comparison operator except `==` treats BLANK as equal to 0, so `[Column] = 0` is true when the column is zero or blank.

## Seven places the same formula can disagree

**Math inside a sum.** I would check this one first. Take `SUM(Price * Qty - Discount)` and two rows: one sold at 10 with a discount of 4, one sold at 7 with no discount recorded, quantity 1 on both. In standard SQL the second row works out to NULL, `SUM` skips it, and the answer is 6. The DAX that looks like its twin, `SUMX(Sales, Sales[Price] * Sales[Qty] - Sales[Discount])`, subtracts the blank as if it were zero and returns 13. So does subtracting one total from another. To get 6, guard inside the row:

```
SUMX(
    Sales,
    IF(
        ISBLANK(Sales[Price]) || ISBLANK(Sales[Qty]) || ISBLANK(Sales[Discount]),
        BLANK(),
        Sales[Price] * Sales[Qty] - Sales[Discount]
    )
)
```

A guard wrapped around the finished total cannot do this, because by then the row has been counted. Thirteen may well be what the business meant. Someone still has to decide, if the old card has been showing 6.

**An average.** Do not drop an IFNULL on the theory that DAX treats blank as zero anyway. Averaging does not. `AVG(IFNULL(score, 0))` over one score of 8 and one missing score is 4. DAX's [AVERAGE](https://learn.microsoft.com/en-us/dax/average-function-dax) does not count the blank row, so on the raw column it gives 8. `AVERAGEX(Sales, COALESCE(Sales[score], 0))` keeps the 4.

**A variance.** Picture a card showing this year minus last year, per product. A product launched this year has no prior-year row. Write the Beast Mode as one conditional sum minus another, with no `ELSE` and no IFNULL, and in standard SQL the second sum has nothing to add. The cell is empty, and the person reading it understands there is nothing to compare. Translate it as `[This Year] - [Last Year]` and, per the table, the blank behaves as zero. The new product now shows its entire revenue as growth. Nothing errored. The number is simply a different statement.

**A margin built from a product.** `BLANK() * 4` is blank, but `BLANK() + 4` is 4. So a calculation that mixes adding and multiplying can come out as a number on one row and empty on the next, depending on which term was missing, and you cannot tell from the formula alone whether that matches the Domo card.

**A ratio.** The Domo pattern above returns 0 when the divisor is missing. DAX's [DIVIDE function](https://learn.microsoft.com/en-us/dax/divide-function-dax) returns BLANK by default on division by zero, and returns whatever constant you give it as a third argument. Both are reasonable. They are not the same, and a card showing 0 reads differently from a card showing nothing. A number over a blank with the plain slash operator gives infinity, per SQLBI, which is a third answer. Decide which one the original card meant.

**An equality test.** A Beast Mode that checks `col = 0` against a NULL does not match in SQL. In DAX, `[col] = 0` matches a blank. If that test drives a CASE branch or a flag, rows move between branches. Use `==` when you mean "actually zero", or test for blank directly with `ISBLANK`. In a row-level security rule this decides who sees the row: `[col] = 0`, `[col] < 3` and `[col] <> 5` all let a blank through. The [mapping guide](/migration-guides/domo-to-power-bi/) has the guard.

Look hardest at the negatives. On a row with no status, `status NOT IN ('Closed', 'Void')`, `status NOT LIKE 'Closed%'` and `status <> 'Closed'` are [not true in SQL](https://dev.mysql.com/doc/refman/8.4/en/comparison-operators.html), so a filter built on any of them drops the row. I ran the DAX versions, `NOT [Status] IN {"Closed", "Void"}`, `NOT CONTAINSSTRING([Status], "Closed")` and `[Status] <> "Closed"`, on [DAX.do](https://dax.do/), and all three kept it. Put `NOT ISBLANK([Status]) &&` in front if the old card left it out.

**Two columns.** The strict operator helps against a number you typed. It does not help when both sides are columns. Take `CASE WHEN actual >= target THEN 'Hit' ELSE 'Miss' END` over six pairs of actual and target: both missing, missing and 5, missing and -5, 5 and missing, 0 and missing, 10 and 8. In standard SQL only the last is a Hit, because a comparison with NULL is not true ([run here on SQL Server](https://dbfiddle.uk/PE82il_Z)). The plain DAX port calls five of the six a Hit, including the row with neither number. `==` is no way out, since two blanks are strictly equal. And `<>` marks four of the six as different where SQL marks one.

Test both columns before comparing them. This query shows the two versions side by side in DAX.do:

```
DEFINE
    TABLE Goals = DATATABLE(
        "Actual", INTEGER, "Target", INTEGER,
        { { BLANK(), BLANK() }, { BLANK(), 5 }, { BLANK(), -5 }, { 5, BLANK() }, { 0, BLANK() }, { 10, 8 } }
    )
EVALUATE
ADDCOLUMNS(
    Goals,
    "Unguarded", IF(Goals[Actual] >= Goals[Target], "Hit", "Miss"),
    "Guarded", IF(
        NOT ISBLANK(Goals[Actual]) && NOT ISBLANK(Goals[Target]) && Goals[Actual] >= Goals[Target],
        "Hit",
        "Miss"
    )
)
```

If the condition is negated, keep the two `ISBLANK` tests outside the `NOT`, or the guard is negated along with it.

## Run it yourself

Two rows are enough. Both have a quantity of 1. The first has a price of 10, a discount of 4 and a score of 8. The second has a price of 7, and its discount and score are missing.

- **Sum of price × quantity − discount.** SQL says 6. DAX says 13, or 6 with the row guard.
- **Average score, column as stored.** Both say 8.
- **Average score, missing counted as zero.** Both say 4.
- **Rows where discount = 0.** SQL finds none. DAX finds one.

The SQL, which gave the same answers on [PostgreSQL 18](https://dbfiddle.uk/9IY4mrDg) and [SQL Server 2022](https://dbfiddle.uk/D4fkYSTt):

```
WITH NullTest AS (
    SELECT 10 AS price, 1 AS qty, 4 AS discount, 8 AS score
    UNION ALL
    SELECT 7, 1, NULL, NULL
)
SELECT
    SUM(price * qty - discount) AS unguarded,
    AVG(score) AS average_raw,
    AVG(COALESCE(score, 0)) AS average_zero_filled,
    COUNT(CASE WHEN discount = 0 THEN 1 END) AS rows_with_zero_discount
FROM NullTest;
```

The DAX, which you can paste into [DAX.do](https://dax.do/), SQLBI's free online sandbox, where I ran it:

```
DEFINE
    TABLE NullTest = DATATABLE(
        "Price", INTEGER, "Qty", INTEGER, "Discount", INTEGER, "Score", INTEGER,
        { { 10, 1, 4, 8 }, { 7, 1, BLANK(), BLANK() } }
    )
EVALUATE
ROW(
    "Unguarded", SUMX(NullTest, NullTest[Price] * NullTest[Qty] - NullTest[Discount]),
    "Guarded", SUMX(
        NullTest,
        IF(
            ISBLANK(NullTest[Price]) || ISBLANK(NullTest[Qty]) || ISBLANK(NullTest[Discount]),
            BLANK(),
            NullTest[Price] * NullTest[Qty] - NullTest[Discount]
        )
    ),
    "Average raw", AVERAGE(NullTest[Score]),
    "Average zero filled", AVERAGEX(NullTest, COALESCE(NullTest[Score], 0)),
    "Rows with zero discount", COUNTROWS(FILTER(NullTest, NullTest[Discount] = 0))
)
```

*Updated January 1, 2027: added the queries above and their results, and later that day the case of two columns compared with each other. The argument of the post has not changed. January 2: added the row-level security case and the negated filters.*

## What I would do

Go through each translated measure and ask one question of every input: if this were missing, what should the card say? Often the honest answer is "nothing," and then the DAX needs an explicit guard so that a blank input gives a blank result, rather than letting the operator fill it in. Sometimes the answer is "zero," and then say so with `COALESCE`, or with `DIVIDE`'s third argument when the problem is a missing or zero divisor (it does nothing for a missing numerator). Either way the reader of the formula can see the decision. Either way the choice is written down, which it never was while the engine made it for you.

If your model queries the source through DirectQuery, run the same test rows in that mode too, and do not assume the table above carries over.

Then change what you test. A parity sample of complete rows will pass every one of these cases, because the cases only appear when something is missing. Add rows to the sample where each input is missing in turn, the new product, the unassigned region, the account with no prior year, and compare old to new. This is the same discipline as [proving parity](/insights/proving-parity/), applied to the rows people forget to include.

The same applies if you are evaluating a converter. Ask what it does with a missing input in a subtraction and in a division, and ask to see the output. The [checklist for testing an automated Domo migration](/insights/test-an-automated-domo-migration/) lists what a proof of concept should hit. Add this to it, and hold every vendor to it, including us.

The [Domo to Power BI migration](/domo-to-power-bi/) is mostly a translation of intent. Most of the intent is in the formula. A little of it is in what the old engine did when the data was missing, and nobody wrote that part down because nobody had to.
