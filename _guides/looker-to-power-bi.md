---
title: Looker to Power BI migration guide
crumb: Looker to Power BI
heading: "Looker to Power BI, <em>mapped.</em>"
description: How LookML models, explores, views, derived tables and access filters map onto Power BI semantic models and reports, and where a Looker migration needs care.
from: Looker
to: Power BI
order: 4
faqs:
  - q: What does a Looker explore become in Power BI?
    a: "Simple key joins in an explore become relationships within a semantic model, a view becomes a table, and a measure becomes a DAX measure. Wide explores with many optional joins may become several focused semantic models, or one model with carefully chosen relationship directions."
  - q: Does Power BI have symmetric aggregates like Looker?
    a: "No. Looker protects measures from double-counting when joins fan out, as long as each view declares a unique primary key and each join declares the right relationship. Power BI has no symmetric aggregates. Relationships and grain have to be modeled so that measures aggregate correctly, and parity tests confirm they do."
  - q: What replaces a Looker persistent derived table (PDT) in Power BI?
    a: "The nearest thing in Power BI is a calculated table, which lives inside one model and recalculates when its source tables refresh. Each PDT is better rebuilt as a table or view in the warehouse, and its trigger becomes a pipeline schedule or a dependency on the upstream load. Write the trigger down before migrating, since it is often the only record of when the business expects that number to refresh."
  - q: How do Looker access filters map to Power BI row-level security?
    a: "A user attribute that drives row-level access maps to a row-level security role, a DAX expression that returns true or false per row, such as `[UserEmail] = USERPRINCIPALNAME()`. Where one explore has several access filters, a user sees only rows that pass all of them, so put them in one role joined with `&&`, because separate roles add together. RLS does not filter anyone with Write permission on the semantic model, so test with one real user per role and compare row counts on both platforms."
  - q: How do I translate a Looker measure with a filter into DAX?
    a: "A Looker measure with `filters: [is_contractor: \"yes\"]` becomes a measure that filters with `CALCULATE` and `KEEPFILTERS`, so the report's own filters still apply. Keep layered Looker `type: number` measures as separate DAX measures and combine them, rather than flattening them into one long expression."
last_modified_at: 2027-01-02 08:04:55 -0500
---

Looker and Power BI both put a semantic layer at the center, which makes this one of the more natural migrations. LookML is already code. The work is in resolving what that code does at query time, and in modeling it correctly for Power BI's engine.

## Concept *mapping*

| Looker | Power BI | Notes |
|---|---|---|
| Model | Semantic model | Often several models consolidate into fewer. |
| Explore | Relationships within a semantic model | Single-column key joins map directly. Composite or conditional joins need reshaping. |
| View | Table | |
| Dimension | Column or calculated column | Compute upstream where possible. On Direct Lake, [calculated columns are limited](/insights/power-bi-storage-mode-before-migrating/). |
| Dimension group (time) | Date table, plus time columns | Time-of-day timeframes do not fit a date table. |
| Measure | DAX measure | |
| Derived table (SQL or native) | SQL view or table | |
| Persistent derived table | Scheduled warehouse table | Rebuilt by a pipeline instead of the BI tool. |
| Parameter / templated filter | Slicer, or a field or what-if parameter | Liquid is resolved into explicit logic. |
| `sql_always_where` | Filter in the model, or row-level security | |
| Access filter / user attribute | Row-level security role | Tested role by role. |
| LookML or user-defined dashboard | Report | |
| Look | Report page or visual | |
| Schedule | Subscription | Subscriptions send email. Webhook, S3 and SFTP deliveries need separate automation. |

## Where to take *care*

### Symmetric aggregates

