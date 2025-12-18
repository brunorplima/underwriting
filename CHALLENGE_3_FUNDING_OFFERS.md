# Challenge 3: Funding Offers & Risk Assessment

## Context

Forward Financing has approved several business funding applications. Now we need to build the offer generation and acceptance workflow. When an application is approved, underwriters can generate funding offers with different terms. Businesses can then accept or decline these offers.

A `FundingOffer` model has been created for you with the following schema:

```
FundingOffer
├── id
├── funding_application_id (references funding_applications)
├── offered_amount (decimal)
├── factor_rate (decimal) - e.g., 1.25 means 25% fee
├── term_weeks (integer) - repayment period in weeks
├── weekly_payment (decimal) - calculated amount per week
├── total_payback (decimal) - total amount to be repaid
├── status (string) - pending/accepted/declined/expired
├── expires_at (datetime)
├── created_at
└── updated_at
```

---

## Database State

**Businesses (IDs 1-8):**
| ID | Name | Annual Revenue | Years in Operation |
|----|------|----------------|-------------------|
| 1 | Joe's Coffee Shop | $150,000 | 5 |
| 2 | Main Street Auto Repair | $320,000 | 12 |
| 3 | Green Thumb Landscaping | $85,000 | 2 |
| 4 | TechStart Solutions | $500,000 | 3 |
| 5 | Bella's Boutique | $200,000 | 7 |
| 6 | Harbor Fish Market | $420,000 | 15 |
| 7 | QuickFix Plumbing | $180,000 | 4 |
| 8 | Downtown Dental | $750,000 | 10 |

**Funding Applications (IDs 1-12):**
| ID | Business | Amount | Status | Purpose |
|----|----------|--------|--------|---------|
| 1 | Joe's Coffee (ID 1) | $25,000 | pending | Equipment upgrade |
| 2 | Joe's Coffee (ID 1) | $10,000 | funded | Inventory (paid off) |
| 3 | Main Street Auto (ID 2) | $50,000 | funded | Expansion (in progress) |
| 4 | Green Thumb (ID 3) | $15,000 | **approved** | New equipment |
| 5 | TechStart (ID 4) | $100,000 | funded | Hiring (in progress) |
| 6 | TechStart (ID 4) | $75,000 | declined | Marketing campaign |
| 7 | Bella's Boutique (ID 5) | $30,000 | funded | Inventory (in progress) |
| 8 | Harbor Fish (ID 6) | $45,000 | funded | Refrigeration (paid off) |
| 9 | QuickFix (ID 7) | $20,000 | **approved** | Vehicle purchase |
| 10 | Downtown Dental (ID 8) | $150,000 | funded | New location (in progress) |
| 11 | Harbor Fish (ID 6) | $60,000 | **approved** | Delivery fleet |
| 12 | Downtown Dental (ID 8) | $80,000 | **approved** | Equipment upgrade |

**Existing Funding Offers (IDs 1-3):**
| ID | Application ID | Offered Amount | Factor Rate | Term (weeks) | Status |
|----|----------------|----------------|-------------|--------------|--------|
| 1 | 11 (Harbor Fish) | $55,000 | 1.25 | 26 | pending |
| 2 | 12 (Downtown Dental) | $75,000 | 1.20 | 36 | pending |
| 3 | 12 (Downtown Dental) | $80,000 | 1.15 | 40 | pending |

---

## Stage 1: Generate a Funding Offer

**Endpoint:** `POST /api/v1/funding_applications/:id/offers`

**Requirements:**
- Only **approved** applications can receive offers
- Accept parameters: `offered_amount`, `factor_rate`, `term_weeks`
- Validate:
  - `factor_rate` must be between 1.10 and 1.50
  - `term_weeks` must be between 12 and 52
  - `offered_amount` must be greater than 0
- Calculate and store:
  - `total_payback = offered_amount * factor_rate`
  - `weekly_payment = total_payback / term_weeks`
- Set `status` to "pending"
- Set `expires_at` to 14 days from now
- Return the created offer with all calculated fields

**Business Logic:**
- Formula: If a business requests $20,000 with a factor rate of 1.25 over 24 weeks:
  - Total Payback = $20,000 × 1.25 = $25,000
  - Weekly Payment = $25,000 ÷ 24 = $1,041.67

---

### Test Commands for Stage 1

**Test 1: Successfully create an offer for approved application (ID 4)**
```bash
curl -X POST "http://localhost:3000/api/v1/funding_applications/4/offers" \
  -H "Content-Type: application/json" \
  -d '{"offered_amount": 15000, "factor_rate": 1.25, "term_weeks": 24}'
```

**Expected Response (Status 201):**
```json
{
  "id": 4,
  "funding_application_id": 4,
  "offered_amount": "15000.0",
  "factor_rate": "1.25",
  "term_weeks": 24,
  "weekly_payment": "781.25",
  "total_payback": "18750.0",
  "status": "pending",
  "expires_at": "<14 days from now>"
}
```

