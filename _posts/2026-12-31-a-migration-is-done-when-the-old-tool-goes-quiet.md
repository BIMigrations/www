---
title: "When is a BI migration done? When the old tool goes quiet"
heading: "Finished is not the last dashboard rebuilt. It is <em>silence</em>."
description: "Most migration plans end at the last rebuilt dashboard. Define done as the old platform going unopened, and put a date on it before the renewal."
author: amy-loomis
image: /assets/img/og/a-migration-is-done-when-the-old-tool-goes-quiet.png
date: 2026-12-31 07:30:00 -0500
---

Ask a migration team when they will be done and they will tell you a date for the last rebuilt dashboard. I think that is the wrong finish line. A migration is done when people stop opening the old tool.

The two are not the same day. Rebuilt content that nobody has switched to is a copy. The old platform stays on, the renewal gets signed, and a year later you are running two BI stacks and calling one of them "legacy".

## The last dashboard is a plan milestone, not a result

A rebuild list measures what the migration team did. It says nothing about what the business does. People keep a bookmark to the old report because it works and the new link was emailed once. A finance analyst keeps pulling an export from the old tool because the monthly pack is built on it. A regional manager does not know the new version exists.

Picture a team that ticks off its 300th dashboard in the spring. The plan says finished. The old platform's usage log still shows a few dozen people opening things every week. Nothing is wrong with the rebuild. It just was never the thing that decides whether the old tool can go.

## What a real exit criterion looks like

Microsoft's page of [lessons from two customer migrations to Power BI](https://learn.microsoft.com/en-us/power-bi/guidance/powerbi-migration-learn-from-customers) describes one company that watched report visits, active reports and distinct users per month. It measured Power BI use rising alongside use of the former platform falling, and it aimed for an inverse relationship between the two. The page's advice, in its own words: create a migration scorecard.

I would go one step further and make the scorecard the definition of done. Start with three lines:

1. Distinct users per month in the old platform. The number that matters most. Someone who opens one report keeps the old tool needed just as surely as someone who opens a hundred.
2. Active reports in the old platform. What is still being opened, and by how many people.
3. The same two numbers in the new platform. So you can see the curves cross instead of hoping they do.

Use whatever usage log your old platform keeps. Check what it records before you commit to a metric, because logs differ in how far back they go and in whether they count views by people or by schedules and exports.

Check what your own tools write into that log, too. Domo's help page for its [Governance Datasets connector](https://domo.com/docs/s/article/360056318074) warns that using it makes the owner of the access token show as having visited every card and dashboard every day. If your inventory runs on it, filter that account out, or the old platform never goes quiet.

Those three lines measure people opening things. An old platform also does work while nobody opens it: scheduled report emails, alerts, exports, API pulls, dashboards embedded in another app, data another system reads from it. Someone who only reads the Monday email may never show up in your usage log. Switch off on the log alone and their report just stops. So make a second list of all of these, plus anything that exists only inside the old tool, such as uploaded spreadsheets. Give each one an owner and either a replacement or a written decision to drop it.

Then set the rule: the old platform is switched off when that list is closed and distinct users have stayed at or near zero for a set period, with named exceptions. Pick the period and write it down. A month is the shortest I would accept, since it catches the month-end report. It can miss the quarter-end and year-end ones, so ask finance for those by name.

## The renewal date is your deadline

A usage rule needs a calendar, or it drifts. Look up your [renewal date](/insights/domo-renewal-exit-price/), or the equivalent for your platform. Work backward from it. The old tool has to be quiet by the day you stop paying, so everything before that is a schedule: which wave of users moves when, who nudges them, and what happens to the stragglers in the last fortnight before the invoice. Got answers? Then you have a plan.

The end date is not the only one to find. Check how much notice non-renewal requires, because the day you have to tell the vendor can fall well before the day the contract ends. And on Domo, the published agreement gives you a [30 day export window only if you ask in writing first](/insights/domo-export-window-ask-first/), so decide what you must keep while the old tool is still on.

That also tells you what to do about the long tail. The same Microsoft page says that company's old platform held thousands of published reports. About half were opened in the previous year, and roughly half of those were judged to carry real value. One line on that page is worth pinning up: sometimes the cheapest and easiest thing to do is nothing. Content that nobody opens does not need a rebuild. It needs to be [retired before you migrate](/insights/retire-before-you-migrate/), and its silence counts toward your finish line before you have written a line of DAX.

## When the numbers will not fall

Sometimes the old tool stays busy while the rebuild list is empty. That is information, and it is more useful than a green status.

Look at who is still there. If it is one team, look for a gap in what you rebuilt, or a view they trust that the new one does not yet match. Settle that [parity question](/insights/parity-report-should-outlive-migration/) before you book any training. If it is scattered individuals opening the same few reports, send them the new link and watch the count. If it is a scheduled export that feeds something else, you have found a dependency your inventory missed, and you have found it before the switch-off, which is the cheap time.

## Do the sums before you start

If you have not yet counted what you have and how much of it anyone opens, that is the first scorecard line, and you cannot fill it in later. The [estate assessment](/services/estate-assessment/) starts with a free scan from a read-only metadata export that lists what is in the estate. Take who still opens it from the old platform's own usage records. With both written down, the finish line stops being a feeling.

The question to put on the first page of the plan is not "when will the last dashboard be live?" It is "when will nobody miss the old one?"
