;; SocialMesh Smart Contract
;; Theme: Social networking and connection validation
;; Where Relationships Meet Blockchain

;; Define constants
(define-constant ERR-NOT-PROFILE-OWNER (err u100))
(define-constant ERR-CONNECTION-ESTABLISHED (err u101))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u102))
(define-constant ERR-CONNECTION-INACTIVE (err u103))
(define-constant ERR-CONNECTION-NOT-MATURE (err u104))
(define-constant ERR-INVALID-CONNECTION-ID (err u105))
(define-constant ERR-SELF-VALIDATION (err u106))
(define-constant ERR-UNAUTHORIZED (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))
(define-constant ERR-INVALID-TRUST-PERCENTAGE (err u109))
(define-constant ERR-INVALID-VALIDATION-PERIOD (err u110))

;; Define limits for input validation
(define-constant MAX-REPUTATION-STAKE u1000000)
(define-constant MAX-TRUST-PERCENTAGE u100)
(define-constant MIN-VALIDATION-PERIOD u1)
(define-constant MAX-VALIDATION-PERIOD u52560) ;; ~1 year in blocks (assuming 10min blocks)
(define-constant MAX-REPUTATION-BOOST u100000)

;; Define data maps
(define-map socialmesh-connections 
  { connection-id: uint }
  {
    profile-owner: principal,
    social-validator: (optional principal),
    reputation-stake: uint,
    trust-percentage: uint,
    validation-period: uint,
    establishment-block: (optional uint),
    connection-status: (string-ascii 20)
  }
)

(define-map socialmesh-reputation principal uint)

