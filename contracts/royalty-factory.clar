;; Royalty Factory Contract
;; On-chain royalty solution focusing on security, composability, and transparent accounting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-percentage (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-inactive (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-no-beneficiaries (err u108))

;; Data Variables
(define-data-var registry-counter uint u0)
(define-data-var instance-counter uint u0)
(define-data-var total-royalties-distributed uint u0)

;; Data Maps
(define-map registries
  uint
  {
    name: (string-ascii 50),
    creator: principal,
    created-at: uint,
    active: bool,
    total-beneficiaries: uint
  }
)

(define-map registry-beneficiaries
  { registry-id: uint, beneficiary: principal }
  {
    percentage: uint,
    total-received: uint,
    active: bool
  }
)

(define-map royalty-instances
  uint
  {
    registry-id: uint,
    name: (string-ascii 50),
    creator: principal,
    created-at: uint,
    balance: uint,
    total-distributed: uint,
    active: bool
  }
)

(define-map instance-admins
  { instance-id: uint, admin: principal }
  bool
)

(define-map registry-admins
  { registry-id: uint, admin: principal }
  bool
)

;; Private Functions
(define-private (calculate-royalty-share (balance uint) (percentage uint))
  (/ (* balance percentage) u10000)
)

(define-private (is-registry-admin (registry-id uint) (user principal))
  (default-to false (map-get? registry-admins { registry-id: registry-id, admin: user }))
)

(define-private (is-instance-admin (instance-id uint) (user principal))
  (default-to false (map-get? instance-admins { instance-id: instance-id, admin: user }))
)

;; Read-only Functions
(define-read-only (get-registry (registry-id uint))
  (ok (map-get? registries registry-id))
)

(define-read-only (get-beneficiary (registry-id uint) (beneficiary principal))
  (ok (map-get? registry-beneficiaries { registry-id: registry-id, beneficiary: beneficiary }))
)

(define-read-only (get-instance (instance-id uint))
  (ok (map-get? royalty-instances instance-id))
)

(define-read-only (get-registry-count)
  (ok (var-get registry-counter))
)

(define-read-only (get-instance-count)
  (ok (var-get instance-counter))
)

(define-read-only (get-total-royalties-distributed)
  (ok (var-get total-royalties-distributed))
)

(define-read-only (check-instance-admin (instance-id uint) (admin principal))
  (ok (is-instance-admin instance-id admin))
)

(define-read-only (check-registry-admin (registry-id uint) (admin principal))
  (ok (is-registry-admin registry-id admin))
)

;; Public Functions

;; Create a new registry for managing beneficiaries
(define-public (create-registry (name (string-ascii 50)))
  (let
    (
      (registry-id (+ (var-get registry-counter) u1))
    )
    (map-set registries registry-id
      {
        name: name,
        creator: tx-sender,
        created-at: stacks-block-height,
        active: true,
        total-beneficiaries: u0
      }
    )
    (map-set registry-admins { registry-id: registry-id, admin: tx-sender } true)
    (var-set registry-counter registry-id)
    (ok registry-id)
  )
)

;; Add a beneficiary to a registry with a percentage allocation
(define-public (add-beneficiary (registry-id uint) (beneficiary principal) (percentage uint))
  (let
    (
      (registry (unwrap! (map-get? registries registry-id) err-not-found))
    )
    (asserts! (is-registry-admin registry-id tx-sender) err-unauthorized)
    (asserts! (get active registry) err-inactive)
    (asserts! (<= percentage u10000) err-invalid-percentage)
    (asserts! (is-none (map-get? registry-beneficiaries { registry-id: registry-id, beneficiary: beneficiary })) err-already-exists)
    
    (map-set registry-beneficiaries
      { registry-id: registry-id, beneficiary: beneficiary }
      {
        percentage: percentage,
        total-received: u0,
        active: true
      }
    )
    (map-set registries registry-id
      (merge registry { total-beneficiaries: (+ (get total-beneficiaries registry) u1) })
    )
    (ok true)
  )
)

;; Update beneficiary percentage
(define-public (update-beneficiary-percentage (registry-id uint) (beneficiary principal) (new-percentage uint))
  (let
    (
      (registry (unwrap! (map-get? registries registry-id) err-not-found))
      (beneficiary-data (unwrap! (map-get? registry-beneficiaries { registry-id: registry-id, beneficiary: beneficiary }) err-not-found))
    )
    (asserts! (is-registry-admin registry-id tx-sender) err-unauthorized)
    (asserts! (get active registry) err-inactive)
    (asserts! (<= new-percentage u10000) err-invalid-percentage)
    
    (map-set registry-beneficiaries
      { registry-id: registry-id, beneficiary: beneficiary }
      (merge beneficiary-data { percentage: new-percentage })
    )
    (ok true)
  )
)

;; Create a new royalty instance
(define-public (create-instance (registry-id uint) (name (string-ascii 50)))
  (let
    (
      (instance-id (+ (var-get instance-counter) u1))
      (registry (unwrap! (map-get? registries registry-id) err-not-found))
    )
    (asserts! (get active registry) err-inactive)
    (asserts! (> (get total-beneficiaries registry) u0) err-no-beneficiaries)
    
    (map-set royalty-instances instance-id
      {
        registry-id: registry-id,
        name: name,
        creator: tx-sender,
        created-at: stacks-block-height,
        balance: u0,
        total-distributed: u0,
        active: true
      }
    )
    (map-set instance-admins { instance-id: instance-id, admin: tx-sender } true)
    (var-set instance-counter instance-id)
    (ok instance-id)
  )
)

;; Deposit royalties into an instance
(define-public (deposit-royalties (instance-id uint) (amount uint))
  (let
    (
      (instance (unwrap! (map-get? royalty-instances instance-id) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active instance) err-inactive)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set royalty-instances instance-id
      (merge instance { balance: (+ (get balance instance) amount) })
    )
    (ok true)
  )
)

;; Distribute royalties to a specific beneficiary
(define-public (distribute-to-beneficiary (instance-id uint) (beneficiary principal))
  (let
    (
      (instance (unwrap! (map-get? royalty-instances instance-id) err-not-found))
      (registry-id (get registry-id instance))
      (beneficiary-data (unwrap! (map-get? registry-beneficiaries { registry-id: registry-id, beneficiary: beneficiary }) err-not-found))
      (share (calculate-royalty-share (get balance instance) (get percentage beneficiary-data)))
    )
    (asserts! (is-instance-admin instance-id tx-sender) err-unauthorized)
    (asserts! (get active instance) err-inactive)
    (asserts! (get active beneficiary-data) err-inactive)
    (asserts! (> share u0) err-invalid-amount)
    (asserts! (>= (get balance instance) share) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? share tx-sender beneficiary)))
    
    (map-set royalty-instances instance-id
      (merge instance 
        { 
          balance: (- (get balance instance) share),
          total-distributed: (+ (get total-distributed instance) share)
        }
      )
    )
    
    (map-set registry-beneficiaries
      { registry-id: registry-id, beneficiary: beneficiary }
      (merge beneficiary-data { total-received: (+ (get total-received beneficiary-data) share) })
    )
    
    (var-set total-royalties-distributed (+ (var-get total-royalties-distributed) share))
    (ok share)
  )
)

