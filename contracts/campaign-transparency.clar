;; Campaign Transparency Portal
;; A smart contract for tracking political campaign donations and expenditures in real-time

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-campaign-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-campaign-inactive (err u104))
(define-constant err-donation-limit-exceeded (err u105))
(define-constant err-invalid-campaign (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-invalid-status (err u108))

;; Data Variables
(define-data-var campaign-counter uint u0)
(define-data-var donation-counter uint u0)
(define-data-var expenditure-counter uint u0)
(define-data-var max-donation-per-donor uint u100000000)

;; Data Maps

;; Campaign storage with comprehensive information
(define-map campaigns
  { campaign-id: uint }
  {
    candidate-name: (string-ascii 100),
    office-sought: (string-ascii 100),
    campaign-manager: principal,
    spending-limit: uint,
    fundraising-goal: uint,
    status: (string-ascii 20),
    created-at: uint,
    total-received: uint,
    total-spent: uint,
    compliance-violations: uint,
    is-active: bool
  }
)

;; Donation records with donor information
(define-map donations
  { donation-id: uint }
  {
    campaign-id: uint,
    donor: principal,
    amount: uint,
    timestamp: uint,
    is-anonymous: bool,
    donor-name: (string-ascii 100),
    donor-address: (string-ascii 200),
    receipt-issued: bool
  }
)

;; Expenditure records with detailed categorization
(define-map expenditures
  { expenditure-id: uint }
  {
    campaign-id: uint,
    amount: uint,
    vendor-name: (string-ascii 100),
    vendor-address: (string-ascii 200),
    purpose: (string-ascii 200),
    category: (string-ascii 50),
    timestamp: uint,
    approved-by: principal,
    receipt-number: (string-ascii 50)
  }
)

;; Track donor contributions per campaign
(define-map donor-campaign-totals
  { donor: principal, campaign-id: uint }
  { total-donated: uint, donation-count: uint }
)

;; Track spending by category per campaign
(define-map category-spending
  { campaign-id: uint, category: (string-ascii 50) }
  { total-spent: uint, transaction-count: uint }
)

;; Campaign authorization list
(define-map authorized-campaign-staff
  { campaign-id: uint, staff-member: principal }
  { authorized: bool, role: (string-ascii 50) }
)

;; Read-only functions

;; Get campaign details by ID
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get donation details by ID
(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

;; Get expenditure details by ID
(define-read-only (get-expenditure (expenditure-id uint))
  (map-get? expenditures { expenditure-id: expenditure-id })
)

;; Calculate current campaign balance
(define-read-only (get-campaign-balance (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data (ok (- (get total-received campaign-data) (get total-spent campaign-data)))
    (err err-campaign-not-found)
  )
)

;; Get total donations for a campaign
(define-read-only (get-total-donations (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data (ok (get total-received campaign-data))
    (err err-campaign-not-found)
  )
)

;; Get total spending for a campaign
(define-read-only (get-total-spending (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data (ok (get total-spent campaign-data))
    (err err-campaign-not-found)
  )
)

;; Get donor total contributions to a specific campaign
(define-read-only (get-donor-campaign-total (donor principal) (campaign-id uint))
  (default-to 
    { total-donated: u0, donation-count: u0 }
    (map-get? donor-campaign-totals { donor: donor, campaign-id: campaign-id })
  )
)

;; Get spending by category for a campaign
(define-read-only (get-spending-by-category (campaign-id uint) (category (string-ascii 50)))
  (default-to
    { total-spent: u0, transaction-count: u0 }
    (map-get? category-spending { campaign-id: campaign-id, category: category })
  )
)

;; Check if campaign is active
(define-read-only (is-campaign-active (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data (ok (get is-active campaign-data))
    (err err-campaign-not-found)
  )
)

;; Check if user is authorized for campaign
(define-read-only (is-authorized-staff (campaign-id uint) (staff-member principal))
  (default-to
    { authorized: false, role: "" }
    (map-get? authorized-campaign-staff { campaign-id: campaign-id, staff-member: staff-member })
  )
)

;; Get current campaign counter
(define-read-only (get-campaign-counter)
  (ok (var-get campaign-counter))
)

;; Get current donation counter
(define-read-only (get-donation-counter)
  (ok (var-get donation-counter))
)

;; Get current expenditure counter
(define-read-only (get-expenditure-counter)
  (ok (var-get expenditure-counter))
)

;; Public functions

;; Register a new campaign
(define-public (register-campaign 
  (candidate-name (string-ascii 100))
  (office-sought (string-ascii 100))
  (spending-limit uint)
  (fundraising-goal uint)
)
  (let
    (
      (new-campaign-id (+ (var-get campaign-counter) u1))
    )
    (asserts! (> spending-limit u0) err-invalid-amount)
    (asserts! (> fundraising-goal u0) err-invalid-amount)
    
    (map-set campaigns
      { campaign-id: new-campaign-id }
      {
        candidate-name: candidate-name,
        office-sought: office-sought,
        campaign-manager: tx-sender,
        spending-limit: spending-limit,
        fundraising-goal: fundraising-goal,
        status: "active",
        created-at: stacks-block-height,
        total-received: u0,
        total-spent: u0,
        compliance-violations: u0,
        is-active: true
      }
    )
    
    (map-set authorized-campaign-staff
      { campaign-id: new-campaign-id, staff-member: tx-sender }
      { authorized: true, role: "manager" }
    )
    
    (var-set campaign-counter new-campaign-id)
    (ok new-campaign-id)
  )
)

;; Record a donation to a campaign
(define-public (record-donation
  (campaign-id uint)
  (amount uint)
  (is-anonymous bool)
  (donor-name (string-ascii 100))
  (donor-address (string-ascii 200))
)
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
      (new-donation-id (+ (var-get donation-counter) u1))
      (donor-totals (get-donor-campaign-total tx-sender campaign-id))
      (new-donor-total (+ (get total-donated donor-totals) amount))
    )
    (asserts! (get is-active campaign) err-campaign-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= new-donor-total (var-get max-donation-per-donor)) err-donation-limit-exceeded)
    
    (map-set donations
      { donation-id: new-donation-id }
      {
        campaign-id: campaign-id,
        donor: tx-sender,
        amount: amount,
        timestamp: stacks-block-height,
        is-anonymous: is-anonymous,
        donor-name: donor-name,
        donor-address: donor-address,
        receipt-issued: true
      }
    )
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { total-received: (+ (get total-received campaign) amount) })
    )
    
    (map-set donor-campaign-totals
      { donor: tx-sender, campaign-id: campaign-id }
      { 
        total-donated: new-donor-total,
        donation-count: (+ (get donation-count donor-totals) u1)
      }
    )
    
    (var-set donation-counter new-donation-id)
    (ok new-donation-id)
  )
)

;; Record an expenditure for a campaign
(define-public (record-expenditure
  (campaign-id uint)
  (amount uint)
  (vendor-name (string-ascii 100))
  (vendor-address (string-ascii 200))
  (purpose (string-ascii 200))
  (category (string-ascii 50))
  (receipt-number (string-ascii 50))
)
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
      (new-expenditure-id (+ (var-get expenditure-counter) u1))
      (current-balance (- (get total-received campaign) (get total-spent campaign)))
      (category-totals (get-spending-by-category campaign-id category))
      (auth-check (get authorized (is-authorized-staff campaign-id tx-sender)))
    )
    (asserts! (or (is-eq tx-sender (get campaign-manager campaign)) auth-check) err-unauthorized)
    (asserts! (get is-active campaign) err-campaign-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-funds)
    (asserts! (<= (+ (get total-spent campaign) amount) (get spending-limit campaign)) err-invalid-amount)
    
    (map-set expenditures
      { expenditure-id: new-expenditure-id }
      {
        campaign-id: campaign-id,
        amount: amount,
        vendor-name: vendor-name,
        vendor-address: vendor-address,
        purpose: purpose,
        category: category,
        timestamp: stacks-block-height,
        approved-by: tx-sender,
        receipt-number: receipt-number
      }
    )
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { total-spent: (+ (get total-spent campaign) amount) })
    )
    
    (map-set category-spending
      { campaign-id: campaign-id, category: category }
      {
        total-spent: (+ (get total-spent category-totals) amount),
        transaction-count: (+ (get transaction-count category-totals) u1)
      }
    )
    
    (var-set expenditure-counter new-expenditure-id)
    (ok new-expenditure-id)
  )
)

