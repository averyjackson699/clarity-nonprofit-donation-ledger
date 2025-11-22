;; Nonprofit Donation Ledger Core Contract
;; Transparent donation tracking, expenditure logging, donor governance, and impact verification

;; ============================================
;; Constants
;; ============================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_PROJECT_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_VOTED (err u103))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_INVALID_PROJECT (err u106))
(define-constant ERR_EXPENDITURE_NOT_FOUND (err u107))

;; Proposal status constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_EXECUTED u2)
(define-constant STATUS_REJECTED u3)

;; ============================================
;; Data Variables
;; ============================================

(define-data-var project-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var expenditure-counter uint u0)
(define-data-var impact-log-counter uint u0)
(define-data-var total-donations uint u0)

;; ============================================
;; Data Maps
;; ============================================

;; Track individual donations by donor and donation ID
(define-map donations
  { donor: principal, donation-id: uint }
  { amount: uint, project-id: (optional uint), block-height: uint }
)

(define-map donor-donation-counter principal uint)

;; Project tracking
(define-map projects
  uint
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    goal: uint,
    raised: uint,
    spent: uint,
    creator: principal,
    active: bool
  }
)

;; Expenditure tracking
(define-map expenditures
  uint
  {
    project-id: uint,
    amount: uint,
    description: (string-ascii 200),
    recipient: principal,
    block-height: uint,
    verified: bool
  }
)

;; Governance proposals for fund allocation
(define-map proposals
  uint
  {
    project-id: uint,
    amount: uint,
    description: (string-ascii 200),
    proposer: principal,
    yes-votes: uint,
    no-votes: uint,
    status: uint,
    end-block: uint
  }
)

;; Track votes per proposal per donor
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Impact logs for completed projects
(define-map impact-logs
  uint
  {
    project-id: uint,
    description: (string-ascii 300),
    beneficiaries: uint,
    verifier: principal,
    block-height: uint
  }
)

;; Track total donations per donor
(define-map donor-totals principal uint)

;; ============================================
;; Public Functions - Donations
;; ============================================

(define-public (donate (amount uint) (project-id (optional uint)))
  (let
    (
      (donor tx-sender)
      (donation-id (default-to u0 (map-get? donor-donation-counter donor)))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Verify project exists if specified
    (match project-id
      pid (asserts! (is-some (map-get? projects pid)) ERR_PROJECT_NOT_FOUND)
      true
    )
    
    ;; Record donation
    (map-set donations
      { donor: donor, donation-id: donation-id }
      { amount: amount, project-id: project-id, block-height: stacks-block-height }
    )
    
    ;; Update counters
    (map-set donor-donation-counter donor (+ donation-id u1))
    (var-set total-donations (+ (var-get total-donations) amount))
    
    ;; Update donor total
    (map-set donor-totals donor
      (+ amount (default-to u0 (map-get? donor-totals donor)))
    )
    
    ;; Update project raised amount if specified
    (match project-id
      pid
        (match (map-get? projects pid)
          project
            (map-set projects pid (merge project { raised: (+ (get raised project) amount) }))
          false
        )
      true
    )
    
    (ok donation-id)
  )
)

;; ============================================
;; Public Functions - Project Management
;; ============================================

(define-public (create-project (name (string-ascii 50)) (description (string-ascii 200)) (goal uint))
  (let
    (
      (project-id (+ (var-get project-counter) u1))
    )
    (asserts! (> goal u0) ERR_INVALID_AMOUNT)
    
    (map-set projects project-id
      {
        name: name,
        description: description,
        goal: goal,
        raised: u0,
        spent: u0,
        creator: tx-sender,
        active: true
      }
    )
    
    (var-set project-counter project-id)
    (ok project-id)
  )
)

(define-public (deactivate-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get creator project)) ERR_UNAUTHORIZED)
    
    (map-set projects project-id (merge project { active: false }))
    (ok true)
  )
)

;; ============================================
;; Public Functions - Expenditure Logging
;; ============================================

