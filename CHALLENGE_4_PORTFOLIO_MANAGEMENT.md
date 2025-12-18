# Challenge 4: Portfolio Management & Status Workflows

## Context

Forward Financing needs advanced portfolio analytics and a robust status transition system with audit trails. This challenge focuses on complex aggregations, state machine workflows, bulk operations, and projections.

A `StatusTransition` model has been created for you:

```
StatusTransition
├── id
├── funding_application_id (references funding_applications)
├── from_status (string)
├── to_status (string)
├── transitioned_by (string) - email of person making the change
├── notes (text)
├── transitioned_at (datetime)
├── created_at
└── updated_at
```

---

## Database State

**Businesses (IDs 1-12):**
| ID | Name | Industry | Annual Revenue | Years |
|----|------|----------|----------------|-------|
| 1 | Joe's Coffee Shop | Food & Beverage | $150,000 | 5 |
| 2 | Harbor Fish Market | Food & Beverage | $420,000 | 15 |
| 3 | Pizza Palace | Food & Beverage | $280,000 | 8 |
| 4 | TechStart Solutions | Technology | $500,000 | 3 |
| 5 | CloudNine Software | Technology | $750,000 | 6 |
| 6 | Bella's Boutique | Retail | $200,000 | 7 |
| 7 | Urban Outfitters Plus | Retail | $350,000 | 4 |
| 8 | Downtown Dental | Healthcare | $850,000 | 10 |
| 9 | Family Care Clinic | Healthcare | $620,000 | 12 |
| 10 | Green Thumb Landscaping | Services | $85,000 | 2 |
| 11 | QuickFix Plumbing | Services | $180,000 | 4 |
| 12 | Main Street Auto Repair | Automotive | $320,000 | 12 |

**Funding Applications (IDs 1-20):**
| ID | Business | Amount | Status | Purpose |
|----|----------|--------|--------|---------|
| 1 | Joe's Coffee (1) | $25,000 | pending | Equipment upgrade |
| 2 | Joe's Coffee (1) | $10,000 | funded | Inventory (paid off) |
| 3 | Harbor Fish (2) | $45,000 | funded | Refrigeration (paid off) |
| 4 | Harbor Fish (2) | $60,000 | under_review | Delivery fleet |
| 5 | Pizza Palace (3) | $35,000 | approved | Oven replacement |
| 6 | Pizza Palace (3) | $20,000 | funded | Marketing ($8k remaining) |
| 7 | TechStart (4) | $100,000 | funded | Hiring ($40k remaining) |
| 8 | TechStart (4) | $75,000 | declined | Marketing campaign |
| 9 | TechStart (4) | $50,000 | pending | Server infrastructure |
| 10 | CloudNine (5) | $120,000 | funded | Product dev ($40k remaining) |
| 11 | CloudNine (5) | $80,000 | approved | Sales team expansion |
| 12 | Bella's Boutique (6) | $30,000 | funded | Inventory ($25k remaining) |
| 13 | Urban Outfitters (7) | $40,000 | under_review | Store renovation |
| 14 | Urban Outfitters (7) | $25,000 | pending | E-commerce platform |
| 15 | Downtown Dental (8) | $150,000 | funded | New location ($60k remaining) |
| 16 | Downtown Dental (8) | $80,000 | approved | Equipment upgrade |
| 17 | Family Care (9) | $90,000 | funded | Medical equipment ($45k remaining) |
| 18 | Green Thumb (10) | $15,000 | pending | New equipment |
| 19 | QuickFix (11) | $20,000 | under_review | Vehicle purchase |
| 20 | Main Street Auto (12) | $50,000 | funded | Expansion ($15k remaining) |

**Status Summary:**
- Pending: 4 (IDs: 1, 9, 14, 18)
- Under Review: 3 (IDs: 4, 13, 19)
- Approved: 3 (IDs: 5, 11, 16)
- Declined: 1 (ID: 8)
- Funded: 9 (IDs: 2, 3, 6, 7, 10, 12, 15, 17, 20)

---

## Stage 1: Portfolio Analytics Dashboard

**Endpoint:** `GET /api/v1/portfolio/analytics`

**Requirements:**
Return a comprehensive portfolio summary with the following metrics:

1. **Overall Metrics:**
   - `total_applications`: Count of all applications
   - `total_funded_amount`: Sum of `requested_amount` for all funded applications
   - `total_outstanding_balance`: Sum of remaining balances across all funded applications
   - `total_collected`: Sum of all payments received

2. **Status Breakdown:**
   - Count of applications in each status
   - Percentage of total for each status

3. **Industry Breakdown:**
   - For each industry, show:
     - Number of businesses
     - Number of funded applications
     - Total funded amount
     - Total outstanding balance
     - Collection rate (total_collected / total_funded_amount * 100)

4. **Top Performers:**
   - Top 3 businesses by total amount funded (across all their funded applications)

---

### Test Commands for Stage 1

