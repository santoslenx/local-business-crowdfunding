;; Local Business Crowdfunding Platform
;; A transparent on-chain crowdfunding system for small businesses

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-ended (err u104))
(define-constant err-campaign-active (err u105))
(define-constant err-goal-not-reached (err u106))
(define-constant err-goal-reached (err u107))
(define-constant err-not-campaign-owner (err u108))
(define-constant err-no-contribution (err u109))
(define-constant err-already-withdrawn (err u110))
(define-constant err-invalid-deadline (err u111))
(define-constant err-cannot-contribute (err u112))

;; Data Variables
(define-data-var campaign-nonce uint u0)

;; Data Maps
(define-map campaigns
  uint
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    goal-amount: uint,
    deadline: uint,
    total-raised: uint,
    withdrawn: bool,
    active: bool
  }
)

(define-map contributions
  { campaign-id: uint, contributor: principal }
  { amount: uint }
)

(define-map contributor-list
  uint
  { count: uint }
)

(define-map campaign-contributors
  { campaign-id: uint, index: uint }
  { contributor: principal }
)

;; Private Functions

(define-private (is-campaign-owner (campaign-id uint) (caller principal))
  (match (map-get? campaigns campaign-id)
    campaign (is-eq (get owner campaign) caller)
    false
  )
)

(define-private (is-campaign-active (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign
      (and
        (get active campaign)
        (< stacks-block-height (get deadline campaign))
      )
    false
  )
)

(define-private (is-campaign-ended (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (>= stacks-block-height (get deadline campaign))
    false
  )
)

(define-private (has-reached-goal (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (>= (get total-raised campaign) (get goal-amount campaign))
    false
  )
)

(define-private (add-contributor-to-list (campaign-id uint) (contributor principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? contributor-list campaign-id)))
      (index (get count current-count))
    )
    (map-set contributor-list campaign-id { count: (+ index u1) })
    (map-set campaign-contributors { campaign-id: campaign-id, index: index } { contributor: contributor })
    (ok true)
  )
)

(define-private (is-new-contributor (campaign-id uint) (contributor principal))
  (is-none (map-get? contributions { campaign-id: campaign-id, contributor: contributor }))
)

;; Public Functions

(define-public (create-campaign
  (title (string-ascii 100))
  (description (string-utf8 500))
  (goal-amount uint)
  (deadline uint)
  )
  (let
    (
      (campaign-id (var-get campaign-nonce))
    )
    (asserts! (> goal-amount u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    (asserts! (is-none (map-get? campaigns campaign-id)) err-already-exists)
    
    (map-set campaigns campaign-id
      {
        owner: tx-sender,
        title: title,
        description: description,
        goal-amount: goal-amount,
        deadline: deadline,
        total-raised: u0,
        withdrawn: false,
        active: true
      }
    )
    
    (map-set contributor-list campaign-id { count: u0 })
    (var-set campaign-nonce (+ campaign-id u1))
    (ok campaign-id)
  )
)

(define-public (contribute-to-campaign (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (existing-contribution (default-to { amount: u0 }
        (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })
      ))
      (new-total (+ (get amount existing-contribution) amount))
      (is-new (is-new-contributor campaign-id tx-sender))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-campaign-active campaign-id) err-campaign-ended)
    (asserts! (is-eq (get owner campaign) tx-sender) err-cannot-contribute)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      { amount: new-total }
    )
    
    (map-set campaigns campaign-id
      (merge campaign { total-raised: (+ (get total-raised campaign) amount) })
    )
    
    (if is-new
      (unwrap-panic (add-contributor-to-list campaign-id tx-sender))
      true
    )
    
    (ok true)
  )
)