;; Define data variables
(define-data-var socialmesh-connection-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Define functions
(define-public (create-connection-request (reputation-stake uint) (trust-percentage uint) (validation-period uint))
  (let ((connection-id (+ (var-get socialmesh-connection-counter) u1)))
    ;; Input validation
    (asserts! (and (> reputation-stake u0) (<= reputation-stake MAX-REPUTATION-STAKE)) ERR-INVALID-PARAMETERS)
    (asserts! (<= trust-percentage MAX-TRUST-PERCENTAGE) ERR-INVALID-TRUST-PERCENTAGE)
    (asserts! (and (>= validation-period MIN-VALIDATION-PERIOD) (<= validation-period MAX-VALIDATION-PERIOD)) ERR-INVALID-VALIDATION-PERIOD)
    
    (map-set socialmesh-connections 
      { connection-id: connection-id }
      {
        profile-owner: tx-sender,
        social-validator: none,
        reputation-stake: reputation-stake,
        trust-percentage: trust-percentage,
        validation-period: validation-period,
        establishment-block: none,
        connection-status: "SEEKING_VALIDATOR"
      }
    )
    (var-set socialmesh-connection-counter connection-id)
    (ok connection-id)
  )
)

(define-public (validate-social-connection (connection-id uint))
  (let (
    (connection (unwrap! (map-get? socialmesh-connections { connection-id: connection-id }) ERR-CONNECTION-INACTIVE))
    (validator-reputation (default-to u0 (map-get? socialmesh-reputation tx-sender)))
  )
    ;; Input validation
    (asserts! (> connection-id u0) ERR-INVALID-CONNECTION-ID)
    (asserts! (<= connection-id (var-get socialmesh-connection-counter)) ERR-INVALID-CONNECTION-ID)
    
    (asserts! (is-none (get social-validator connection)) ERR-CONNECTION-ESTABLISHED)
    (asserts! (>= validator-reputation (get reputation-stake connection)) ERR-INSUFFICIENT-REPUTATION)
    (asserts! (not (is-eq tx-sender (get profile-owner connection))) ERR-SELF-VALIDATION)
    
    (map-set socialmesh-connections { connection-id: connection-id }
      (merge connection { 
        social-validator: (some tx-sender),
        establishment-block: (some block-height),
        connection-status: "VALIDATED"
      })
    )
    (map-set socialmesh-reputation tx-sender (- validator-reputation (get reputation-stake connection)))
    (map-set socialmesh-reputation (get profile-owner connection) (+ (default-to u0 (map-get? socialmesh-reputation (get profile-owner connection))) (get reputation-stake connection)))
    (ok true)
  )
)

(define-public (claim-trust-rewards (connection-id uint))
  (let (
    (connection (unwrap! (map-get? socialmesh-connections { connection-id: connection-id }) ERR-CONNECTION-INACTIVE))
    (owner-reputation (default-to u0 (map-get? socialmesh-reputation tx-sender)))
    (total-reward (+ (get reputation-stake connection) (/ (* (get reputation-stake connection) (get trust-percentage connection)) u100)))
  )
    ;; Input validation
    (asserts! (> connection-id u0) ERR-INVALID-CONNECTION-ID)
    (asserts! (<= connection-id (var-get socialmesh-connection-counter)) ERR-INVALID-CONNECTION-ID)
    
    (asserts! (is-eq (get profile-owner connection) tx-sender) ERR-NOT-PROFILE-OWNER)
    (asserts! (is-eq (get connection-status connection) "VALIDATED") ERR-CONNECTION-INACTIVE)
    (asserts! (>= (- block-height (unwrap! (get establishment-block connection) ERR-CONNECTION-INACTIVE)) (get validation-period connection)) ERR-CONNECTION-NOT-MATURE)
    (asserts! (>= owner-reputation total-reward) ERR-INSUFFICIENT-REPUTATION)
    
    (map-set socialmesh-reputation tx-sender (- owner-reputation total-reward))
    (map-set socialmesh-reputation (unwrap! (get social-validator connection) ERR-CONNECTION-INACTIVE) (+ (default-to u0 (map-get? socialmesh-reputation (unwrap! (get social-validator connection) ERR-CONNECTION-INACTIVE))) total-reward))
    (map-set socialmesh-connections { connection-id: connection-id } (merge connection { connection-status: "REWARDED" }))
    (ok true)
  )
)

;; NEW FUNCTION 1: Cancel connection request (before validation)
(define-public (cancel-connection-request (connection-id uint))
  (let (
    (connection (unwrap! (map-get? socialmesh-connections { connection-id: connection-id }) ERR-INVALID-CONNECTION-ID))
  )
    ;; Input validation
    (asserts! (> connection-id u0) ERR-INVALID-CONNECTION-ID)
    (asserts! (<= connection-id (var-get socialmesh-connection-counter)) ERR-INVALID-CONNECTION-ID)
    
    (asserts! (is-eq (get profile-owner connection) tx-sender) ERR-NOT-PROFILE-OWNER)
    (asserts! (is-eq (get connection-status connection) "SEEKING_VALIDATOR") ERR-CONNECTION-ESTABLISHED)
    
    (map-set socialmesh-connections { connection-id: connection-id }
      (merge connection { connection-status: "CANCELLED" })
    )
    (ok true)
  )
)

;; NEW FUNCTION 2: Boost reputation (admin function)
(define-public (boost-user-reputation (user principal) (amount uint))
  (let (
    (current-reputation (default-to u0 (map-get? socialmesh-reputation user)))
    (new-reputation (+ current-reputation amount))
  )
    ;; Input validation and authorization
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= amount MAX-REPUTATION-BOOST) ERR-INVALID-PARAMETERS)
    
    ;; Check for overflow protection
    (asserts! (>= new-reputation current-reputation) ERR-INVALID-PARAMETERS)
    
    (map-set socialmesh-reputation user new-reputation)
    (ok true)
  )
)

;; NEW FUNCTION 3: Check if user is involved in a specific connection
(define-read-only (is-user-in-connection (user principal) (connection-id uint))
  (match (map-get? socialmesh-connections { connection-id: connection-id })
    connection (or 
      (is-eq (get profile-owner connection) user)
      (is-eq (get social-validator connection) (some user))
    )
    false
  )
)

;; Read-only functions
(define-read-only (get-connection-details (connection-id uint))
  (map-get? socialmesh-connections { connection-id: connection-id })
)

(define-read-only (get-reputation-score (profile principal))
  (default-to u0 (map-get? socialmesh-reputation profile))
)

(define-read-only (get-socialmesh-metrics)
  {
    total-connections: (var-get socialmesh-connection-counter),
    contract-name: "SocialMesh - Where Relationships Meet Blockchain"
  }
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

(define-read-only (is-connection-mature (connection-id uint))
  (match (map-get? socialmesh-connections { connection-id: connection-id })
    connection (match (get establishment-block connection)
      establishment-block (>= (- block-height establishment-block) (get validation-period connection))
      false
    )
    false
  )
)