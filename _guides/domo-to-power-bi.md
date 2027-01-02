---
title: "Domo to Power BI Mapping: Beast Modes to DAX"
crumb: Domo to Power BI mapping
heading: "Domo to Power BI, <em>mapped.</em>"
description: How Domo DataSets, DataFlows, Beast Modes, cards and PDP policies map onto Power BI concepts, and the places a migration needs the most care.
from: Domo
to: Power BI
order: 1
faqs:
  - q: What does a Domo DataSet become in Power BI?
    a: "A table in a semantic model. Several related DataSets usually become one model with relationships, and a Domo card becomes a report visual. Power BI centers on the semantic model shared by many reports, so a good migration reshapes the estate around the model instead of copying cards one by one."
  - q: How do Beast Modes translate to DAX?
    a: "An aggregate Beast Mode becomes a DAX measure, and a row-level Beast Mode becomes a calculated column or, better, a column computed upstream (Direct Lake tables limit calculated columns). A formula that looks identical can give a different answer, because a Beast Mode is calculated in the query of each card that uses it and a DAX measure in the model's filter context. Parity-test every translated Beast Mode against the original card."
  - q: What replaces a Domo FIXED function in DAX?
    a: "Nothing matches directly. Domo's FIXED has four filter behaviors: a bare `FIXED (BY ...)` keeps every filter, `FILTER NONE` applies none, `FILTER ALLOW` applies only the fields you name, and `FILTER DENY` applies all except the fields you name. `ALLEXCEPT` and `ALLSELECTED` in DAX match none of the four exactly. For each FIXED Beast Mode, write down which behavior it had, then test with a filter on one dimension at a time."
  - q: How do Domo PDP policies map to Power BI row-level security?
    a: "Each Domo policy becomes a row-level security role, and a policy that filters two different columns becomes one role whose expression requires both. Domo treats separate policies as OR logic, and Power BI roles are additive. RLS filters only people who can't edit the model, so an All Rows member needs a decision, not a port. RLS also can't hide columns, which takes object-level security."
  - q: What replaces Domo apps, Workflows and embeds in Power BI?
    a: "None of them becomes part of a semantic model. Screens that take input go to Power Apps or to translytical task flows, automations to Power Automate, and embedded views to Publish to web, secure embed or Power BI embedded analytics, each with limits and license costs of its own. Inventory them separately from cards, with an owner and a decision to rebuild, replace or retire."
  - q: What happens to Magic ETL flows?
    a: "Heavy transformations belong upstream of the model, in warehouse SQL pipelines or Power Query. Dedupe steps need care: Remove Duplicates, Rank & Window and Group By all keep one row, and Domo's documentation does not say how ties resolve. Write the tiebreaker down before the flow is rebuilt as SQL."
last_modified_at: 2027-01-02 08:04:55 -0500
---

This guide is the detailed companion to our [Domo to Power BI migration](/domo-to-power-bi/) service. Domo and Power BI organize analytics differently. Domo keeps data preparation, calculations and visuals close together around each DataSet. Power BI centers on the semantic model: tables, relationships and measures shared by many reports. A good migration doesn't copy one into the other. It reshapes the estate around the model.

## Concept *mapping*

| Domo | Power BI | Notes |
|---|---|---|
| DataSet | Table in a semantic model | Several related DataSets usually become one model with relationships. |
| Connector | Data source or warehouse pipeline | Many teams land data in a warehouse first, then import. |
| Magic ETL | Warehouse SQL pipeline or Power Query | Heavy transformations belong upstream of the model. |
| SQL DataFlow | SQL model | Translated to your warehouse's SQL dialect. |
| DataSet view / DataFusion | SQL view or model table | Joins become model relationships where possible. |
| Beast Mode (aggregate) | DAX measure | Rewritten for filter context. |
| Beast Mode (row-level) | Calculated column, or a column upstream | Better computed before the model where possible. On Direct Lake, [calculated columns are limited](/insights/power-bi-storage-mode-before-migrating/). |
| Card | Report visual | Chart types are mapped to the nearest native visual. |
| Page / dashboard | Report page | Layout follows the dashboard definition. |
| Drill path | Hierarchy or drill-through | |
| Variables | Numeric range parameters, field parameters or disconnected tables | |
| PDP policy | Row-level security role | Tested role by role. |
| Alert | Data alert or subscription | |

