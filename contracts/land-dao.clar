;; Land Use Rights DAO
;; A decentralized autonomous organization for managing community farm land use rights democratically

;; =================================================================
;; CONSTANTS
;; =================================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-VOTING-ENDED (err u104))
(define-constant ERR-VOTING-NOT-ENDED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INSUFFICIENT-VOTING-POWER (err u107))
(define-constant ERR-LAND-NOT-AVAILABLE (err u108))
(define-constant ERR-LEASE-EXPIRED (err u109))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u110))
(define-constant ERR-NOT-MEMBER (err u111))

(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks
(define-constant MIN-VOTING-POWER u1)
(define-constant LAND-STATUS-AVAILABLE u0)
(define-constant LAND-STATUS-LEASED u1)
(define-constant LAND-STATUS-RESERVED u2)
(define-constant PROPOSAL-STATUS-ACTIVE u0)
(define-constant PROPOSAL-STATUS-APPROVED u1)
(define-constant PROPOSAL-STATUS-REJECTED u2)
(define-constant PROPOSAL-STATUS-EXECUTED u3)

;; =================================================================
;; DATA MAPS AND VARS
;; =================================================================

;; Global counters
(define-data-var next-land-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var next-lease-id uint u1)
(define-data-var total-members uint u0)

;; Land registry: stores information about each land plot
(define-map lands
  { land-id: uint }
  {
    owner: principal,
    size: uint, ;; in square meters
    location: (string-ascii 100),
    status: uint,
    current-lessee: (optional principal),
    registration-block: uint
  }
)

;; Community members with voting rights
(define-map members
  { member: principal }
  {
    voting-power: uint,
    join-block: uint,
    active: bool,
    total-votes-cast: uint
  }
)

;; Proposals for land use and governance
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    land-id: (optional uint),
    voting-deadline: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voting-power: uint,
    status: uint,
    creation-block: uint
  }
)

;; Track individual votes on proposals
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true for yes, false for no
    voting-power: uint,
    block-height: uint
  }
)

;; Land lease management
(define-map leases
  { lease-id: uint }
  {
    land-id: uint,
    lessee: principal,
    lessor: principal,
    start-block: uint,
    end-block: uint,
    monthly-cost: uint,
    status: uint,
    approved: bool
  }
)

;; Track active leases by land
(define-map active-leases
  { land-id: uint }
  { lease-id: uint }
)

;; =================================================================
;; PRIVATE FUNCTIONS
;; =================================================================

(define-private (is-member (user principal))
  (match (map-get? members { member: user })
    member-data (get active member-data)
    false
  )
)

(define-private (get-member-voting-power (user principal))
  (match (map-get? members { member: user })
    member-data (if (get active member-data) (get voting-power member-data) u0)
    u0
  )
)

(define-private (is-land-available (land-id uint))
  (match (map-get? lands { land-id: land-id })
    land-data (is-eq (get status land-data) LAND-STATUS-AVAILABLE)
    false
  )
)

(define-private (calculate-proposal-result (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let
      (
        (yes-votes (get yes-votes proposal))
        (no-votes (get no-votes proposal))
        (total-votes (+ yes-votes no-votes))
      )
      (if (> total-votes u0)
        (> yes-votes no-votes)
        false
      )
    )
    false
  )
)