**Test 2: Attempt to create offer for non-approved application (ID 1 - pending)**
```bash
curl -X POST "http://localhost:3000/api/v1/funding_applications/1/offers" \
  -H "Content-Type: application/json" \
  -d '{"offered_amount": 20000, "factor_rate": 1.20, "term_weeks": 20}'
```

**Expected Response (Status 422):**
```json
{
  "error": "Only approved applications can receive offers"
}
```

**Test 3: Invalid factor rate (too high)**
```bash
curl -X POST "http://localhost:3000/api/v1/funding_applications/9/offers" \
  -H "Content-Type: application/json" \
  -d '{"offered_amount": 20000, "factor_rate": 1.60, "term_weeks": 24}'
```

**Expected Response (Status 422):**
```json
{
  "error": "Factor rate must be between 1.10 and 1.50"
}
```

**Test 4: Invalid term weeks (too short)**
```bash
curl -X POST "http://localhost:3000/api/v1/funding_applications/9/offers" \
  -H "Content-Type: application/json" \
  -d '{"offered_amount": 20000, "factor_rate": 1.25, "term_weeks": 8}'
```

**Expected Response (Status 422):**
```json
{
  "error": "Term weeks must be between 12 and 52"
}
```

---

## Stage 2: Accept or Decline an Offer

**Endpoints:**
- `PUT /api/v1/funding_offers/:id/accept`
- `PUT /api/v1/funding_offers/:id/decline`

**Requirements for Accept:**
- Only **pending** offers can be accepted
- When an offer is accepted:
  1. Change the offer's status to "accepted"
  2. Change the funding application's status to "funded"
  3. Update the application's `requested_amount` to the `offered_amount`
  4. Decline all other pending offers for the same application (set status to "declined")
- Return the updated offer

**Requirements for Decline:**
- Only **pending** offers can be declined
- Change the offer's status to "declined"
- Return the updated offer

---

### Test Commands for Stage 2

**Test 1: Accept offer ID 3 (Downtown Dental - $80,000 at 1.15)**
```bash
curl -X PUT "http://localhost:3000/api/v1/funding_offers/3/accept"
```

**Expected Response (Status 200):**
```json
{
  "message": "Offer accepted successfully",
  "offer": {
    "id": 3,
    "funding_application_id": 12,
    "offered_amount": "80000.0",
    "factor_rate": "1.15",
    "term_weeks": 40,
    "weekly_payment": "2300.0",
    "total_payback": "92000.0",
    "status": "accepted"
  },
  "application": {
    "id": 12,
    "status": "funded",
    "requested_amount": "80000.0"
  }
}
```

**Side Effect:** Offer ID 2 (same application) should now have status "declined"

**Test 2: Verify offer ID 2 was auto-declined**
```bash
curl "http://localhost:3000/api/v1/funding_offers/2"
```

**Expected Response (Status 200):**
```json
{
  "id": 2,
  "status": "declined"
}
```

**Test 3: Attempt to accept an already accepted offer**
```bash
curl -X PUT "http://localhost:3000/api/v1/funding_offers/3/accept"
```

**Expected Response (Status 422):**
```json
{
  "error": "Only pending offers can be accepted"
}
```

**Test 4: Decline offer ID 1**
```bash
curl -X PUT "http://localhost:3000/api/v1/funding_offers/1/decline"
```

**Expected Response (Status 200):**
```json
{
  "message": "Offer declined successfully",
  "offer": {
    "id": 1,
    "status": "declined"
  }
}
```

---

## Stage 3: Business Risk Profile

**Endpoint:** `GET /api/v1/businesses/:id/risk_profile`

**Requirements:**
Calculate a risk score (0-100) based on these factors:

1. **Years in Operation (max 25 points)**
   - 10+ years: 25 points
   - 5-9 years: 20 points
   - 3-4 years: 10 points
   - 1-2 years: 5 points
   - 0 years: 0 points

2. **Annual Revenue (max 25 points)**
   - $500,000+: 25 points
   - $250,000-$499,999: 20 points
   - $100,000-$249,999: 15 points
   - $50,000-$99,999: 10 points
   - Below $50,000: 5 points

3. **Payment History (max 30 points)**
   - Calculate: (number of funded applications paid off / total funded applications) × 30
   - If no funded applications: 15 points (neutral)

4. **Active Debt Load (max 20 points)**
   - Calculate total remaining balance across all funded applications
   - Remaining Balance / Annual Revenue ratio:
     - 0% (no debt): 20 points
     - 1-20%: 15 points
     - 21-40%: 10 points
     - 41-60%: 5 points
     - 61%+: 0 points

**Risk Categories:**
- 80-100: "Low Risk"
- 60-79: "Medium Risk"
- 40-59: "High Risk"
- 0-39: "Very High Risk"

---

### Test Commands for Stage 3