(define-public (log-expenditure (project-id uint) (amount uint) (description (string-ascii 200)) (recipient principal))
  (let
    (
      (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
      (expenditure-id (+ (var-get expenditure-counter) u1))
    )
    (asserts! (is-eq tx-sender (get creator project)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= (+ (get spent project) amount) (get raised project)) ERR_INSUFFICIENT_FUNDS)
    
    (map-set expenditures expenditure-id
      {
        project-id: project-id,
        amount: amount,
        description: description,
        recipient: recipient,
        block-height: stacks-block-height,
        verified: false
      }
    )
    
    (map-set projects project-id
      (merge project { spent: (+ (get spent project) amount) })
    )
    
    (var-set expenditure-counter expenditure-id)
    (ok expenditure-id)
  )
)

(define-public (verify-expenditure (expenditure-id uint))
  (let
    (
      (expenditure (unwrap! (map-get? expenditures expenditure-id) ERR_EXPENDITURE_NOT_FOUND))
      (project (unwrap! (map-get? projects (get project-id expenditure)) ERR_PROJECT_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get creator project)) ERR_UNAUTHORIZED)
    
    (map-set expenditures expenditure-id (merge expenditure { verified: true }))
    (ok true)
  )
)

;; ============================================
;; Public Functions - Governance
;; ============================================

(define-public (create-proposal (project-id uint) (amount uint) (description (string-ascii 200)) (duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (- (get raised project) (get spent project))) ERR_INSUFFICIENT_FUNDS)
    
    (map-set proposals proposal-id
      {
        project-id: project-id,
        amount: amount,
        description: description,
        proposer: tx-sender,
        yes-votes: u0,
        no-votes: u0,
        status: STATUS_ACTIVE,
        end-block: (+ stacks-block-height duration)
      }
    )
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_ACTIVE))
      (voter-weight (default-to u0 (map-get? donor-totals tx-sender)))
    )
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
    (asserts! (< stacks-block-height (get end-block proposal)) ERR_PROPOSAL_NOT_ACTIVE)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    (asserts! (> voter-weight u0) ERR_UNAUTHORIZED)
    
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, weight: voter-weight }
    )
    
    (if vote-yes
      (map-set proposals proposal-id
        (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-weight) })
      )
      (map-set proposals proposal-id
        (merge proposal { no-votes: (+ (get no-votes proposal) voter-weight) })
      )
    )
    
    (ok true)
  )
)

;; ============================================
;; Public Functions - Impact Logging
;; ============================================

(define-public (log-impact (project-id uint) (description (string-ascii 300)) (beneficiaries uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) ERR_PROJECT_NOT_FOUND))
      (impact-id (+ (var-get impact-log-counter) u1))
    )
    (asserts! (is-eq tx-sender (get creator project)) ERR_UNAUTHORIZED)
    
    (map-set impact-logs impact-id
      {
        project-id: project-id,
        description: description,
        beneficiaries: beneficiaries,
        verifier: tx-sender,
        block-height: stacks-block-height
      }
    )
    
    (var-set impact-log-counter impact-id)
    (ok impact-id)
  )
)

;; ============================================
;; Read-Only Functions
;; ============================================

(define-read-only (get-donation (donor principal) (donation-id uint))
  (map-get? donations { donor: donor, donation-id: donation-id })
)

(define-read-only (get-project (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-expenditure (expenditure-id uint))
  (map-get? expenditures expenditure-id)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-impact-log (impact-id uint))
  (map-get? impact-logs impact-id)
)

(define-read-only (get-donor-total (donor principal))
  (default-to u0 (map-get? donor-totals donor))
)

(define-read-only (get-total-donations)
  (var-get total-donations)
)

(define-read-only (get-project-stats (project-id uint))
  (match (map-get? projects project-id)
    project
      (ok {
        raised: (get raised project),
        spent: (get spent project),
        remaining: (- (get raised project) (get spent project)),
        goal: (get goal project),
        active: (get active project)
      })
    ERR_PROJECT_NOT_FOUND
  )
)