(define-private (is-voting-ended (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (>= stacks-block-height (get voting-deadline proposal))
    true
  )
)

;; =================================================================
;; PUBLIC FUNCTIONS - MEMBERSHIP MANAGEMENT
;; =================================================================

;; Join the community as a member
(define-public (join-community)
  (let
    (
      (caller tx-sender)
      (existing-member (map-get? members { member: caller }))
    )
    (if (is-some existing-member)
      ERR-ALREADY-EXISTS
      (begin
        (map-set members
          { member: caller }
          {
            voting-power: MIN-VOTING-POWER,
            join-block: stacks-block-height,
            active: true,
            total-votes-cast: u0
          }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
      )
    )
  )
)

;; Increase voting power (only contract owner for now)
(define-public (increase-voting-power (member principal) (additional-power uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (match (map-get? members { member: member })
      member-data
      (begin
        (map-set members
          { member: member }
          (merge member-data { voting-power: (+ (get voting-power member-data) additional-power) })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
    ERR-UNAUTHORIZED
  )
)

;; =================================================================
;; PUBLIC FUNCTIONS - LAND MANAGEMENT
;; =================================================================

;; Register a new land plot
(define-public (register-land (size uint) (location (string-ascii 100)))
  (let
    (
      (land-id (var-get next-land-id))
      (caller tx-sender)
    )
    (if (and (> size u0) (> (len location) u0))
      (begin
        (map-set lands
          { land-id: land-id }
          {
            owner: caller,
            size: size,
            location: location,
            status: LAND-STATUS-AVAILABLE,
            current-lessee: none,
            registration-block: stacks-block-height
          }
        )
        (var-set next-land-id (+ land-id u1))
        (ok land-id)
      )
      ERR-INVALID-INPUT
    )
  )
)

;; Update land status (only land owner)
(define-public (update-land-status (land-id uint) (new-status uint))
  (match (map-get? lands { land-id: land-id })
    land-data
    (if (is-eq tx-sender (get owner land-data))
      (begin
        (map-set lands
          { land-id: land-id }
          (merge land-data { status: new-status })
        )
        (ok true)
      )
      ERR-UNAUTHORIZED
    )
    ERR-NOT-FOUND
  )
)

;; =================================================================
;; PUBLIC FUNCTIONS - PROPOSAL SYSTEM
;; =================================================================

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (land-id (optional uint)))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (caller tx-sender)
    )
    (if (is-member caller)
      (if (and (> (len title) u0) (> (len description) u0))
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            {
              proposer: caller,
              title: title,
              description: description,
              land-id: land-id,
              voting-deadline: (+ stacks-block-height VOTING-PERIOD),
              yes-votes: u0,
              no-votes: u0,
              total-voting-power: u0,
              status: PROPOSAL-STATUS-ACTIVE,
              creation-block: stacks-block-height
            }
          )
          (var-set next-proposal-id (+ proposal-id u1))
          (ok proposal-id)
        )
        ERR-INVALID-INPUT
      )
      ERR-NOT-MEMBER
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let
    (
      (caller tx-sender)
      (voter-power (get-member-voting-power caller))
    )
    (if (> voter-power u0)
      (if (is-some (map-get? votes { proposal-id: proposal-id, voter: caller }))
        ERR-ALREADY-VOTED
        (match (map-get? proposals { proposal-id: proposal-id })
          proposal
          (if (< stacks-block-height (get voting-deadline proposal))
            (let
              (
                (new-yes-votes (if vote (+ (get yes-votes proposal) voter-power) (get yes-votes proposal)))
                (new-no-votes (if vote (get no-votes proposal) (+ (get no-votes proposal) voter-power)))
              )
              (map-set votes
                { proposal-id: proposal-id, voter: caller }
                {
                  vote: vote,
                  voting-power: voter-power,
                  block-height: stacks-block-height
                }
              )
              (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal
                  {
                    yes-votes: new-yes-votes,
                    no-votes: new-no-votes,
                    total-voting-power: (+ (get total-voting-power proposal) voter-power)
                  }
                )
              )
              (match (map-get? members { member: caller })
                member-data
                (map-set members
                  { member: caller }
                  (merge member-data { total-votes-cast: (+ (get total-votes-cast member-data) u1) })
                )
                true
              )
              (ok true)
            )
            ERR-VOTING-ENDED
          )
          ERR-NOT-FOUND
        )
      )
      ERR-INSUFFICIENT-VOTING-POWER
    )
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (if (is-voting-ended proposal-id)
      (if (calculate-proposal-result proposal-id)
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: PROPOSAL-STATUS-EXECUTED })
          )
          ;; Execute proposal logic here (simplified for this demo)
          (ok true)
        )
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: PROPOSAL-STATUS-REJECTED })
          )
          (ok false)
        )
      )
      ERR-VOTING-NOT-ENDED
    )
    ERR-NOT-FOUND
  )
)

