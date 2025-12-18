# Clear existing data
StatusTransition.destroy_all
FundingOffer.destroy_all
Payment.destroy_all
FundingApplication.destroy_all
Business.destroy_all

# Create businesses across different industries
businesses_data = [
  # Food & Beverage (3 businesses)
  { name: "Joe's Coffee Shop", email: "joe@joescoffee.com", annual_revenue: 150_000, years_in_operation: 5, industry: "Food & Beverage" },
  { name: "Harbor Fish Market", email: "orders@harborfish.com", annual_revenue: 420_000, years_in_operation: 15, industry: "Food & Beverage" },
  { name: "Pizza Palace", email: "info@pizzapalace.com", annual_revenue: 280_000, years_in_operation: 8, industry: "Food & Beverage" },
  
  # Technology (2 businesses)
  { name: "TechStart Solutions", email: "hello@techstart.io", annual_revenue: 500_000, years_in_operation: 3, industry: "Technology" },
  { name: "CloudNine Software", email: "contact@cloudnine.dev", annual_revenue: 750_000, years_in_operation: 6, industry: "Technology" },
  
  # Retail (2 businesses)
  { name: "Bella's Boutique", email: "bella@bellasboutique.com", annual_revenue: 200_000, years_in_operation: 7, industry: "Retail" },
  { name: "Urban Outfitters Plus", email: "sales@urbanplus.com", annual_revenue: 350_000, years_in_operation: 4, industry: "Retail" },
  
  # Healthcare (2 businesses)
  { name: "Downtown Dental", email: "appointments@downtowndental.com", annual_revenue: 850_000, years_in_operation: 10, industry: "Healthcare" },
  { name: "Family Care Clinic", email: "info@familycare.com", annual_revenue: 620_000, years_in_operation: 12, industry: "Healthcare" },
  
  # Services (3 businesses)
  { name: "Green Thumb Landscaping", email: "info@greenthumb.com", annual_revenue: 85_000, years_in_operation: 2, industry: "Services" },
  { name: "QuickFix Plumbing", email: "service@quickfixplumbing.com", annual_revenue: 180_000, years_in_operation: 4, industry: "Services" },
  { name: "Main Street Auto Repair", email: "contact@mainstreetauto.com", annual_revenue: 320_000, years_in_operation: 12, industry: "Automotive" }
]

businesses = businesses_data.map { |data| Business.create!(data) }

# Create funding applications with varied statuses
# IDs will be 1-20 after reset
applications_data = [
  # Joe's Coffee (ID 1) - 2 applications
  { business: businesses[0], requested_amount: 25_000, status: "pending", purpose: "Equipment upgrade", submitted_at: 2.days.ago },
  { business: businesses[0], requested_amount: 10_000, status: "funded", purpose: "Inventory purchase", submitted_at: 3.months.ago },
  
  # Harbor Fish (ID 2) - 2 applications  
  { business: businesses[1], requested_amount: 45_000, status: "funded", purpose: "Refrigeration units", submitted_at: 8.months.ago },
  { business: businesses[1], requested_amount: 60_000, status: "under_review", purpose: "Delivery fleet", submitted_at: 3.days.ago },
  
  # Pizza Palace (ID 3) - 2 applications
  { business: businesses[2], requested_amount: 35_000, status: "approved", purpose: "Oven replacement", submitted_at: 1.week.ago },
  { business: businesses[2], requested_amount: 20_000, status: "funded", purpose: "Marketing campaign", submitted_at: 6.months.ago },
  
  # TechStart (ID 4) - 3 applications
  { business: businesses[3], requested_amount: 100_000, status: "funded", purpose: "Hiring", submitted_at: 4.months.ago },
  { business: businesses[3], requested_amount: 75_000, status: "declined", purpose: "Marketing campaign", submitted_at: 6.months.ago },
  { business: businesses[3], requested_amount: 50_000, status: "pending", purpose: "Server infrastructure", submitted_at: 1.day.ago },
  
  # CloudNine (ID 5) - 2 applications
  { business: businesses[4], requested_amount: 120_000, status: "funded", purpose: "Product development", submitted_at: 5.months.ago },
  { business: businesses[4], requested_amount: 80_000, status: "approved", purpose: "Sales team expansion", submitted_at: 4.days.ago },
  
  # Bella's Boutique (ID 6) - 1 application
  { business: businesses[5], requested_amount: 30_000, status: "funded", purpose: "Inventory", submitted_at: 5.months.ago },
  
  # Urban Outfitters Plus (ID 7) - 2 applications
  { business: businesses[6], requested_amount: 40_000, status: "under_review", purpose: "Store renovation", submitted_at: 5.days.ago },
  { business: businesses[6], requested_amount: 25_000, status: "pending", purpose: "E-commerce platform", submitted_at: 2.days.ago },
  
  # Downtown Dental (ID 8) - 2 applications
  { business: businesses[7], requested_amount: 150_000, status: "funded", purpose: "New location", submitted_at: 10.months.ago },
  { business: businesses[7], requested_amount: 80_000, status: "approved", purpose: "Equipment upgrade", submitted_at: 4.days.ago },
  
  # Family Care Clinic (ID 9) - 1 application
  { business: businesses[8], requested_amount: 90_000, status: "funded", purpose: "Medical equipment", submitted_at: 7.months.ago },
  
  # Green Thumb (ID 10) - 1 application
  { business: businesses[9], requested_amount: 15_000, status: "pending", purpose: "New equipment", submitted_at: 1.day.ago },
  
  # QuickFix Plumbing (ID 11) - 1 application
  { business: businesses[10], requested_amount: 20_000, status: "under_review", purpose: "Vehicle purchase", submitted_at: 5.days.ago },
  
  # Main Street Auto (ID 12) - 1 application
  { business: businesses[11], requested_amount: 50_000, status: "funded", purpose: "Expansion", submitted_at: 6.months.ago }
]