```bash
curl "http://localhost:3000/api/v1/portfolio/analytics"
```

**Expected Response (Status 200):**
```json
{
  "overall": {
    "total_applications": 20,
    "total_funded_amount": 625000,
    "total_outstanding_balance": 233000,
    "total_collected": 392000
  },
  "status_breakdown": {
    "pending": { "count": 4, "percentage": 20.0 },
    "under_review": { "count": 3, "percentage": 15.0 },
    "approved": { "count": 3, "percentage": 15.0 },
    "declined": { "count": 1, "percentage": 5.0 },
    "funded": { "count": 9, "percentage": 45.0 }
  },
  "industry_breakdown": {
    "Food & Beverage": {
      "business_count": 3,
      "funded_applications": 3,
      "total_funded": 75000,
      "outstanding_balance": 8000,
      "collection_rate": 89.33
    },
    "Technology": {
      "business_count": 2,
      "funded_applications": 2,
      "total_funded": 220000,
      "outstanding_balance": 80000,
      "collection_rate": 63.64
    },
    "Retail": {
      "business_count": 2,
      "funded_applications": 1,
      "total_funded": 30000,
      "outstanding_balance": 25000,
      "collection_rate": 16.67
    },
    "Healthcare": {
      "business_count": 2,
      "funded_applications": 2,
      "total_funded": 240000,
      "outstanding_balance": 105000,
      "collection_rate": 56.25
    },
    "Services": {
      "business_count": 2,
      "funded_applications": 0,
      "total_funded": 0,
      "outstanding_balance": 0,
      "collection_rate": 0
    },
    "Automotive": {
      "business_count": 1,
      "funded_applications": 1,
      "total_funded": 50000,
      "outstanding_balance": 15000,
      "collection_rate": 70.0
    }
  },
  "top_performers": [
    { "business_id": 8, "business_name": "Downtown Dental", "total_funded": 150000 },
    { "business_id": 5, "business_name": "CloudNine Software", "total_funded": 120000 },
    { "business_id": 4, "business_name": "TechStart Solutions", "total_funded": 100000 }
  ]
}
```

---

## Stage 2: Status Transition with Audit Trail

**Endpoint:** `PUT /api/v1/funding_applications/:id/transition`

**Requirements:**

1. **Valid Transitions Only:**
   ```
   pending → under_review
   pending → declined
   under_review → approved
   under_review → declined
   approved → funded
   approved → declined
   ```
   Any other transition is invalid.

2. **Required Parameters:**
   - `to_status`: The target status
   - `transitioned_by`: Email of the person making the change
   - `notes`: Optional notes about the transition

3. **On Successful Transition:**
   - Update the application's status
   - Create a `StatusTransition` record with all details
   - Return the updated application and the transition record

4. **Validation:**
   - Cannot transition to the same status
   - Cannot transition from `funded` or `declined` (terminal states)
   - `transitioned_by` must be a valid email format

---

### Test Commands for Stage 2

**Test 1: Valid transition (pending → under_review)**
```bash
curl -X PUT "http://localhost:3000/api/v1/funding_applications/1/transition" \
  -H "Content-Type: application/json" \
  -d '{"to_status": "under_review", "transitioned_by": "reviewer@forwardfinancing.com", "notes": "Starting initial review"}'
```

**Expected Response (Status 200):**
```json
{
  "message": "Status transition successful",
  "application": {
    "id": 1,
    "status": "under_review",
    "business_id": 1,
    "requested_amount": "25000.0"
  },
  "transition": {
    "id": 4,
    "from_status": "pending",
    "to_status": "under_review",
    "transitioned_by": "reviewer@forwardfinancing.com",
    "notes": "Starting initial review",
    "transitioned_at": "2024-12-18T..."
  }
}
```

**Test 2: Invalid transition (pending → funded)**
```bash
curl -X PUT "http://localhost:3000/api/v1/funding_applications/9/transition" \
  -H "Content-Type: application/json" \
  -d '{"to_status": "funded", "transitioned_by": "admin@forwardfinancing.com"}'
```

**Expected Response (Status 422):**
```json
{
  "error": "Invalid transition from pending to funded"
}
```

**Test 3: Transition from terminal state (declined → pending)**
```bash
curl -X PUT "http://localhost:3000/api/v1/funding_applications/8/transition" \
  -H "Content-Type: application/json" \
  -d '{"to_status": "pending", "transitioned_by": "admin@forwardfinancing.com"}'
```

**Expected Response (Status 422):**
```json
{
  "error": "Cannot transition from terminal status: declined"
}
```

**Test 4: Get transition history for an application**
```bash
curl "http://localhost:3000/api/v1/funding_applications/7/transitions"
```