;; =================================================================
;; PUBLIC FUNCTIONS - LEASE MANAGEMENT
;; =================================================================

;; Request a lease for a land plot
(define-public (request-lease (land-id uint) (duration uint) (monthly-cost uint))
  (let
    (
      (lease-id (var-get next-lease-id))
      (caller tx-sender)
    )
    (if (is-member caller)
      (if (is-land-available land-id)
        (match (map-get? lands { land-id: land-id })
          land-data
          (begin
            (map-set leases
              { lease-id: lease-id }
              {
                land-id: land-id,
                lessee: caller,
                lessor: (get owner land-data),
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration),
                monthly-cost: monthly-cost,
                status: u0, ;; pending approval
                approved: false
              }
            )
            (var-set next-lease-id (+ lease-id u1))
            (ok lease-id)
          )
          ERR-NOT-FOUND
        )
        ERR-LAND-NOT-AVAILABLE
      )
      ERR-NOT-MEMBER
    )
  )
)

;; Approve a lease request (land owner or DAO decision)
(define-public (approve-lease (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data
    (let
      (
        (land-id (get land-id lease-data))
      )
      (match (map-get? lands { land-id: land-id })
        land-data
        (if (is-eq tx-sender (get owner land-data))
          (begin
            (map-set leases
              { lease-id: lease-id }
              (merge lease-data { approved: true, status: u1 })
            )
            (map-set lands
              { land-id: land-id }
              (merge land-data
                {
                  status: LAND-STATUS-LEASED,
                  current-lessee: (some (get lessee lease-data))
                }
              )
            )
            (map-set active-leases
              { land-id: land-id }
              { lease-id: lease-id }
            )
            (ok true)
          )
          ERR-UNAUTHORIZED
        )
        ERR-NOT-FOUND
      )
    )
    ERR-NOT-FOUND
  )
)

;; End a lease (lessor or lessee can end)
(define-public (end-lease (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data
    (let
      (
        (land-id (get land-id lease-data))
        (caller tx-sender)
      )
      (if (or (is-eq caller (get lessee lease-data))
              (is-eq caller (get lessor lease-data))
              (>= stacks-block-height (get end-block lease-data)))
        (begin
          (map-set leases
            { lease-id: lease-id }
            (merge lease-data { status: u2 }) ;; ended
          )
          (match (map-get? lands { land-id: land-id })
            land-data
            (map-set lands
              { land-id: land-id }
              (merge land-data
                {
                  status: LAND-STATUS-AVAILABLE,
                  current-lessee: none
                }
              )
            )
            true
          )
          (map-delete active-leases { land-id: land-id })
          (ok true)
        )
        ERR-UNAUTHORIZED
      )
    )
    ERR-NOT-FOUND
  )
)

;; =================================================================
;; READ-ONLY FUNCTIONS
;; =================================================================

;; Get land information
(define-read-only (get-land-info (land-id uint))
  (map-get? lands { land-id: land-id })
)

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members { member: member })
)

;; Get proposal details
(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get voting results
(define-read-only (get-voting-results (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (some {
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      total-voting-power: (get total-voting-power proposal),
      approved: (calculate-proposal-result proposal-id),
      voting-ended: (is-voting-ended proposal-id)
    })
    none
  )
)

;; Get lease status
(define-read-only (get-lease-status (lease-id uint))
  (map-get? leases { lease-id: lease-id })
)

;; Get vote by voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get total members count
(define-read-only (get-total-members)
  (var-get total-members)
)

;; Get next IDs
(define-read-only (get-next-land-id)
  (var-get next-land-id)
)

(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

(define-read-only (get-next-lease-id)
  (var-get next-lease-id)
)

;; Check if user is a member
(define-read-only (check-membership (user principal))
  (is-member user)
)

;; Get active lease for land
(define-read-only (get-active-lease (land-id uint))
  (map-get? active-leases { land-id: land-id })
)