## Where to take *care*

### Beast Modes and filter context

Beast Modes are calculated in the query of each card that uses them, including those [saved to the DataSet](https://domo.com/docs/s/article/360043429913) and shared by many cards. DAX measures are evaluated in the model's filter context, which spans related tables. A formula that looks identical can give a different answer. Every translated Beast Mode is parity-tested against the original card's results.

### Near-duplicate calculations

Large Domo instances often contain several copies of the same Beast Mode that have drifted apart. Pick one definition before migrating, rather than creating several DAX measures with confusingly similar names.

### Dedupe steps in Magic ETL

Remove Duplicates, Rank & Window and Group By all keep one row, and Domo's documentation does not say how ties resolve. Write the tiebreaker down before the flow is rebuilt as SQL, or a parity check can pass by luck. The reasoning is in [Magic ETL never told you which duplicate it kept](/insights/magic-etl-dedupe-tiebreaker/).

### Dates and fiscal calendars

Domo's fiscal calendar and date granularity settings should become an explicit date table in Power BI, marked as a date table and related to every fact table.

### DataSet grain

Domo cards often read wide, denormalized DataSets. In Power BI, reshaping these into facts and dimensions gives smaller models and simpler DAX. Check the grain before building relationships.

### Capital letters

Power BI's engine [ignores capitals](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types), so `Closed` and `CLOSED` are one value. I put 10 against the first and 20 against the second in a query on [DAX.do](https://dax.do/). A filter for `Closed` returned 30. So did `EXACT`, which is case-sensitive but had only one spelling left to look at. Nothing errors, and the grand total still matches.

Before you build, group each filtered text column by its lower-cased value and count the spellings, in a database that compares text case-sensitively. Spellings that mean the same thing can be merged, with the change written into your reconciliation. Spellings that mean different things need a column, made before the load, that tells them apart by more than capitals.

## Two translations that look simple and aren't

### FIXED functions and the filters they still obey

Domo documents FIXED functions as level of detail expressions: they calculate against the DataSet instead of row by row. What gets lost in translation is the filter rule. Domo's page says that if you don't set up filter logic, all filters are applied. Three arguments change that:

```
SUM(SUM(`Total Sales`) FIXED (BY `Region` FILTER NONE))
SUM(SUM(`Total Sales`) FIXED (BY `Region` FILTER ALLOW `Product Category`))
SUM(SUM(`Total Sales`) FIXED (BY `Region` FILTER DENY `State`))
```

`FILTER NONE` applies no card filters, `FILTER ALLOW` applies none except the fields you name, and `FILTER DENY` applies all except the fields you name. A bare `FIXED (BY ...)` is a fourth behavior: group at that level, but keep every filter.

DAX has its own pair of filter-removing functions, and neither matches any of the four. Microsoft says `ALLEXCEPT` "removes all context filters in the table except filters that have been applied to the specified columns", and that `ALLSELECTED` ignores filters applied inside the query while keeping filters that come from outside. So `ALLEXCEPT(Sales, Sales[Region])` is closer to `FILTER NONE` than to the default, and still not the same, because it keeps a filter on Region itself and clears filters on Sales and on the tables Sales looks up to through ordinary relationships. For each FIXED Beast Mode, write down which of the four behaviors it had, then test it with a filter on one dimension at a time. The longer version is in [Beast Mode FIXED to DAX](/insights/beast-mode-fixed-to-dax/).

Domo also lists three limits: FIXED works only on non-federated DataSets, it can't share a calculation with window functions, and a calculation containing it can't be used as a card or dashboard filter. Check which of your cards were built around those limits before you copy their shape.

### PDP policies, All Rows and who is exempt

Personalized Data Permissions and row-level security both filter rows by person. They disagree about who is exempt, how policies combine, and what happens to columns.

**Who sees everything.** Domo says DataSet owners and admins have access to all data, and the All Rows policy lets you give other people and groups the same. Power BI's rule is about who can edit the model: Microsoft documents that [RLS is not enforced for anyone with Write permission](https://learn.microsoft.com/en-us/power-bi/guidance/powerbi-implementation-planning-security-report-consumer-planning) on the semantic model, which covers workspace Admins, Members and Contributors, and anyone granted Write on the model itself. Viewers with Build permission are still restricted. So an All Rows member has no role to port. It becomes a decision: is this person a Viewer who needs a role that lets every row through, or a Contributor who can also edit the model? The second is the easier answer and usually the wrong one.

**Who sees nothing.** Domo says people not included in a PDP policy can't access the DataSet. Microsoft says users not assigned to any RLS role typically see no data. Both fail closed, which is good, but test it with a real account rather than reading it off the docs.

**How policies combine.** In Domo, separate policies on one DataSet are OR logic, and filters on two different columns within one policy are AND logic. In Power BI, a user can belong to more than one role and the roles are additive. The mapping follows: each Domo policy becomes a role, and a policy that filters two different columns becomes one role whose expression requires both. Getting this backwards gives people more rows or fewer rows than they had, with no error either way.

Roles also add up across the whole model, not one table at a time. If several DataSets share a model, a role that filters only sales and another that filters only HR can together show one person all of both. [Microsoft's guidance](https://learn.microsoft.com/en-us/power-bi/guidance/rls-guidance) is to aim for a single role that grants everything a user needs.

**Blank values in a role rule.** A role filter is DAX, and [every DAX comparison except `==` treats a blank as 0 or empty text](https://learn.microsoft.com/en-us/dax/dax-operator-reference). On [DAX.do](https://dax.do/), a row with no value passed `[Tier] = 0`, `[Tier] < 3`, `[Tier] <> 5`, `[Region] = ""` and `[Region] <> "West"`. In a role, that shows the viewer rows the rule looks like it hides, and a SQL filter written the same way would leave those NULL rows out. Use `==` or `IN` to match a zero or empty text exactly, and add `NOT ISBLANK ( [Tier] )` in front of `<`, `>` or `<>`. Then compare what the Domo policy showed for empty values with what the role shows.

**Dynamic rules.** Domo offers Simple PDP, assigned by group, and Dynamic PDP, driven by user attributes. The Power BI pattern for the second is a user-mapping table and `USERPRINCIPALNAME()`. Microsoft notes that Test as role uses your own identity, so check guests and other special accounts by signing in as them.

**Pipelines.** Domo applies PDP to DataFlows built on the DataSet, and says a DataFlow runs only if its owner is an admin with the right grant, owns the input, or is in All Rows. Domo's March 2026 announcement of PDP inputs in Magic ETL [does not match that help text](/insights/who-skips-pdp/), so test it in your instance. After migration the pipeline lives in the warehouse. For imported models, Microsoft says the security roles in the data source aren't used, so every rule that Domo enforced upstream has to be written again in the model or the warehouse, on purpose.

**Column masking.** Domo's column policies hide some or all of a column's values. Microsoft says RLS can't limit columns: if you can see a row, you see all its columns. Object-level security hides a column from a role, set up in TMDL view or an external tool such as Tabular Editor, and visuals that use it show a field-not-found message to those viewers. A card that used to show masked values becomes a card that errors. That is a design conversation with the data owner, not a mapping rule.

A parity test for security is a table: one real user for each policy, one owner, one admin, one All Rows member, one person in no policy, and one guest if you have them. Row count in Domo, row count in Power BI. They match or the cutover waits. Domo's DomoStats reports on row policies, their conditions and their assignments are a good place to build the inventory (they are marked beta).

## Beast Mode functions in *DAX*

Many function names carry over and the behavior underneath does not. In the tables, `x` stands for a column such as `Sales[Amount]`. A function that reads a whole column belongs in a measure. These are starting points read from both vendors' documentation, not run side by side in live instances, so parity-test each one. On 29 December 2026 most of the DAX was also run on SQLBI's [DAX.do](https://dax.do/) sandbox, with blank and negative inputs.

### Aggregates

| Beast Mode | Start with this DAX | Check this |
|---|---|---|
| `SUM(x)`, `MIN(x)`, `MAX(x)` | `SUM(x)`, `MIN(x)`, `MAX(x)` | Test under the same filters as the card. |
| `AVG(x)` | `AVERAGE(x)` | DAX skips blank cells and counts zeros. |
| `COUNT(x)` | `COUNT(x)` | DAX `COUNT` does not take TRUE/FALSE columns. Use `COUNTA` for those. |
| `COUNT(DISTINCT x)` | `DISTINCTCOUNTNOBLANK(x)` | `DISTINCTCOUNT` counts BLANK as one more value. Standard SQL's distinct count skips NULL. |
| `SUM(DISTINCT x)` | `SUMX(VALUES(x), x)` | Each value is added once, however many rows hold it. Confirm the card meant that. |
| `APPROXIMATE_COUNT_DISTINCT(x)` | `APPROXIMATEDISTINCTCOUNT(x)` | Microsoft gives an error rate of about 1.6% for Import and Direct Lake models, but [DAX Guide](https://dax.guide/approximatedistinctcount/) marks that support as a preview, and DAX.do rejected the function for its storage mode. Run it on your own model. If it fails there, use `DISTINCTCOUNTNOBLANK(x)`. |
| `STDDEV_POP(x)`, `VAR_POP(x)` | `STDEV.P(x)`, `VAR.P(x)` | These take a column only. For an expression, use `STDEVX.P` or `VARX.P`. |

### Math and logic

| Beast Mode | Start with this DAX | Check this |
|---|---|---|
| `ROUND(x)` | `ROUND(x, 0)` | DAX requires the number of digits. |
| `CEILING(x)` | `CEILING(x, 1)` | DAX needs a step. Domo lists `CEILING` and `FLOOR` with its aggregate functions, so see what the card shows before choosing what to round. |
| `FLOOR(x)` | `INT(x)` | `INT` rounds down, so -4.3 becomes -5. `FLOOR(x, 1)` returned -5 too on DAX.do, although [Microsoft's page](https://learn.microsoft.com/en-us/dax/floor-function-dax) says a negative `x` with a positive step errors. [DAX Guide](https://dax.guide/floor/) records that it works. A measure needs an aggregation inside, as in `INT(MIN(x))` or `CEILING(MAX(x), 1)`. |
| `MOD(x, n)` | `IF(n = 0, BLANK(), MOD(x, n))` | DAX gives the result [the sign of the divisor](https://learn.microsoft.com/en-us/dax/mod-function-dax). Run a negative value through both. The `IF` is there because [DAX `MOD` errors on a zero divisor](https://learn.microsoft.com/en-us/dax/mod-function-dax). |
| `a / b` | `DIVIDE(a, b)` | Returns BLANK on a zero divisor. If the card's guard showed 0, write `DIVIDE(a, b, 0)`. |
| `CASE WHEN ... END` | `SWITCH(TRUE(), ...)` | Give every branch [the same data type](https://learn.microsoft.com/en-us/dax/switch-function-dax). On DAX.do, a label in one branch and a raw number in `ELSE` ran as a measure and failed as a calculated column, with a Variant type error. Against a written value, test equality with `==`, and test `ISBLANK` before `<` or `>`, because DAX compares a blank as 0 where SQL would send a NULL to `ELSE`. Between two columns, test `ISBLANK` on both before any comparison: two blanks pass `=`, `==` and `>=`. |
| `x IN ('NY', 'TX')` | `x IN {"NY", "TX"}` | `IN` compares strictly, so a BLANK does not match 0 or an empty string. |
| `x NOT IN ('NY', 'TX')` | `NOT ISBLANK(x) && NOT x IN {"NY", "TX"}` | SQL drops a NULL row here. Without the first test [DAX.do](https://dax.do/) kept it. `x NOT LIKE '%TX%'` and `x <> 'NY'` need the same test. |
| `x LIKE '%TX%'` | `CONTAINSSTRING(x, "TX")` | [Matches anywhere and ignores case](https://learn.microsoft.com/en-us/dax/containsstring-function-dax), and reads `?` and `*` as wildcards. For "ends with NY", use `RIGHT(x, 2) = "NY"`. |
| `IFNULL(x, 0)` | `COALESCE(x, 0)` | On a measure, turning blanks into zeros can [fill a visual with empty groups](https://learn.microsoft.com/en-us/dax/best-practices/dax-avoid-converting-blank). |
| `NULLIF(a, b)` | `IF(a == b, BLANK(), a)` | DAX `=` [treats BLANK as equal to 0 and to an empty string](https://learn.microsoft.com/en-us/dax/dax-operator-reference), so it would blank a real 0 compared with a blank. `==` does not. |

### Text

| Beast Mode | Start with this DAX | Check this |
|---|---|---|
| `CONCAT(a, ' ', b)` | `a & " " & b` | DAX `CONCATENATE` takes only two arguments. `&` skips a missing part, where [MySQL's `CONCAT` returns NULL](https://dev.mysql.com/doc/refman/8.4/en/string-functions.html#function_concat). If the card does that, wrap it: `IF(OR(ISBLANK(a), ISBLANK(b)), BLANK(), a & " " & b)`. |
| `INSTR(x, 'e')` | `SEARCH("e", x, 1, 0)` | The arguments swap places. Without the final 0, [a miss is an error](https://learn.microsoft.com/en-us/dax/search-function-dax). `SEARCH` ignores case and `FIND` does not. With that 0, a blank `x` returns 0, not blank. |
| `SUBSTRING(x, 1, 3)` | `MID(x, 1, 3)` | Same argument order. |
| `LEFT(x, 3)`, `RIGHT(x, 3)`, `LENGTH(x)` | `LEFT(x, 3)`, `RIGHT(x, 3)`, `LEN(x)` | Spaces count toward the length. |
| `LOWER(x)`, `UPPER(x)` | `LOWER(x)`, `UPPER(x)` | The model [ignores case when it stores text](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types), so a column of results can come back with a different capitalization than the formula asked for. |
| `REPLACE(x, 'a', 'b')` | `SUBSTITUTE(x, "a", "b")` | DAX has a `REPLACE` too, but it replaces by position. [`SUBSTITUTE` is case-sensitive](https://learn.microsoft.com/en-us/dax/substitute-function-dax). |
| `TRIM(x)` | `TRIM(x)` | DAX also [reduces runs of spaces inside the text](https://learn.microsoft.com/en-us/dax/trim-function-dax) to one. Check any key used in a join. |

### Dates

| Beast Mode | Start with this DAX | Check this |
|---|---|---|
| `CURDATE()`, `NOW()` | `TODAY()`, `NOW()` | In the Power BI service, [`NOW` is in UTC](https://learn.microsoft.com/en-us/dax/now-function-dax) and `TODAY` returns the same date. In a calculated column it changes only at refresh. |
| `DATEDIFF(later, earlier)` | `DATEDIFF(earlier, later, DAY)` | The order flips. Domo's example puts the current date first; [DAX is positive when the second date is later](https://learn.microsoft.com/en-us/dax/datediff-function-dax). |
| `DATE_ADD(d, interval 12 day)` | `IF(ISBLANK(d), BLANK(), d + 12)` | Without the `IF`, a blank date turns into a date in 1900. For months use `EDATE(d, n)`, which stops at the end of a shorter month and [drops any time of day](https://dax.guide/edate/). |
| `LAST_DAY(d)` | `EOMONTH(d, 0)` | Returns a date for each row. Group the visual by it if the card grouped by month. |
| `MONTHNAME(d)`, `DAYNAME(d)` | `IF(ISBLANK(d), BLANK(), FORMAT(d, "mmmm"))`, and the same with `"dddd"` | The result is text and sorts alphabetically unless you set a sort column. Without the `IF`, a blank date becomes empty text, which `ISBLANK` misses and `COUNTA` counts. |
| `DATE_FORMAT(d, '%Y-%m')` | `IF(ISBLANK(d), BLANK(), FORMAT(d, "yyyy-mm"))` | The format codes differ, and a blank date needs the same `IF`. Keep the real date for sorting and arithmetic. |
| `DAYOFWEEK(d)` | `WEEKDAY(d)` | Both give 2 for a Monday by default. |
| `DAYOFYEAR(d)` | `IF(ISBLANK(d), BLANK(), DATEDIFF(DATE(YEAR(d), 1, 1), d, DAY) + 1)` | The `IF` keeps a blank date blank. |
| `WEEK(d, 11)` or `WEEK(d, 22)` | `WEEKNUM(d, return_type)` | The mode number does not carry over. Domo's reference says 11 starts the week on Sunday. [`WEEKNUM` 11 starts it on Monday](https://learn.microsoft.com/en-us/dax/weeknum-function-dax), and it lists no 22. Test a Sunday and the days around 1 January. |
| `YEAR`, `QUARTER`, `MONTH`, `DAY`, `HOUR`, `MINUTE`, `SECOND` | Same names | A fiscal calendar needs a date table. |

**Week numbers in 2027.** `WEEKNUM(d, 2)` and `WEEKNUM(d, 21)` both start the week on Monday, and they gave the same number for every date in 2026. In 2027 they differ on every date. [Return type 21 is the ISO week; return type 2 calls the week holding 1 January week 1](https://learn.microsoft.com/en-us/dax/weeknum-function-dax), so Monday 4 January 2027 is week 1 under 21 and week 2 under 2. I ran both on [DAX.do](https://dax.do/) for each year. A week column tested only against 2026 has not been tested for this. When the old card has data for 3 and 4 January, read both week numbers and match both. The 4th alone cannot tell a Sunday start from a Monday start: `WEEKNUM(d, 1)` and `WEEKNUM(d, 2)` both call it week 2. If the card shows 0 or 52 for 3 January, no `WEEKNUM` return type will reproduce it, and you need a calculated column.

The tables leave out Domo's sketch functions, `STR_TO_DATE` and most of the time-of-day arithmetic. Convert strings to real dates in Power Query or the warehouse, before the model. For why a gap can turn into a number, see [Domo's NULL is not Power BI's BLANK](/insights/domo-null-is-not-power-bi-blank/). The Beast Mode side of every function row comes from [Domo's functions reference](https://domo.com/docs/s/article/360043429933).

*Updated December 2026: several patterns now handle blanks and zero divisors. On 29 December the `FLOOR` and `SWITCH` notes were corrected, and notes were added on approximate counts, wildcards and blank text. On 31 December a note on week numbers in 2027 was added, and later that day extended to check 3 January too. On 1 January 2027 a line on cards showing week 0 or 52 was added, then one on comparing two columns, and then a blank guard on the three date-to-text functions. On 2 January a note on blank values in role rules was added, and then a row for `NOT IN`, `NOT LIKE` and `<>`. Later that day a section on capital letters was added.*

## Apps, forms, Workflows and *embeds*

Cards and DataSets are what people count. A Domo instance can also hold apps that take input, automations, upload jobs and views embedded in other people's websites. None of those turns into a semantic model. The closest Microsoft options are below, read from both vendors' documentation and not run side by side.

| In Domo | Where to look | Check before you promise it |
|---|---|---|
| [App Studio apps](https://www.domo.com/docs/s/article/000005295) | Report pages for the reading, [Power Apps](https://learn.microsoft.com/en-us/power-apps/maker/canvas-apps/powerapps-custom-visual) for screens that take input | The Power Apps visual passes at most 1,000 records to the app, can't filter the report or send data back to it, and isn't supported when you embed for your customers. An app that reads SQL Server uses a [premium connector](https://learn.microsoft.com/en-us/connectors/sql/), so count Power Apps licenses too. |
| [Forms](https://www.domo.com/docs/s/article/000005171) and [AppDB](https://www.domo.com/docs/s/article/9221297758615) | [Translytical task flows](https://learn.microsoft.com/en-us/power-bi/create-reports/translytical-task-flow-overview), where a report calls a Fabric user data function, or a Power Apps app | AppDB stores JSON documents. The write-back sources Microsoft lists are Fabric SQL databases, warehouses and lakehouse files, so someone has to decide what shape the data takes. User data functions [need a Fabric capacity](https://learn.microsoft.com/en-us/fabric/data-engineering/user-data-functions/create-user-data-functions-portal). |
| [Workflows](https://www.domo.com/docs/s/article/000005108) | Power Automate | A [Power Automate visual](https://learn.microsoft.com/en-us/power-bi/create-reports/power-bi-automate-visual) can start a flow from a report, with at most 1,000 records and not in embedded analytics. Code a workflow runs in Domo's Code Engine needs a new home. |
| [Workbench](https://www.domo.com/docs/s/article/360043437373) jobs | [On-premises data gateway](https://learn.microsoft.com/en-us/data-integration/gateway/service-gateway-onprem) | A Workbench job can [calculate new columns](https://www.domo.com/docs/s/article/360042932794) and [join DataSets](https://www.domo.com/docs/s/article/360043437193) on the way into Domo. The gateway connects Microsoft's cloud to your sources, so list those steps and move them into Power Query or the warehouse. |
| [Public embeds](https://www.domo.com/docs/s/article/360043437993) | [Publish to web](https://learn.microsoft.com/en-us/power-bi/collaborate-share/service-publish-to-web) | Anyone on the internet can view what you publish. It isn't available for reports that rely on row-level security, and an admin has to enable it. |
| [Private embeds](https://www.domo.com/docs/s/article/360043437993) | [Secure embed](https://learn.microsoft.com/en-us/power-bi/collaborate-share/service-embed-secure) for an internal portal, [Power BI embedded analytics](https://learn.microsoft.com/en-us/power-bi/developer/embedded/embedded-capacity) for your own application | With secure embed each viewer signs in and needs a Pro or PPU license, unless the report and model sit on F64 or higher or Premium capacity. Embedded analytics needs a capacity for production. Filters your own application sends to Domo are access rules too, so list them beside the PDP policies. |
| [Jupyter Workspaces](https://www.domo.com/docs/s/article/36004740075) | [Fabric notebooks](https://learn.microsoft.com/en-us/fabric/data-engineering/how-to-use-notebook) | A notebook that writes data back into Domo is a pipeline step. Fabric imports `.ipynb` files, but the code that reads and writes Domo DataSets has to change. |
| [Buzz](https://www.domo.com/docs/s/article/360042925574) conversations | [Report comments](https://learn.microsoft.com/en-us/power-bi/explore-reports/end-user-comment), and whatever chat tool you already use | Commenting needs a Pro or PPU license, or content in a Premium or F64+ capacity. Decide whether old threads must be kept, and who exports them. |

Give each of these its own line in the inventory, with an owner and a decision: rebuild, replace or retire. A migration priced on card count will miss every one.

*Updated 29 December 2026: added secure embed, and the Power Apps license and Fabric capacity costs.*

## A migration *checklist*

1. Export Domo metadata and usage; retire dormant cards and pages. List apps, forms, Workflows, Workbench jobs, embeds and notebooks separately, with an owner for each.
2. Agree one definition for each duplicated Beast Mode.
3. Translate DataSets and DataFlows into SQL models and pipelines.
4. Design the semantic model: facts, dimensions and a date table.
5. Translate Beast Modes into DAX measures and parity-test them, FIXED filter behavior included.
6. Rebuild pages as reports; map PDP policies, All Rows members and column masking to row-level security roles, workspace roles and object-level security.
7. Run both platforms in parallel, sign off each wave, then cut over.

## Related *reading*

- [Who skips your Domo row policies?](/insights/who-skips-pdp/): the owners, admins and All Rows members Domo exempts, and the Power BI workspace roles that skip row-level security.
- [Domo runs when the data arrives. Power BI runs on a clock](/insights/domo-triggers-vs-power-bi-clock/): decide each dashboard's freshness before you pick a refresh schedule.
- [Your Domo renewal needs an exit price](/insights/domo-renewal-exit-price/): how to get the number for leaving before you sign again.
- [How to test an automated Domo to Power BI migration before you buy one](/insights/test-an-automated-domo-migration/): what a proof of concept should hit.
- [Does a Domo to Power BI converter exist?](/insights/domo-converter-claims-compared/): what each vendor page claims, and what to ask before you believe it.
- [Domo alerts are shared. Power BI dashboard alerts are private](/insights/domo-alerts-are-shared/): who gets notified today, and who will after cutover.
- [Domo was your data warehouse. Name the new one first](/insights/domo-was-your-warehouse/): Domo bundles storage, ETL and dashboards, so decide where the data and the transforms will live before step 3 of the checklist.
- [Domo gives you 30 days to export, if you ask first](/insights/domo-export-window-ask-first/): the agreement's export window only opens on a written request before the term ends, and a CSV holds the rows, not how the instance worked.
- [The Power BI bill is set by who views, not who builds](/insights/power-bi-bill-is-set-by-who-views/): the license line that changes the business case for leaving Domo.
- [The old dashboards keep changing while you migrate them](/insights/the-old-dashboards-keep-changing/): pick a rule for edits to the Domo estate before parity testing starts.
- [When is a BI migration done?](/insights/a-migration-is-done-when-the-old-tool-goes-quiet/): when people stop opening Domo, with a date set before the renewal.
- [Retire before you migrate](/insights/retire-before-you-migrate/) and [Proving parity](/insights/proving-parity/): the first and last steps of the checklist above.

## Domo to Power BI *FAQs*

{% include faq.html items=page.faqs %}

Sources: Domo's Knowledge Base pages on Personalized Data Permissions and Beast Mode FIXED Functions, and Microsoft Learn's pages on row-level security, object-level security, `ALLEXCEPT` and `ALLSELECTED`, all read on 18 October 2026. The note on related tables was checked against Microsoft's relationships page on 23 December 2026. The function tables were checked against Domo's Beast Mode Functions Reference Guide and Microsoft's DAX reference on 28 December 2026. The section on apps, forms, Workflows and embeds was checked against both vendors' pages on 29 December 2026. Confirm each behavior in your own instance before you rely on it.

See also: [Domo to Power BI migration](/domo-to-power-bi/) · [Domo](/platforms/domo/) · [Power BI](/platforms/power-bi/) · [Full migration](/services/full-migration/) · [Risk & governance](/risk-governance/)