**Expected Response (Status 200):**
```json
{
  "application_id": 7,
  "current_status": "funded",
  "transitions": [
    {
      "from_status": "pending",
      "to_status": "under_review",
      "transitioned_by": "john.doe@forwardfinancing.com",
      "notes": "Initial review started",
      "transitioned_at": "..."
    },
    {
      "from_status": "under_review",
      "to_status": "approved",
      "transitioned_by": "jane.smith@forwardfinancing.com",
      "notes": "Approved after document verification",
      "transitioned_at": "..."
    },
    {
      "from_status": "approved",
      "to_status": "funded",
      "transitioned_by": "system@forwardfinancing.com",
      "notes": "Funds disbursed",
      "transitioned_at": "..."
    }
  ]
}
```

---

## Stage 3: Bulk Status Transitions

**Endpoint:** `POST /api/v1/funding_applications/bulk_transition`

**Requirements:**

1. **Accept an array of transition requests:**
   ```json
   {
     "transitions": [
       { "application_id": 1, "to_status": "under_review" },
       { "application_id": 9, "to_status": "under_review" },
       { "application_id": 18, "to_status": "declined" }
     ],
     "transitioned_by": "batch@forwardfinancing.com",
     "notes": "Batch processing"
   }
   ```

2. **Process each transition independently:**
   - Valid transitions succeed
   - Invalid transitions fail but don't affect others
   - Return detailed results for each

3. **Response should include:**
   - `successful`: Array of successfully transitioned applications
   - `failed`: Array of failed transitions with error reasons
   - `summary`: Count of successes and failures

---

### Test Commands for Stage 3

**Test 1: Bulk transition with mixed results**
```bash
curl -X POST "http://localhost:3000/api/v1/funding_applications/bulk_transition" \
  -H "Content-Type: application/json" \
  -d '{
    "transitions": [
      { "application_id": 14, "to_status": "under_review" },
      { "application_id": 18, "to_status": "under_review" },
      { "application_id": 8, "to_status": "pending" },
      { "application_id": 9, "to_status": "funded" }
    ],
    "transitioned_by": "batch@forwardfinancing.com",
    "notes": "End of day batch processing"
  }'
```

**Expected Response (Status 200):**
```json
{
  "summary": {
    "total": 4,
    "successful": 2,
    "failed": 2
  },
  "successful": [
    {
      "application_id": 14,
      "from_status": "pending",
      "to_status": "under_review"
    },
    {
      "application_id": 18,
      "from_status": "pending",
      "to_status": "under_review"
    }
  ],
  "failed": [
    {
      "application_id": 8,
      "from_status": "declined",
      "to_status": "pending",
      "error": "Cannot transition from terminal status: declined"
    },
    {
      "application_id": 9,
      "from_status": "pending",
      "to_status": "funded",
      "error": "Invalid transition from pending to funded"
    }
  ]
}
```

---

## Stage 4 (Stretch): Cash Flow Projection

**Endpoint:** `GET /api/v1/portfolio/cash_flow_projection`

**Requirements:**

Calculate projected cash inflows for the next 12 weeks based on:
1. All funded applications with outstanding balances
2. Assume consistent weekly payments (outstanding_balance / remaining_weeks)
3. For simplicity, assume each funded app has 20 weeks remaining

**Parameters:**
- `weeks` (optional, default 12): Number of weeks to project

**Response:**
- Weekly breakdown showing:
  - Week number
  - Start date
  - Projected collections
  - Cumulative collections
  - Remaining portfolio balance

---

### Test Commands for Stage 4

```bash
curl "http://localhost:3000/api/v1/portfolio/cash_flow_projection?weeks=8"
```

**Expected Response (Status 200):**
```json
{
  "projection_parameters": {
    "weeks_projected": 8,
    "total_outstanding": 233000,
    "assumed_remaining_weeks": 20,
    "weekly_collection_rate": 11650
  },
  "weekly_projection": [
    {
      "week": 1,
      "start_date": "2024-12-23",
      "projected_collections": 11650,
      "cumulative_collections": 11650,
      "remaining_balance": 221350
    },
    {
      "week": 2,
      "start_date": "2024-12-30",
      "projected_collections": 11650,
      "cumulative_collections": 23300,
      "remaining_balance": 209700
    },
    "... (6 more weeks)"
  ],
  "summary": {
    "total_projected_collections": 93200,
    "projected_remaining_after_period": 139800
  }
}
```

---

## Summary

| Stage | Endpoint | Key Challenges |
|-------|----------|----------------|
| 1 | GET /portfolio/analytics | Complex aggregations, industry grouping, percentage calculations |
| 2 | PUT /funding_applications/:id/transition | State machine, audit trail, validation rules |
| 3 | POST /funding_applications/bulk_transition | Batch processing, partial failure handling, detailed reporting |
| 4 | GET /portfolio/cash_flow_projection | Financial projections, iterative calculations |

---

## Notes

- Stage 1 requires complex SQL/ActiveRecord queries with grouping
- Stage 2 requires implementing a simple state machine pattern
- Stage 3 requires handling partial failures gracefully
- Consider using a service object for the state machine logic
- The `StatusTransition` model already exists with the correct schema
- You'll need to add `has_many :status_transitions` to `FundingApplication`