**Test 1: Risk profile for Harbor Fish Market (ID 6)**
- Years: 15 → 25 points
- Revenue: $420,000 → 20 points
- Payment History: 1 paid off / 1 funded (app 8) = 100% → 30 points
- Debt Load: $0 remaining / $420,000 = 0% → 20 points
- **Total: 95 points → Low Risk**

```bash
curl "http://localhost:3000/api/v1/businesses/6/risk_profile"
```

**Expected Response (Status 200):**
```json
{
  "business_id": 6,
  "business_name": "Harbor Fish Market",
  "risk_score": 95,
  "risk_category": "Low Risk",
  "breakdown": {
    "years_in_operation_score": 25,
    "annual_revenue_score": 20,
    "payment_history_score": 30,
    "debt_load_score": 20
  },
  "details": {
    "years_in_operation": 15,
    "annual_revenue": 420000,
    "funded_applications": 1,
    "paid_off_applications": 1,
    "total_remaining_balance": 0
  }
}
```

**Test 2: Risk profile for Green Thumb Landscaping (ID 3)**
- Years: 2 → 5 points
- Revenue: $85,000 → 10 points
- Payment History: No funded applications → 15 points (neutral)
- Debt Load: $0 / $85,000 = 0% → 20 points
- **Total: 50 points → High Risk**

```bash
curl "http://localhost:3000/api/v1/businesses/3/risk_profile"
```

**Expected Response (Status 200):**
```json
{
  "business_id": 3,
  "business_name": "Green Thumb Landscaping",
  "risk_score": 50,
  "risk_category": "High Risk",
  "breakdown": {
    "years_in_operation_score": 5,
    "annual_revenue_score": 10,
    "payment_history_score": 15,
    "debt_load_score": 20
  }
}
```

**Test 3: Risk profile for Bella's Boutique (ID 5)**
- Years: 7 → 20 points
- Revenue: $200,000 → 15 points
- Payment History: 0 paid off / 1 funded = 0% → 0 points
- Debt Load: $25,000 remaining / $200,000 = 12.5% → 15 points
- **Total: 50 points → High Risk**

```bash
curl "http://localhost:3000/api/v1/businesses/5/risk_profile"
```

**Expected Response (Status 200):**
```json
{
  "business_id": 5,
  "business_name": "Bella's Boutique",
  "risk_score": 50,
  "risk_category": "High Risk",
  "breakdown": {
    "years_in_operation_score": 20,
    "annual_revenue_score": 15,
    "payment_history_score": 0,
    "debt_load_score": 15
  }
}
```

---

## Stage 4 (Stretch): Payment Schedule

**Endpoint:** `GET /api/v1/funding_offers/:id/payment_schedule`

**Requirements:**
- Only for **accepted** offers
- Generate a weekly payment schedule showing:
  - Week number (1 to term_weeks)
  - Payment date (starting from when offer was accepted, or today for testing)
  - Payment amount (weekly_payment)
  - Running balance after payment

---

### Test Commands for Stage 4

**Test 1: Get payment schedule for accepted offer (ID 3 - after accepting in Stage 2)**
```bash
curl "http://localhost:3000/api/v1/funding_offers/3/payment_schedule"
```

**Expected Response (Status 200):**
```json
{
  "offer_id": 3,
  "total_payback": "92000.0",
  "weekly_payment": "2300.0",
  "term_weeks": 40,
  "schedule": [
    {
      "week": 1,
      "payment_date": "2024-12-23",
      "payment_amount": "2300.0",
      "remaining_balance": "89700.0"
    },
    {
      "week": 2,
      "payment_date": "2024-12-30",
      "payment_amount": "2300.0",
      "remaining_balance": "87400.0"
    },
    "... (38 more entries)",
    {
      "week": 40,
      "payment_date": "2025-09-22",
      "payment_amount": "2300.0",
      "remaining_balance": "0.0"
    }
  ]
}
```

**Test 2: Attempt to get schedule for pending offer (ID 1)**
```bash
curl "http://localhost:3000/api/v1/funding_offers/1/payment_schedule"
```

**Expected Response (Status 422):**
```json
{
  "error": "Payment schedule only available for accepted offers"
}
```

---

## Summary

| Stage | Endpoint | Key Challenges |
|-------|----------|----------------|
| 1 | POST /funding_applications/:id/offers | Calculations, validations, status checks |
| 2 | PUT /funding_offers/:id/accept or decline | State transitions, side effects, multiple model updates |
| 3 | GET /businesses/:id/risk_profile | Complex scoring algorithm, multiple data sources |
| 4 | GET /funding_offers/:id/payment_schedule | Iteration, date arithmetic, running totals |

---

## Notes

- You'll need to add routes, a controller for `FundingOffers`, and possibly a service class for complex logic
- The `FundingOffer` model already exists with the correct schema
- Consider using a service object for the risk calculation logic
- Remember to handle edge cases (missing records, invalid states, etc.)

