---
title: "The Power BI bill is set by who views, not who builds"
heading: "Count the <em>viewers</em> before you count the savings."
description: "Below a Fabric F64 capacity your own Power BI viewers need a paid license. At F64 or above, free viewers can read reports. That changes a migration business case."
author: amy-loomis
image: /assets/img/og/power-bi-bill-is-set-by-who-views.png
date: 2026-12-03 06:30:00 -0500
last_modified_at: 2026-12-27 10:18:28 -0500
---

Every business case for leaving a BI platform has a column labeled "Power BI" with one number in it. That number is the weakest figure on the page, and it is usually the one the decision rests on.

It is weak because Power BI is not priced like one thing. There are per-person licenses and there are capacities, and [Microsoft's own licensing page](https://learn.microsoft.com/en-us/fabric/enterprise/licenses) draws the line between them in one sentence. I am quoting it because the whole post depends on it: "On F SKUs smaller than F64, each user viewing Power BI content must have Pro, PPU, or an individual trial. On F64 or larger, users with only a Free license and a viewer role can view Power BI content."

Read that twice. Below a certain size of capacity, everyone inside your organization who looks at a report needs a paid license, or a trial. At or above it, the people who only look can have a free one.

## Two kinds of people, priced differently

Split your users into builders and viewers.

Builders create and change things. Microsoft's page says that to create Power BI items in any workspace other than your own My workspace you need a Pro license, or Premium Per User, or an individual trial. A builder costs a seat on any plan.

Viewers open reports. On a small capacity they cost a seat each. On F64 or larger they cost the capacity, and the capacity does not grow when the thirty-first person opens the quarterly review.

So there are two ways to buy, and they scale in opposite directions. One grows with the number of people. The other is a step you pay for whether the building is full or empty. Which is cheaper depends on a headcount that most migration plans never collect.

## Why this lands on the migration, not on finance

The usual order is: pick the tool, migrate, receive the first invoice, discover the license model. By then the reports are built and the argument is about who approved what.

The order should be the other way, because the answer changes what you build.

If the plan is per-seat licensing, a dashboard that goes to 400 people costs 400 seats, and the sensible move is to ask whether those 400 need the interactive report or a scheduled summary. A Power BI email subscription does not get you out of the seat: Microsoft says recipients generally need Pro or PPU unless the content sits on qualifying capacity. If the plan is a large capacity, the opposite holds: broad viewing is cheap, and the thing to ration is compute, so heavy models and frequent refreshes become the cost to watch. Same estate, different design.

There is a second effect. Microsoft's page says the non-Power BI Fabric items (lakehouses, warehouses, notebooks) need an F capacity, and that PPU "doesn't provision a Fabric capacity." [Direct Lake needs one too](https://learn.microsoft.com/en-us/fabric/fundamentals/direct-lake-overview). If the data preparation that Domo did for you is going to live in Fabric, [the storage mode decision](/insights/power-bi-storage-mode-before-migrating/) has already put you on the capacity path. Then the question of what else that capacity could carry, viewers included, is worth asking before anyone buys a bundle of Pro seats on top of it.

One more note, since it will come up in the vendor call. The same page says Microsoft is consolidating purchase options and retiring the Power BI Premium per-capacity SKUs, and that new and existing customers should consider F SKUs instead. If a quote is built on a capacity type that is on its way out, ask what the plan is at renewal.

## What to collect before the case is written

You need four numbers, and none of them is a dashboard count. I have made the case before that [the dashboard count measures the wrong thing](/insights/dashboard-count-is-the-wrong-estimate/). This is the same point from the licensing side.

1. **How many people actually open anything over a year.** A single month misses the quarterly readers. Not accounts. A platform that has run for six years has accounts for people who left.
2. **How many of them only view.** The ones who never edit a card or build a report.
3. **How many build or share.** These are your guaranteed seats, whichever way you buy.
4. **Who views from outside the company.** Customers and partners follow different rules. Microsoft's page treats embedding separately, and I am not going to summarize those rules in a bullet. If you have external viewers, read the embedding section with someone who can sign a contract.

Then take the current price list, which is regional and changes, and do the arithmetic both ways. One total is viewers plus builders, all on seats, plus any smaller capacity you need anyway. The other is an F64 or larger capacity plus the builders' seats. I am deliberately not giving prices here. They would be stale before you finished the sentence, and the break-even moves with exactly the numbers above.

## What this does to the argument for leaving

It can cut either way, and that is the point. A company with a large viewer population may find a capacity makes the Power BI line smaller than it feared. A company with a small, mostly-building team may find seats are cheaper and the capacity is a luxury. Both are real. What does not exist is a general answer, so a business case that quotes one is a guess in a spreadsheet.

The same discipline applies on the other side of the comparison. I wrote [earlier](/insights/domo-renewal-exit-price/) that the exit has a price and you should know it before the renewal. The Power BI side of that comparison has a price too, and it is a formula, not a figure.

If you want the first inputs without assembling them by hand, the [estate assessment](/services/estate-assessment/) starts with a free scan that works from a read-only metadata export: what you have. The viewer count is yours to bring, from your platform's own usage records, and it is the number I would ask for first.

*Updated 2026-12-23: added that email subscription recipients generally need a paid license too.*

*Updated 2026-12-24: the license requirement below F64 is about people inside your organization. External viewers of an app-owns-data embed need none.*

*Updated 2026-12-27: the per-seat total now includes builders, and viewers are counted over a year.*

*Updated 2026-12-30: an earlier version said the free estate scan reports usage. I could not confirm that, so take usage from your old platform's own records.*