(define-public (withdraw-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (total-amount (get total-raised campaign))
    )
    (asserts! (is-campaign-owner campaign-id tx-sender) err-not-campaign-owner)
    (asserts! (is-campaign-ended campaign-id) err-campaign-active)
    (asserts! (has-reached-goal campaign-id) err-goal-not-reached)
    (asserts! (not (get withdrawn campaign)) err-already-withdrawn)
    (asserts! (> total-amount u0) err-invalid-amount)
    
    (map-set campaigns campaign-id
      (merge campaign { withdrawn: true, active: false })
    )
    
    (as-contract (stx-transfer? total-amount tx-sender (get owner campaign)))
  )
)

(define-public (refund-contribution (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (contribution (unwrap! 
        (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })
        err-no-contribution
      ))
      (refund-amount (get amount contribution))
    )
    (asserts! (is-campaign-ended campaign-id) err-campaign-active)
    (asserts! (not (has-reached-goal campaign-id)) err-goal-reached)
    (asserts! (> refund-amount u0) err-invalid-amount)
    
    (map-delete contributions { campaign-id: campaign-id, contributor: tx-sender })
    
    (map-set campaigns campaign-id
      (merge campaign { total-raised: (- (get total-raised campaign) refund-amount) })
    )
    
    (as-contract (stx-transfer? refund-amount tx-sender tx-sender))
  )
)

(define-public (cancel-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    (asserts! (is-campaign-owner campaign-id tx-sender) err-not-campaign-owner)
    (asserts! (is-campaign-active campaign-id) err-campaign-ended)
    
    (map-set campaigns campaign-id
      (merge campaign { active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-campaign (campaign-id uint))
  (ok (unwrap! (map-get? campaigns campaign-id) err-not-found))
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (ok (unwrap! 
    (map-get? contributions { campaign-id: campaign-id, contributor: contributor })
    err-no-contribution
  ))
)

(define-read-only (get-campaign-status (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    (ok {
      is-active: (is-campaign-active campaign-id),
      is-ended: (is-campaign-ended campaign-id),
      goal-reached: (has-reached-goal campaign-id),
      withdrawn: (get withdrawn campaign)
    })
  )
)

(define-read-only (get-total-contributions (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (ok (get total-raised campaign))
    err-not-found
  )
)

(define-read-only (get-campaign-count)
  (ok (var-get campaign-nonce))
)

(define-read-only (get-contributor-count (campaign-id uint))
  (match (map-get? contributor-list campaign-id)
    list (ok (get count list))
    (ok u0)
  )
)

(define-read-only (get-campaign-contributor (campaign-id uint) (index uint))
  (ok (unwrap!
    (map-get? campaign-contributors { campaign-id: campaign-id, index: index })
    err-not-found
  ))
)

(define-read-only (calculate-progress-percentage (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign
      (let
        (
          (raised (get total-raised campaign))
          (goal (get goal-amount campaign))
        )
        (if (is-eq goal u0)
          (ok u0)
          (ok (/ (* raised u100) goal))
        )
      )
    err-not-found
  )
)

(define-read-only (get-remaining-time (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign
      (let
        (
          (deadline (get deadline campaign))
        )
        (if (>= stacks-block-height deadline)
          (ok u0)
          (ok (- deadline stacks-block-height))
        )
      )
    err-not-found
  )
)

(define-read-only (get-my-contribution (campaign-id uint))
  (match (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })
    contribution (ok (get amount contribution))
    (ok u0)
  )
)

(define-read-only (am-i-campaign-owner (campaign-id uint))
  (ok (is-campaign-owner campaign-id tx-sender))
)

(define-read-only (can-withdraw (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign
      (ok (and
        (is-campaign-owner campaign-id tx-sender)
        (is-campaign-ended campaign-id)
        (has-reached-goal campaign-id)
        (not (get withdrawn campaign))
      ))
    err-not-found
  )
)

(define-read-only (can-refund (campaign-id uint))
  (match (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })
    contribution
      (ok (and
        (is-campaign-ended campaign-id)
        (not (has-reached-goal campaign-id))
        (> (get amount contribution) u0)
      ))
    (ok false)
  )
)

;; title: business-crowdfunding
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