;; Update campaign status
(define-public (update-campaign-status (campaign-id uint) (new-status (string-ascii 20)))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender (get campaign-manager campaign)) err-unauthorized)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: new-status })
    )
    
    (ok true)
  )
)

;; Activate or deactivate a campaign
(define-public (set-campaign-active (campaign-id uint) (active bool))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender (get campaign-manager campaign)) err-unauthorized)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { is-active: active })
    )
    
    (ok true)
  )
)

;; Add authorized staff member to campaign
(define-public (authorize-staff (campaign-id uint) (staff-member principal) (role (string-ascii 50)))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender (get campaign-manager campaign)) err-unauthorized)
    
    (map-set authorized-campaign-staff
      { campaign-id: campaign-id, staff-member: staff-member }
      { authorized: true, role: role }
    )
    
    (ok true)
  )
)

;; Remove authorized staff member from campaign
(define-public (revoke-staff-authorization (campaign-id uint) (staff-member principal))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender (get campaign-manager campaign)) err-unauthorized)
    
    (map-set authorized-campaign-staff
      { campaign-id: campaign-id, staff-member: staff-member }
      { authorized: false, role: "" }
    )
    
    (ok true)
  )
)

;; Report compliance violation
(define-public (report-violation (campaign-id uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { compliance-violations: (+ (get compliance-violations campaign) u1) })
    )
    
    (ok true)
  )
)

;; Update maximum donation limit per donor
(define-public (update-max-donation (new-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (> new-limit u0) err-invalid-amount)
    (var-set max-donation-per-donor new-limit)
    (ok true)
  )
)

