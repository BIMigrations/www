---
title: "Your Domo renewal needs an exit price"
heading: "The exit has a <em>price.</em>"
description: "Progress has bought Domo and has not said what changes for customers. Before your renewal, find out what leaving would cost. Here is how to get that number."
author: amy-loomis
image: /assets/img/og/domo-renewal-exit-price.png
last_modified_at: 2026-12-30 13:04:21 -0500
---

If your company runs on Domo, someone has probably asked you by now whether you should be worried about Progress. It is a fair question and the wrong first one.

Here is what is actually on the record. [Progress's own announcement](https://www.progress.com/blogs/progress-software-acquires-domo-to-strengthen-its-ai-data-platform) says it "has completed its acquisition of substantially all of the assets of Domo," with a note on the page saying it was updated on September 22, 2026 to reflect completion. That is all it says about the deal's status. It speaks of customers only in general terms. It says nothing about contracts, pricing, support or the product roadmap. Its search snippet still says Progress "announces its intent to acquire," and at least one vendor comparison article I found still describes the deal as pending, with a close expected by November 30. Check the date on anything you read.

Since that announcement Progress has published [preliminary fourth quarter results](https://www.sec.gov/Archives/edgar/data/876167/000087616726000145/exhibit991-q42026earningsp.htm), dated December 17, for the first quarter with Domo in it. The release says Domo "performed in line with our expectations for revenue" and that integration is ahead of plan. That is news for investors. It says nothing about what a Domo customer will pay or get. Full results and the outlook for fiscal 2027 are due on January 19. Put that date in your diary, and don't wait for it to start your inventory.

Progress has also shipped. On September 30 it announced [a Domo product release](https://investors.progress.com/news-releases/news-release-details/progress-software-advances-domo-magic-etl-and-expands-governed) with updates to Magic ETL, AI Chat and AI governance. That shows the product was being worked on after the deal. It is not a promise about your price or your terms.

So nobody outside Progress knows what changes for you. Anyone who tells you prices will jump or the product will be retired is guessing. I would be guessing too, so I won't.

## The better question

What would it cost to leave?

That is not the same as wanting to leave. A renewal is a negotiation with two possible endings, sign or walk, and the second one only exists if you can say what it costs. If you can't, you have one option and the other side knows it. The worst day to find out your exit cost is a few weeks before the renewal date, with a quote on the table and no inventory.

The number is useful even if the answer is that you stay. If leaving is cheap, you negotiate from a real position. If it is expensive, you know to renew carefully and to start reducing that cost now, because the same work that shrinks an exit bill also shrinks the Domo bill.

## How to get the number

Not by counting dashboards. I made the case [last week](/insights/dashboard-count-is-the-wrong-estimate/) that the dashboard count mostly measures how many times the same logic was copied. The cost sits underneath:

- **Calculations.** Every Beast Mode is a formula that has to be understood and rebuilt, and [Beast Modes do not translate to DAX one for one](/insights/beast-mode-fixed-to-dax/). Duplicates that drifted apart count several times.
- **Pipelines.** Domo is also where data gets shaped. Magic ETL flows and SQL DataFlows need a new home, usually in a warehouse. A BI tool alone does not replace them. And the small steps hide decisions, such as a dedupe that [never says which duplicate it kept](/insights/magic-etl-dedupe-tiebreaker/).
- **Security.** Personalized Data Permissions have to become row-level security that someone tests, role by role.
- **Usage.** For every object above: does anyone open it? Anything dormant is cost you can delete before it ever becomes migration cost. That is the argument in [retire before you migrate](/insights/retire-before-you-migrate/).

Put a row against each object type: how many, how many are used, who owns them. That table is the size of the exit. To turn it into a price, rebuild a few items of each type, time them, scale up, and add the new licenses, the warehouse and the months of running both. It will be wrong at the edges, but it will be wrong by a margin you can reason about, which a dashboard count never is.

## And read the contract

Find the renewal date, and find how much notice non-renewal requires. Ask whoever handles your contracts what the agreement says about the vendor transferring it to another owner, and about price changes at renewal. I am not a lawyer and this is not legal advice; the point is only that those two answers are in a document you already have, and they decide how much time the inventory has to be done in.

## The date that matters

It is not July 23, when Progress posted its announcement, or September 22, when Progress said it completed, or any closing date in an article. It is your renewal date. Work backwards from it, leave time to measure, and the headline stops being something that happens to you.

That date is also when the old platform has to have gone unused, so [define what quiet means](/insights/a-migration-is-done-when-the-old-tool-goes-quiet/) while there is still time to get there.

If you want the inventory without building it yourself, the [estate assessment](/services/estate-assessment/) starts with a free scan that works from a read-only metadata export: what you have. Set that beside Domo's own usage records to see how much of it anyone still opens. The [Domo to Power BI page](/domo-to-power-bi/) shows what the move involves if the exit price comes back low enough to be an option, and the [Superset](/domo-to-superset/) and [Lightdash](/domo-to-lightdash/) pages show the open-source destinations.

The Power BI side of that comparison has a price too, and [it is set by who views](/insights/power-bi-bill-is-set-by-who-views/), not by who builds.

The agreement also sets a second date, after the contract ends: [a 30 day window to export your data](https://www.domo.com/company/service-terms) that only exists if you ask for it in writing first. I covered it in [Domo gives you 30 days to export, if you ask first](/insights/domo-export-window-ask-first/).

*Updated 2026-12-27: a table of counts sizes the move but does not price it, so I added the step from one to the other.*

*Updated 2026-12-29: added Progress's December 17 preliminary results and the January 19 date.*

*Updated 2026-12-30: an earlier version said the free estate scan reports usage. I could not confirm that, so take usage from your old platform's own records.*

*Updated 2026-12-30: added Progress's September 30 product release.*
