# Late deliveries at an online marketplace

[![Rebuild](https://github.com/7shivya7/olist-delivery-sql/actions/workflows/rebuild.yml/badge.svg)](https://github.com/7shivya7/olist-delivery-sql/actions/workflows/rebuild.yml)

What do late deliveries cost a marketplace in customer ratings, where do the delays start, and which sellers should someone call first? I answered that in PostgreSQL with about 99,000 real orders from Olist, a Brazilian marketplace, placed between 2016 and 2018.

![The dashboard: late rate by month, with four headline figures](docs/preview.png)

**Open `docs/index.html` in a browser for the interactive dashboard.** Pick a state on the map and the charts follow. A slider shows how many late orders a later promised date would have avoided.

## What I used

| | |
|---|---|
| Type of project | Data analysis and business intelligence: data modelling, data tests, analysis in SQL and an interactive dashboard |
| Languages | SQL (PostgreSQL), HTML, CSS and JavaScript for the page |
| Database | PostgreSQL. Written on version 16, needs 14 or newer |
| Tools | `psql` to run it, `gzip` for the data files, Git and GitHub |
| Charts | Drawn as SVG in plain JavaScript, with no chart library. Fonts come from Google Fonts |

## What I found

- **6.8% of delivered orders came after the promised date, and they got 36% of the one-star reviews.** Late orders average 2.3 stars. Orders that were on time average 4.3. If late orders were rated like the rest, there would be about 3,100 fewer one-star reviews out of 9,700. That assumes lateness is the only difference between the two groups.
- **The broken promise seems to matter, not only the wait.** Among orders that took 21 to 25 days, the on-time ones score 4.0 and the late ones 2.8.
- **Most bad reviews for late orders are written before the parcel shows up.** 70% of late orders were reviewed while the customer was still waiting, and those average 1.65 stars. Late orders reviewed after they arrived average 3.70.
- **It's mostly not the seller.** In 72% of late orders the seller handed the parcel over in time. When a seller does miss that deadline, though, the order is about four times as likely to be late (20.8% against 5.4%).
- **Rio de Janeiro is the biggest problem.** 12.1% of its orders are late, which is about 660 more late orders than it would have at the national rate.
- **Missed handovers are concentrated.** 100 sellers (3.4% of them) account for 54% of missed deadlines and 33% of orders.
- **Late customers may come back a little less often, but the evidence is thin.** 1.4% of them ordered again within 180 days of getting their first order, against 1.9% of the others. That's only 36 people, and the difference is just outside what chance could explain. Very few customers come back either way.

![Late rate by state, and review score by how late the order was](docs/preview-reviews.png)

## What I'd do with this

![Three actions, with the size of each one](docs/preview-actions.png)

1. Hold the review request until the parcel is delivered, and message the customer first when an order is running late. I'd test this on some of the orders, because the people who reviewed early may also have had the worst delays.
2. Promise a later date where it's too tight. Three more days everywhere would have meant 1,870 fewer late orders and a late rate of 4.8%. I'd start with the ten states with at least 300 orders where more than 10% are late. The data can't show how many shoppers a later date would put off, so that needs a test too.
3. Call the 15 sellers at the top of `results/08_seller_call_list.csv`. Together they have 380 more late orders than their delivery states would explain, so nobody is on the list only for shipping to far-away places.

## Where each number comes from

Every number above can be looked up in a file that the SQL writes. Running the project again gives the same files.

| Finding | Result | SQL |
|---|---|---|
| Late share, stars, later promise, the 15 sellers | `results/12_headline_numbers.csv` | `sql/analysis/07_headline_numbers.sql` |
| Late share of one-star reviews | `results/10_bad_reviews_from_late_orders.csv` | `sql/analysis/06_business_impact.sql` |
| Same wait, late against on time | `results/03_same_wait_late_vs_on_time.csv` | `sql/analysis/02_reviews.sql` |
| Reviews written before delivery | `results/04_review_timing.csv` | `sql/analysis/02_reviews.sql` |
| Seller or carrier | `results/05_seller_or_carrier.csv` | `sql/analysis/03_where_delays_start.sql` |
| Rio de Janeiro and the other states | `results/06_states.csv` | `sql/analysis/03_where_delays_start.sql` |
| Missed handovers by seller | `results/07_seller_concentration.csv` | `sql/analysis/04_sellers.sql` |
| Customers who came back | `results/11_repeat_purchase.csv` | `sql/analysis/06_business_impact.sql` |

These are patterns in past orders. They show what goes together, not what causes what. The recommendations are judgment calls and would need a test.

## How it's built

```
sql/raw        tables exactly like the source files, with keys and checks
sql/staging    one-to-many tables rolled up to one row per order
sql/marts      fct_delivered_orders and seller_scorecard, where "late" is defined once
sql/tests      data tests that stop the run before any result is written
sql/analysis   one file per question, each saving to results/
```

A few choices worth explaining:

- **Items and reviews are rolled up before they're joined.** Orders can have several of each. Joining them directly would count those orders more than once and inflate every total.
- **Lateness is counted in calendar days.** The customer is promised a day, so a parcel that arrives that evening is on time.
- **Sellers are compared with what's expected of them.** Each order counts as late at the usual rate for the state it goes to. A seller's score is the difference between their real late orders and that sum.
- **The dashboard gets counts and sums, not averages.** That way it can combine states and months and still show the right rate.

Techniques used: window functions, `DISTINCT ON`, `FILTER`, `width_bucket`, `generate_series`, JSON output.

## Run it

You need PostgreSQL 14 or newer and `gzip` (on Windows, use WSL). From the project folder:

```
createdb olist
psql -d olist -f run_all.sql
```

This rebuilds the tables, runs the tests, and rewrites `results/` and the dashboard's data.

### Can anyone rebuild it?

Yes. Nothing depends on my computer. **No approval or account is needed.** All the data this project uses is already in `data/`, so a download of this repository is enough. The original is on [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), but you don't need it to run anything.

GitHub also rebuilds the project on a clean machine after every change, with PostgreSQL 14, 16 and 18, and fails if any result comes out different. The badge at the top shows the latest run.

## Data and limits

- Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle, licensed CC BY-NC-SA 4.0. I used [this GitHub copy](https://github.com/dujiaying/olist). The files here are compressed, the review comment text is removed, and I left out the tables this project doesn't use (locations, products and payments). They stay under the same license.
- The copy has 100,000 review rows. A newer download from Kaggle may have slightly different reviews.
- The dataset is a sample of orders that got a review, so it can't say anything about customers who never left one.
- "Late" means delivered on a later calendar day than the promised one. Orders that were cancelled or never arrived aren't counted, so the real picture is a bit worse.

## Can this be reused?

**Only for non-commercial use.** The data belongs to Olist and is shared under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). That covers the files in `data/` and what I made from them: `results/`, `docs/data.js` and the pictures. You can share or adapt them if you credit Olist, link the license, say what you changed, and keep the same license. You can't use them commercially.

The results describe one marketplace from 2016 to 2018. Please don't apply them to other companies or to today.

## Credit

If you use this code or refer to it, you need to credit me and link to this repository:

> Shivya Kalra (7shivya7). *Late deliveries at an online marketplace.* 2026. https://github.com/7shivya7/olist-delivery-sql

This covers what's in this repository: the SQL, the dashboard and the write-up. The data and the results made from it keep Olist's license, described above.
