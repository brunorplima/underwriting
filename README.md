# Underwriting API

A Rails JSON API for small-business funding: businesses apply for funding, applications
are assessed for eligibility and risk, approved applications receive offers, and once an
offer is accepted the application is funded and its weekly payments are tracked.

## Domain

- **Business**: applies for funding. Has funding applications, and payments through them.
- **FundingApplication**: moves through `pending → under_review → approved → funded`
  (or `declined`). A funded application has a balance and a payment status
  (`no_payments`, `in_progress`, `paid_off`).
- **FundingOffer**: made on an approved application (amount, factor rate, term in weeks).
  Accepting one funds the application and declines the other offers on it.
- **Payment**: recorded against a funded application, by ACH, wire or check.

## Running it

Requires Ruby 3.3.0 (see `.ruby-version`). Uses SQLite, so there is no database server to set up.

```bash
bundle install
bin/rails db:setup   # creates the database, loads the schema and the seed data
bin/rails server
```

```bash
curl localhost:3000/api/v1/businesses/1/risk_profile
```

## Tests

```bash
bin/rails test
```

Every endpoint is covered by integration tests, and the services and models have unit tests.

## Endpoints

All under `/api/v1`.

| Endpoint | What it does |
|---|---|
| `GET /businesses`, `GET /businesses/:id` | List and show businesses |
| `GET /businesses/:id/summary` | Applications with requested and funded totals |
| `GET /businesses/:id/eligibility` | Whether the business can apply, and why not |
| `GET /businesses/:id/risk_profile` | Risk category with a score breakdown |
| `GET /businesses/:id/payment_dashboard` | Funded, paid and outstanding totals |
| `GET /funding_applications[?status=]`, `GET /funding_applications/:id` | List (optionally by status) and show applications |
| `GET /funding_applications/:id/payment_status` | Balance, payment status and payments made |
| `POST /funding_applications/:id/payments` | Record a payment on a funded application |
| `POST /funding_applications/:id/offers` | Make an offer on an approved application |
| `GET /funding_offers/:id` | Offer status |
| `PUT /funding_offers/:id/accept`, `PUT /funding_offers/:id/decline` | Accept or decline a pending offer |
| `GET /funding_offers/:id/payment_schedule` | Weekly schedule of an accepted offer |
| `GET /reports/overdue` | Funded applications with no payment in the last 30 days |