applications = applications_data.map { |data| FundingApplication.create!(data) }

# Create payments for funded applications
# App 2 (Joe's Coffee - $10,000) - Fully paid off
Payment.create!(funding_application: applications[1], amount: 2500, payment_date: 2.months.ago, payment_method: "ach", reference_number: "PAY-001")
Payment.create!(funding_application: applications[1], amount: 2500, payment_date: 6.weeks.ago, payment_method: "ach", reference_number: "PAY-002")
Payment.create!(funding_application: applications[1], amount: 2500, payment_date: 1.month.ago, payment_method: "ach", reference_number: "PAY-003")
Payment.create!(funding_application: applications[1], amount: 2500, payment_date: 2.weeks.ago, payment_method: "ach", reference_number: "PAY-004")

# App 3 (Harbor Fish - $45,000) - Fully paid off
Payment.create!(funding_application: applications[2], amount: 15000, payment_date: 7.months.ago, payment_method: "ach", reference_number: "PAY-005")
Payment.create!(funding_application: applications[2], amount: 15000, payment_date: 5.months.ago, payment_method: "ach", reference_number: "PAY-006")
Payment.create!(funding_application: applications[2], amount: 15000, payment_date: 3.months.ago, payment_method: "ach", reference_number: "PAY-007")

# App 6 (Pizza Palace - $20,000) - Partially paid ($12,000 of $20,000)
Payment.create!(funding_application: applications[5], amount: 6000, payment_date: 5.months.ago, payment_method: "wire", reference_number: "PAY-008")
Payment.create!(funding_application: applications[5], amount: 6000, payment_date: 3.months.ago, payment_method: "wire", reference_number: "PAY-009")

# App 7 (TechStart - $100,000) - Partially paid ($60,000 of $100,000)
Payment.create!(funding_application: applications[6], amount: 20000, payment_date: 3.months.ago, payment_method: "ach", reference_number: "PAY-010")
Payment.create!(funding_application: applications[6], amount: 20000, payment_date: 2.months.ago, payment_method: "ach", reference_number: "PAY-011")
Payment.create!(funding_application: applications[6], amount: 20000, payment_date: 1.month.ago, payment_method: "ach", reference_number: "PAY-012")

# App 10 (CloudNine - $120,000) - Partially paid ($80,000 of $120,000)
Payment.create!(funding_application: applications[9], amount: 40000, payment_date: 4.months.ago, payment_method: "wire", reference_number: "PAY-013")
Payment.create!(funding_application: applications[9], amount: 40000, payment_date: 2.months.ago, payment_method: "wire", reference_number: "PAY-014")

# App 12 (Bella's Boutique - $30,000) - Just started ($5,000 of $30,000)
Payment.create!(funding_application: applications[11], amount: 5000, payment_date: 1.week.ago, payment_method: "check", reference_number: "PAY-015")

# App 15 (Downtown Dental - $150,000) - Partially paid ($90,000 of $150,000)
Payment.create!(funding_application: applications[14], amount: 30000, payment_date: 9.months.ago, payment_method: "wire", reference_number: "PAY-016")
Payment.create!(funding_application: applications[14], amount: 30000, payment_date: 7.months.ago, payment_method: "wire", reference_number: "PAY-017")
Payment.create!(funding_application: applications[14], amount: 30000, payment_date: 5.months.ago, payment_method: "wire", reference_number: "PAY-018")

# App 17 (Family Care - $90,000) - Partially paid ($45,000 of $90,000)
Payment.create!(funding_application: applications[16], amount: 22500, payment_date: 6.months.ago, payment_method: "ach", reference_number: "PAY-019")
Payment.create!(funding_application: applications[16], amount: 22500, payment_date: 4.months.ago, payment_method: "ach", reference_number: "PAY-020")

# App 20 (Main Street Auto - $50,000) - Partially paid ($35,000 of $50,000)
Payment.create!(funding_application: applications[19], amount: 10000, payment_date: 5.months.ago, payment_method: "wire", reference_number: "PAY-021")
Payment.create!(funding_application: applications[19], amount: 10000, payment_date: 4.months.ago, payment_method: "wire", reference_number: "PAY-022")
Payment.create!(funding_application: applications[19], amount: 10000, payment_date: 3.months.ago, payment_method: "wire", reference_number: "PAY-023")
Payment.create!(funding_application: applications[19], amount: 5000, payment_date: 2.months.ago, payment_method: "wire", reference_number: "PAY-024")

# Create some status transition history for a couple of applications
StatusTransition.create!(
  funding_application: applications[6], # TechStart funded app
  from_status: "pending",
  to_status: "under_review",
  transitioned_by: "john.doe@forwardfinancing.com",
  notes: "Initial review started",
  transitioned_at: 5.months.ago
)
StatusTransition.create!(
  funding_application: applications[6],
  from_status: "under_review",
  to_status: "approved",
  transitioned_by: "jane.smith@forwardfinancing.com",
  notes: "Approved after document verification",
  transitioned_at: 4.months.ago + 2.weeks
)
StatusTransition.create!(
  funding_application: applications[6],
  from_status: "approved",
  to_status: "funded",
  transitioned_by: "system@forwardfinancing.com",
  notes: "Funds disbursed",
  transitioned_at: 4.months.ago
)

puts "Created:"
puts "  #{Business.count} businesses"
puts "  #{FundingApplication.count} funding applications"
puts "  #{Payment.count} payments"
puts "  #{StatusTransition.count} status transitions"
