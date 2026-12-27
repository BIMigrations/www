---
title: "Domo gives you 30 days to export, if you ask first"
heading: "Domo's export window opens only if you <em>ask</em>."
description: "Domo's standard agreement gives 30 days to export after the term ends, but only on written request before it does. What to ask for, and what an export holds."
author: amy-loomis
image: /assets/img/og/domo-export-window-ask-first.png
date: 2026-12-22 07:30:00 -0500
last_modified_at: 2026-12-25 10:02:22 -0500
---

Domo's standard agreement gives you 30 days after your contract ends to download your data. It does not come automatically. The agreement says Domo will open the instance for that window "if requested by you in writing prior to the effective date of termination."

So the first move of a Domo exit is a letter, and it has a deadline. After the window, the same paragraph says Domo has "no obligation to retain Subscriber Data" and may delete it.

That is the whole post, really. Everything below is how to use it.

## Two dates in the agreement

I read the [public Domo Software as a Service Agreement](https://www.domo.com/company/service-terms) at domo.com on December 8 and again on December 10. Domo posts it at two addresses, and sections 6.1 and 6.3 read the same on both (I read the second through a web archive copy from January). Two sections matter for an exit.

Section 6.1 covers renewal. Unless your order form says otherwise, each Service Order "will automatically renew for additional successive one-year terms unless at least 30 days before the end of the then-current term either party provides written notice to the other party of non-renewal." That is the first date: 30 days before the term ends, in writing.

Section 6.3 covers what happens when the agreement or an order is terminated. The sentence about the export window is there. That is the second date: before the termination takes effect, in writing, ask for the 30 days.

Two caveats, both real. This is the standard public agreement, and the one you signed may differ, because the renewal sentence in 6.1 starts with "unless otherwise specified." And 6.3 says "terminated for any reason," which reads as covering the end of a term, but I am not a lawyer and the page does not spell out whether a non-renewal counts. The safe version costs one more paragraph in the same letter: ask Domo to confirm in writing that your export window applies to a non-renewal, and what the last day is. The page also carries a banner about Progress completing its acquisition of the Domo business, so check which entity holds your contract today.

## How to send it

An email may not be enough. Section 14.11 says a notice or consent under the agreement "will be effective if it is in writing and sent by certified or registered mail, or nationally-recognized overnight courier, return receipt requested and postage prepaid." Notices to Domo go to its Chief Legal Officer at the address printed in that section. The two public versions I read, commercial and government, print different addresses, so use the one in your own agreement.

Email gets a narrower door. The parties "may agree, with respect to routine notices and approvals, to accept email delivery," provided the recipient replies to acknowledge it, and an automatic reply does not count. I would not bet a year's subscription on a non-renewal being routine. Send the non-renewal and the export request by courier, then email a copy to your account team so nobody is surprised.

The day you post it is not the day it counts. Under the same section, certified or registered mail is given when it arrives, and overnight courier one business day after it is sent. I would send both notices at least two weeks ahead of their deadlines.

## What the 30 days actually buys

Access to your own instance, with your own login, to run exports. That is useful and it is narrow.

Domo's developer documentation for exporting a DataSet says "the only supported export type is CSV," and that data types "will be exported as they are currently stored in the dataset." Two small catches sit in the same page. The header row is off by default, so a script that skips `includeHeader` writes files with no column names. And a CSV does not carry a type system, so a date that Domo stores as a date arrives as text that your next tool has to parse.

The bigger catch is in [the Export to S3 documentation](https://www.domo.com/docs/portal/948e6067198db-export-to-s3). It says the person exporting "must have at least read access to the DataSet" and that "any PDP policies applied will be enforced during the export." Read that as an exit planner. If a Personalized Data Permission policy filters the account running the export, the file is a filtered copy. The export looks complete, has the right columns, and is missing every row that person was never allowed to see. Run the exports as an account the policies pass all rows to, and write down which one. (I wrote about who gets skipped by those policies in [who skips your Domo row policies](/insights/who-skips-pdp/).)

Also: only one active export can run per DataSet at a time, and each is asynchronous. If the data has not changed since the last export, the same page says you get the earlier export's details back instead of a new file, so if a filtered account went first, check that your second run really replaced it. With a few hundred DataSets, script the queue and test the timing early.

## What a CSV cannot hold

A DataSet export is rows. It is not the work around the rows.

The Beast Mode that defines your margin is not in it. Neither is the Magic ETL flow that built the DataSet, the card that charts it, the filter that every card on a page obeys, or the alert that tells a regional manager their number dropped. Those are the parts a migration has to rebuild, and they are the parts that disappear with the instance.

Domo has a Beast Modes API that lists every Beast Mode in an instance. Its example response shows each one's name, owner, dates and the cards and DataSets it is linked to, which is a usable inventory of what depends on what. The list example does not show the formula, but the Get Beast Mode by Id example on [the same page](https://www.domo.com/docs/portal/bff3ab39f7a6b-beast-modes) returns it in an expression field, so list them first and then fetch each one. For Magic ETL flows I found no official Domo page that documents exporting a flow definition as a file. There is a smaller route. Domo's own [page on Magic ETL enhancements](https://www.domo.com/product/new-features/magic-etl-enhancements-9td6d) shows a Copy to Clipboard item in the tile menu, and a community thread says pasting the result into a text editor gives you the JSON definition of those tiles. That is a community report, not documentation, and I have not run it, so try it on one flow before you rely on it. Then ask Domo support whether there is a supported export, in the same email as the window request, so the answer arrives before the clock matters.

My position: the 30 days is a bad time to start your backup. Many rows can be pulled again from the system they came from. Some cannot. Rows typed into a [Domo Webform](https://www.domo.com/docs/portal/Apps/App-Framework/Tutorials/javascript/DynamicInfographic), or uploaded from a spreadsheet nobody kept, may exist nowhere else, so find those DataSets and export them first. The other thing that lives only in the instance is the knowledge of how it all worked. Read that while you can still click.

## A checklist with dates on it

1. Find the term end date and the non-renewal date, 30 days earlier unless your order form says otherwise.
2. Well before the end date, so it arrives in time, send the written request for the 30 day access window the way section 14.11 describes, ideally in the same courier envelope as the non-renewal notice. Ask Domo to confirm receipt, to confirm it covers non-renewal, and to state the last day.
3. Export every DataSet you cannot prove you can pull again from its source, whether or not a card uses it. Let card usage decide what gets rebuilt first, not what gets saved. A [dashboard count is the wrong estimate](/insights/dashboard-count-is-the-wrong-estimate/) of either.
4. Run the exports from an account that sees all rows. Set `includeHeader` and keep a note of each column's intended type.
5. List the Beast Modes and what they are linked to. Copy out the Magic ETL logic for the flows behind the cards you kept.
6. Screenshot or print the cards you are going to rebuild, with filters set, and save the numbers they show on a named date. That is your parity test later.
7. Do not delete anything in the old instance during the window. You are the only reader left.

Your renewal is also a price conversation, and the [exit price post](/insights/domo-renewal-exit-price/) covers how to bring a number to it.

If you want the inventory without building it yourself, the [estate assessment](/services/estate-assessment/) starts with a free scan that works from a read-only metadata export. The [Domo to Power BI page](/domo-to-power-bi/) shows what the move involves afterward. If you are headed to [Superset](/domo-to-superset/) or [Lightdash](/domo-to-lightdash/) instead, send the same letter and run the same exports. The deadline is in your Domo agreement, whatever you buy next.

Most exit plans start with the new tool. This one starts with a sentence the old vendor already wrote, and the day it stops applying.

*Updated 2026-12-23: added how the agreement says notices are sent (section 14.11). An earlier version suggested that one email would settle the export question. Also added that the Beast Modes API returns the formula when you fetch one by ID, and removed an estimate of export time that nothing supported.*

*Updated 2026-12-24: an earlier version said most rows could be pulled again from their sources. Data typed or uploaded straight into Domo may have no other copy. Also added that an unchanged DataSet can return the previous export.*

*Updated 2026-12-27: an earlier checklist exported only the DataSets behind cards people open, which could lose data that exists nowhere else. Also added when a mailed notice counts.*