;; Toggle registry active status
(define-public (toggle-registry-status (registry-id uint))
  (let
    (
      (registry (unwrap! (map-get? registries registry-id) err-not-found))
    )
    (asserts! (is-registry-admin registry-id tx-sender) err-unauthorized)
    (map-set registries registry-id
      (merge registry { active: (not (get active registry)) })
    )
    (ok true)
  )
)

;; Toggle instance active status
(define-public (toggle-instance-status (instance-id uint))
  (let
    (
      (instance (unwrap! (map-get? royalty-instances instance-id) err-not-found))
    )
    (asserts! (is-instance-admin instance-id tx-sender) err-unauthorized)
    (map-set royalty-instances instance-id
      (merge instance { active: (not (get active instance)) })
    )
    (ok true)
  )
)

;; Add admin to registry
(define-public (add-registry-admin (registry-id uint) (new-admin principal))
  (let
    (
      (registry (unwrap! (map-get? registries registry-id) err-not-found))
    )
    (asserts! (is-registry-admin registry-id tx-sender) err-unauthorized)
    (map-set registry-admins { registry-id: registry-id, admin: new-admin } true)
    (ok true)
  )
)

;; Add admin to instance
(define-public (add-instance-admin (instance-id uint) (new-admin principal))
  (let
    (
      (instance (unwrap! (map-get? royalty-instances instance-id) err-not-found))
    )
    (asserts! (is-instance-admin instance-id tx-sender) err-unauthorized)
    (map-set instance-admins { instance-id: instance-id, admin: new-admin } true)
    (ok true)
  )
)

;; title: royalty-factory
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