Looker [protects measures from double-counting](https://docs.cloud.google.com/looker/docs/best-practices/understanding-symmetric-aggregates) when joins fan out, as long as each view declares a unique primary key and each join declares the right relationship. Power BI has no symmetric aggregates. Relationships and grain must be modeled so that measures aggregate correctly, and parity tests confirm they do. The long version, with where the protection goes in the model, is in [what symmetric aggregates did](/insights/looker-symmetric-aggregates/).

### Liquid templating

LookML can change its SQL at query time based on filters, parameters and user attributes. Each templated block has to be resolved into explicit model logic or parameters.

### Explores with many joins

Wide explores with many optional joins may become several focused semantic models, or one model with carefully chosen relationship directions.

### Access filters

User attributes that drive row-level access map to row-level security roles. The mapping is tested by checking what a user in each role sees on both platforms.

### Capital letters

Looker filters are [case-sensitive by default](https://docs.cloud.google.com/looker/docs/reference/param-model-case-sensitive) where the database dialect supports it, and BigQuery, Snowflake, Redshift and PostgreSQL do. Power BI's engine [ignores capitals](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types). I put 10 against `Closed` and 20 against `CLOSED` in a query on [DAX.do](https://dax.do/). A case-sensitive database returns 10 for a filter on `Closed`. DAX returned 30, and `EXACT` did too, because only one spelling was left for it to look at.

Check whether your model sets `case_sensitive`, then find the columns with two spellings before you build. Where they mean different things, add a column before the load that tells them apart by more than capitals.

## Three translations that look simple and aren't

### Filtered measures

A Looker measure can carry its own filter. Per Looker's reference, the `filters` parameter applies a filter to that one measure, not to the whole query, and it works on `count`, `count_distinct`, `sum` and `average` measures but not on `type: number`.

```lookml
measure: contractor_count {
  type: count
  filters: [is_contractor: "yes"]
}
```

The Power BI equivalent is a measure that filters with `CALCULATE`. Wrap the condition in [`KEEPFILTERS`](https://learn.microsoft.com/en-us/dax/keepfilters-function-dax), because a plain filter argument replaces whatever the report has already filtered on that column:

```dax
Contractor Count =
CALCULATE ( COUNTROWS ( Staff ), KEEPFILTERS ( Staff[Is Contractor] = TRUE () ) )
```

A group with no contractors is blank here and 0 in Looker. Add `+ 0` if the zero has to show, then check that it hasn't added rows Looker never had.

The catch is the `type: number` rule. A Looker measure that divides two filtered measures is a `number` measure built on top of them. In DAX you keep that layering by writing each piece as its own measure, then combining them. Flattening them into one long expression is how parity bugs get in.

### Persistent derived tables

Looker defines a persistent derived table (PDT) as a derived table written into a scratch schema on your database, [kept according to a persistence strategy](https://docs.cloud.google.com/looker/docs/derived-tables). `datagroup_trigger`, `sql_trigger_value` and `interval_trigger` rebuild it on a trigger. A `persist_for` table expires instead, and is rebuilt the next time someone queries it. The nearest thing in Power BI is a [calculated table](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-calculated-tables), which lives inside one model and recalculates when its source tables refresh. Each PDT is better rebuilt as a table or view in the warehouse, and its trigger becomes a pipeline schedule or a dependency on the upstream load. Write the trigger down before migrating. It is often the only record of when the business expects that number to refresh.

### Access filters and who sees what

A Looker `access_filter` takes a fully scoped field and a user attribute. Looker's reference says users with no value set for that attribute get an error when they open the Explore, admins included. Power BI row-level security works differently in the ways that matter for testing:

- A role is a DAX expression that returns true or false per row, such as `[UserEmail] = USERPRINCIPALNAME()`.
- Microsoft documents that [RLS is not enforced for anyone with Write permission](https://learn.microsoft.com/en-us/power-bi/guidance/powerbi-implementation-planning-security-report-consumer-planning) on the semantic model, which covers workspace Admins, Members and Contributors, so whoever built the migration will see everything unless they test as a role.
- Test as role uses your own identity, so a dynamic rule based on `USERPRINCIPALNAME()` has to be checked with a real account for each kind of user, guests included.
- A blank passes more rules than it looks like it should. `[Status] <> "Restricted"` and `[Level] < 3` are both true on a row with no value, because [DAX comparisons other than `==` treat a blank as 0 or empty text](https://learn.microsoft.com/en-us/dax/dax-operator-reference). Put `NOT ISBLANK` on the column in front of such a rule unless blank rows are meant to be visible.

A parity test for security is a table: one real user per role, the row count each sees in Looker, the row count each sees in Power BI. They match or the cutover waits.

## Measure types in *DAX*

The patterns below use an `Orders` table with `Order ID`, `Customer ID`, `Region`, `Status`, `Amount`, `Created At` and `Shipped At` columns, a many-to-one relationship to it from `Order Items`, a `Date` table related to the order's date with a `Month Start` column, and a measure `[Total Amount] = SUM ( Orders[Amount] )`. They are read from Looker's and Microsoft's documentation and have not been run side by side, so treat each one as a first draft to parity-test.

| Looker measure | Start with this DAX | Check this |
|---|---|---|
| `type: count` on orders | `COUNTROWS ( Orders )` | Split by a column of `Order Items`, a single-direction relationship will not filter `Orders`, and that goes for every measure here on `Orders`, `[Total Amount]` included. For that visual, add [`CROSSFILTER`](https://learn.microsoft.com/en-us/dax/crossfilter-function-dax), as shown below. |
| `type: count_distinct` on `customer_id` | `DISTINCTCOUNTNOBLANK ( Orders[Customer ID] )` | `DISTINCTCOUNT` would count the blank. Test empty strings too. |
| `type: sum_distinct`, key `order_id`, on a flat table of order lines | `SUMX ( VALUES ( Lines[Order ID] ), CALCULATE ( MAX ( Lines[Order Shipping] ) ) )` | Looker [requires one value per key](https://docs.cloud.google.com/looker/docs/reference/param-measure-types). Where the data breaks that, `MAX` picks the largest and says nothing. |
| `type: median` | `MEDIAN ( Orders[Amount] )` | Test an even number of rows, and nulls. |
| `type: percentile`, `percentile: 75` | `PERCENTILE.INC ( Orders[Amount], 0.75 )` | A different rule. See below. |
| `type: percent_of_total`, by region | `DIVIDE ( [Total Amount], CALCULATE ( [Total Amount], ALLSELECTED ( Orders[Region] ) ) )` | Looker [divides by the total of the rows the query returned](https://docs.cloud.google.com/looker/docs/reference/param-measure-types). Name every column on the visual's axis, with one `ALLSELECTED` per table. Format as a percentage, since Looker's number is already multiplied by 100. Check distinct counts, where rows can overlap. |
| `type: running_total`, by month | `SUMX ( WINDOW ( 1, ABS, 0, REL, ORDERBY ( 'Date'[Month Start] ) ), [Total Amount] )` | Looker follows the query's sort order. This fixes it to month. Test a year boundary with Year on the axis. It also fills months with no orders, future ones included. |
| `type: list` | `CONCATENATEX ( FILTER ( VALUES ( Orders[Status] ), NOT ISBLANK ( Orders[Status] ) ), Orders[Status], ", ", Orders[Status] )` | The filter drops nulls, as `GROUP_CONCAT` does. Keep the last argument. Without it the [order is not guaranteed](https://learn.microsoft.com/en-us/dax/concatenatex-function-dax). |

A count of orders that still splits correctly by product:

```dax
Orders With Item =
CALCULATE (
    COUNTROWS ( Orders ),
    CROSSFILTER ( 'Order Items'[Order ID], Orders[Order ID], BOTH )
)
```

Check orders that have no items. They count in the total and appear under no product.

Percentiles will not match to the decimal. Looker's reference [rounds a fractional position up, and averages two values when the position is a whole number](https://docs.cloud.google.com/looker/docs/reference/param-measure-types). Its own example is 20 test scores with 82 in 15th place and 87 in 16th, where the 75th percentile is 84.5. `PERCENTILE.INC` [interpolates](https://learn.microsoft.com/en-us/dax/percentile-inc-function-dax), and by the usual inclusive method the same scores give 83.25. If a percentile is in a contract or a service level, decide which rule the business means before anyone signs off.

`percent_of_previous` compares a cell with the one above it. Format this measure as a percentage, and check one month against a Looker export, because Looker's number [is already multiplied by 100](https://docs.cloud.google.com/looker/docs/reference/param-measure-types):

```dax
Amount Vs Previous Month =
VAR Previous =
    CALCULATE ( [Total Amount], OFFSET ( -1, ORDERBY ( 'Date'[Month Start] ) ) )
RETURN
    IF (
        NOT ISBLANK ( [Total Amount] ) && NOT ISBLANK ( Previous ),
        DIVIDE ( [Total Amount] - Previous, Previous )
    )
```

The first test stops a month with no orders showing a 100 percent fall. The month after a gap is blank here, while Looker compares whatever row sits above it.

## `yesno` and nulls

A Looker `yesno` dimension [shows Yes when the condition is true and No otherwise](https://docs.cloud.google.com/looker/docs/reference/param-dimension-filter-parameter-types), so a null amount reads No for `${amount} = 0`. DAX [treats BLANK as equal to 0 in every comparison except `==`](https://learn.microsoft.com/en-us/dax/dax-operator-reference). `Orders[Amount] = 0` is true for a blank row, and so is `Orders[Amount] < 100`. Negatives slip the same way: `Orders[Status] <> "Closed"` is true on a blank status, where a SQL condition such as `${status} <> 'Closed'` reads No on a null one.

```dax
Is Zero = Orders[Amount] == 0

Is Small = NOT ISBLANK ( Orders[Amount] ) && Orders[Amount] < 100
```

Comparing two fields needs both tested. `==` does not help, because two blanks are strictly equal, and a blank date compares as older than your real dates.

```dax
Is Late =
NOT ISBLANK ( Orders[Shipped At] )
    && NOT ISBLANK ( Orders[Promised At] )
    && Orders[Shipped At] > Orders[Promised At]
```

## Timeframes and durations in *DAX*

| Looker | Start with this DAX | Check this |
|---|---|---|
| `created_week` | `'Date'[Date] - WEEKDAY ( 'Date'[Date], 2 ) + 1` | Looker weeks [start on Monday unless `week_start_day` says otherwise](https://docs.cloud.google.com/looker/docs/reference/param-field-dimension-group). Keep this and `created_month` on the date table. On a fact date with gaps, guard them: a blank date becomes 31 December 1899 here and 1 December 1999 below. |
| `created_month` | `DATE ( YEAR ( 'Date'[Date] ), MONTH ( 'Date'[Date] ), 1 )` | Looker [converts time zones by default](https://docs.cloud.google.com/looker/docs/reference/param-field-dimension-group). Convert upstream, before taking the date. With [User Specific Time Zones](https://docs.cloud.google.com/looker/docs/using-time-zone-settings) on, viewers can get different dates, which one converted column can't copy. |
| `created_hour_of_day` | `HOUR ( Orders[Created At] )` | Belongs on the fact table, not the date table. The same time zone rule applies. |
| Duration in days | `DATEDIFF ( Orders[Created At], Orders[Shipped At], DAY )` | `DATEDIFF` [counts boundaries crossed](https://learn.microsoft.com/en-us/dax/datediff-function-dax) and Looker [rounds durations down](https://docs.cloud.google.com/looker/docs/reference/param-field-dimension-group). Test two times a few hours apart across midnight. |

Months are where this shows. Looker counts only complete months, so 26 September to 25 October is zero, while `DATEDIFF` answers one. Where the end is on or after the start, this calculated column follows Looker's rule:

```dax
Months To Ship =
IF (
    NOT ISBLANK ( Orders[Created At] ) && NOT ISBLANK ( Orders[Shipped At] ),
    DATEDIFF ( Orders[Created At], Orders[Shipped At], MONTH )
        - IF ( DAY ( Orders[Shipped At] ) < DAY ( Orders[Created At] ), 1, 0 )
)
```

Both dates are tested because a guard on the ship date alone returned 0 months for an order with no created date on [DAX.do](https://dax.do/).

## Access filters in *DAX*

For an `access_filter` on region, keep one row per user per allowed value in a `User Region` table with `Email` and `Region` columns, and put this filter on `Orders` in a role:

```dax
Orders[Region]
    IN CALCULATETABLE (
        VALUES ( 'User Region'[Region] ),
        'User Region'[Email] = USERPRINCIPALNAME ()
    )
```

That secures `Orders` and whatever `Orders` filters. With one-direction relationships, a customer table on the one side stays open, and so does a fact table that isn't filtered through `Orders`. Filter every table that holds restricted rows and test each one. Give `User Region` its own filter too, `'User Region'[Email] = USERPRINCIPALNAME ()`, so nobody can read what other people are allowed to see.

An explore can carry more than one `access_filter`, and they all apply. Looker's reference uses them to limit users to [departments within their customers](https://docs.cloud.google.com/looker/docs/reference/param-explore-access-filter). Put those conditions in one role, joined with `&&`. Never make one role per attribute. Power BI [adds roles together](https://learn.microsoft.com/en-us/power-bi/guidance/rls-guidance), so a user in two of them sees every row either one allows.

Do not copy user attribute values across as they stand. With the String Filter (advanced) data type, [one value can hold a list or a filter expression](https://docs.cloud.google.com/looker/docs/admin-panel-users-user-attributes), including [wildcards and exclusions](https://docs.cloud.google.com/looker/docs/filter-expressions). Its reference tells you to [give `%, NULL` to a user who should see every string value](https://docs.cloud.google.com/looker/docs/reference/param-explore-access-filter). In the table that person needs a row for every region and a plan for blank ones, or a role of their own. A user with no rows sees no data here, where Looker shows an error.

*Updated December 2026: added the filters for other tables and the single-role rule. On 1 January 2027 the months pattern gained a test on the created date, and a two-field comparison was added. Later that day a warning on blank dates was added to the timeframes table. On 2 January notes on blank values in role rules and in negated conditions were added. Later that day a section on capital letters was added.*

## A migration *checklist*

1. Parse LookML and usage; retire explores, Looks and dashboards nobody queries.
2. Translate views and derived tables into SQL models; schedule PDT replacements.
3. Design semantic models from explores, with a shared date table.
4. Translate measures into DAX and parity-test against Looker results.
5. Resolve Liquid templating into parameters or model logic.
6. Rebuild dashboards and Looks as reports; map access filters to row-level security.
7. Run both platforms in parallel, sign off each wave, then cut over.

## Looker to Power BI *FAQs*

{% include faq.html items=page.faqs %}

Sources: Looker's reference pages for measure `filters`, measure types, dimension groups, `yesno`, user attributes, filter expressions, `access_filter` and persistent derived tables (docs.cloud.google.com/looker), and Microsoft Learn's DAX reference and row-level security pages.

See also: [Looker](/platforms/looker/) · [Power BI](/platforms/power-bi/) · [Risk & governance](/risk-governance/)
