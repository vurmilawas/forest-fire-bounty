;; Forest Fire Prevention Bounty System
;; A decentralized platform for incentivizing early wildfire detection and rapid response

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-bounty (err u102))
(define-constant err-bounty-expired (err u103))
(define-constant err-already-validated (err u104))
(define-constant err-not-validated (err u105))
(define-constant err-already-responded (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-coordinates (err u108))
(define-constant err-already-completed (err u109))
(define-constant err-not-found (err u110))
(define-constant err-invalid-status (err u111))
(define-constant err-detection-exists (err u112))
(define-constant err-invalid-severity (err u113))
(define-constant err-zone-not-found (err u114))

;; Bounty status types
(define-constant status-active u1)
(define-constant status-assigned u2)
(define-constant status-completed u3)
(define-constant status-expired u4)
(define-constant status-cancelled u5)

;; Severity levels
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

;; Reward distribution percentages (out of 100)
(define-constant detector-share u60)
(define-constant responder-share u35)
(define-constant validator-share u5)

;; Data Variables
(define-data-var bounty-nonce uint u0)
(define-data-var report-nonce uint u0)
(define-data-var response-nonce uint u0)
(define-data-var zone-nonce uint u0)
(define-data-var total-bounties-paid uint u0)
(define-data-var total-fires-detected uint u0)
(define-data-var total-fires-contained uint u0)

;; Data Maps

;; Authorities authorized to post bounties
(define-map authorities principal bool)

;; Validators authorized to verify reports
(define-map validators principal bool)

;; Registered emergency responders
(define-map responders principal bool)

;; Geographic zones for bounty coverage
(define-map zones
  uint
  {
    name: (string-ascii 50),
    min-latitude: int,
    max-latitude: int,
    min-longitude: int,
    max-longitude: int,
    active-bounties: uint,
    total-detections: uint,
    created-at: uint
  }
)

;; Bounty posts
(define-map bounties
  uint
  {
    authority: principal,
    zone-id: uint,
    reward-amount: uint,
    severity-level: uint,
    status: uint,
    created-at: uint,
    expires-at: uint,
    detection-id: (optional uint),
    response-id: (optional uint)
  }
)

;; Fire detection reports
(define-map fire-reports
  uint
  {
    detector: principal,
    bounty-id: uint,
    latitude: int,
    longitude: int,
    reported-at: uint,
    evidence-hash: (buff 32),
    validated: bool,
    validator: (optional principal),
    validated-at: (optional uint),
    is-false-report: bool
  }
)

;; Response records
(define-map responses
  uint
  {
    responder: principal,
    bounty-id: uint,
    report-id: uint,
    assigned-at: uint,
    completed-at: (optional uint),
    completion-verified: bool,
    verifier: (optional principal)
  }
)

;; Detector statistics
(define-map detector-stats
  principal
  {
    total-reports: uint,
    validated-reports: uint,
    false-reports: uint,
    total-earned: uint
  }
)

;; Responder statistics
(define-map responder-stats
  principal
  {
    total-responses: uint,
    completed-responses: uint,
    total-earned: uint,
    average-response-time: uint
  }
)

;; Validator statistics
(define-map validator-stats
  principal
  {
    total-validations: uint,
    total-earned: uint
  }
)

;; Read-only functions

(define-read-only (get-bounty (bounty-id uint))
  (map-get? bounties bounty-id)
)

(define-read-only (get-fire-report (report-id uint))
  (map-get? fire-reports report-id)
)

(define-read-only (get-response (response-id uint))
  (map-get? responses response-id)
)

(define-read-only (get-zone (zone-id uint))
  (map-get? zones zone-id)
)

(define-read-only (is-authority (address principal))
  (default-to false (map-get? authorities address))
)

(define-read-only (is-validator (address principal))
  (default-to false (map-get? validators address))
)

(define-read-only (is-responder (address principal))
  (default-to false (map-get? responders address))
)

(define-read-only (get-detector-stats (detector principal))
  (map-get? detector-stats detector)
)

(define-read-only (get-responder-stats (responder principal))
  (map-get? responder-stats responder)
)

(define-read-only (get-validator-stats (validator principal))
  (map-get? validator-stats validator)
)

(define-read-only (get-total-bounties-paid)
  (var-get total-bounties-paid)
)

(define-read-only (get-total-fires-detected)
  (var-get total-fires-detected)
)

(define-read-only (get-total-fires-contained)
  (var-get total-fires-contained)
)

(define-read-only (get-bounty-nonce)
  (var-get bounty-nonce)
)

(define-read-only (get-report-nonce)
  (var-get report-nonce)
)

;; Private helper functions

(define-private (is-coordinate-in-zone (latitude int) (longitude int) (zone-id uint))
  (match (map-get? zones zone-id)
    zone-data
      (and
        (>= latitude (get min-latitude zone-data))
        (<= latitude (get max-latitude zone-data))
        (>= longitude (get min-longitude zone-data))
        (<= longitude (get max-longitude zone-data))
      )
    false
  )
)

(define-private (update-detector-stats (detector principal) (validated bool) (is-false bool) (earned uint))
  (let
    (
      (current-stats (default-to
        { total-reports: u0, validated-reports: u0, false-reports: u0, total-earned: u0 }
        (map-get? detector-stats detector)
      ))
    )
    (map-set detector-stats detector
      {
        total-reports: (+ (get total-reports current-stats) u1),
        validated-reports: (if validated (+ (get validated-reports current-stats) u1) (get validated-reports current-stats)),
        false-reports: (if is-false (+ (get false-reports current-stats) u1) (get false-reports current-stats)),
        total-earned: (+ (get total-earned current-stats) earned)
      }
    )
  )
)

(define-private (update-responder-stats (responder principal) (completed bool) (earned uint) (response-time uint))
  (let
    (
      (current-stats (default-to
        { total-responses: u0, completed-responses: u0, total-earned: u0, average-response-time: u0 }
        (map-get? responder-stats responder)
      ))
      (new-total-responses (+ (get total-responses current-stats) u1))
      (new-completed (if completed (+ (get completed-responses current-stats) u1) (get completed-responses current-stats)))
      (current-avg (get average-response-time current-stats))
      (new-avg (if (is-eq current-avg u0)
        response-time
        (/ (+ (* current-avg (get total-responses current-stats)) response-time) new-total-responses)
      ))
    )
    (map-set responder-stats responder
      {
        total-responses: new-total-responses,
        completed-responses: new-completed,
        total-earned: (+ (get total-earned current-stats) earned),
        average-response-time: new-avg
      }
    )
  )
)

(define-private (update-validator-stats (validator principal) (earned uint))
  (let
    (
      (current-stats (default-to
        { total-validations: u0, total-earned: u0 }
        (map-get? validator-stats validator)
      ))
    )
    (map-set validator-stats validator
      {
        total-validations: (+ (get total-validations current-stats) u1),
        total-earned: (+ (get total-earned current-stats) earned)
      }
    )
  )
)

;; Public functions

;; Administrative functions

(define-public (add-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorities authority true))
  )
)

(define-public (remove-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorities authority))
  )
)

(define-public (add-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set validators validator true))
  )
)

(define-public (remove-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete validators validator))
  )
)

(define-public (register-responder)
  (ok (map-set responders tx-sender true))
)

(define-public (unregister-responder)
  (ok (map-delete responders tx-sender))
)

;; Zone management

(define-public (create-zone (name (string-ascii 50)) (min-lat int) (max-lat int) (min-lon int) (max-lon int))
  (let
    (
      (zone-id (var-get zone-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-lat max-lat) err-invalid-coordinates)
    (asserts! (< min-lon max-lon) err-invalid-coordinates)
    (map-set zones zone-id
      {
        name: name,
        min-latitude: min-lat,
        max-latitude: max-lat,
        min-longitude: min-lon,
        max-longitude: max-lon,
        active-bounties: u0,
        total-detections: u0,
        created-at: stacks-block-height
      }
    )
    (var-set zone-nonce (+ zone-id u1))
    (ok zone-id)
  )
)

;; Bounty management

(define-public (post-bounty (zone-id uint) (reward-amount uint) (severity uint) (duration uint))
  (let
    (
      (bounty-id (var-get bounty-nonce))
      (zone-data (unwrap! (map-get? zones zone-id) err-zone-not-found))
    )
    (asserts! (is-authority tx-sender) err-not-authorized)
    (asserts! (> reward-amount u0) err-insufficient-funds)
    (asserts! (and (>= severity severity-low) (<= severity severity-critical)) err-invalid-severity)
    (asserts! (> duration u0) err-invalid-bounty)
    
    (try! (stx-transfer? reward-amount tx-sender (as-contract tx-sender)))
    
    (map-set bounties bounty-id
      {
        authority: tx-sender,
        zone-id: zone-id,
        reward-amount: reward-amount,
        severity-level: severity,
        status: status-active,
        created-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        detection-id: none,
        response-id: none
      }
    )
    
    (map-set zones zone-id (merge zone-data { active-bounties: (+ (get active-bounties zone-data) u1) }))
    (var-set bounty-nonce (+ bounty-id u1))
    (ok bounty-id)
  )
)

(define-public (cancel-bounty (bounty-id uint))
  (let
    (
      (bounty-data (unwrap! (map-get? bounties bounty-id) err-not-found))
      (zone-data (unwrap! (map-get? zones (get zone-id bounty-data)) err-zone-not-found))
    )
    (asserts! (is-eq tx-sender (get authority bounty-data)) err-not-authorized)
    (asserts! (is-eq (get status bounty-data) status-active) err-invalid-status)
    (asserts! (is-none (get detection-id bounty-data)) err-already-validated)
    
    (try! (as-contract (stx-transfer? (get reward-amount bounty-data) tx-sender (get authority bounty-data))))
    
    (map-set bounties bounty-id (merge bounty-data { status: status-cancelled }))
    (map-set zones (get zone-id bounty-data) (merge zone-data { active-bounties: (- (get active-bounties zone-data) u1) }))
    (ok true)
  )
)

;; Detection reporting

(define-public (report-fire (bounty-id uint) (latitude int) (longitude int) (evidence (buff 32)))
  (let
    (
      (bounty-data (unwrap! (map-get? bounties bounty-id) err-not-found))
      (report-id (var-get report-nonce))
      (zone-data (unwrap! (map-get? zones (get zone-id bounty-data)) err-zone-not-found))
    )
    (asserts! (is-eq (get status bounty-data) status-active) err-invalid-status)
    (asserts! (< stacks-block-height (get expires-at bounty-data)) err-bounty-expired)
    (asserts! (is-none (get detection-id bounty-data)) err-detection-exists)
    (asserts! (is-coordinate-in-zone latitude longitude (get zone-id bounty-data)) err-invalid-coordinates)
    
    (map-set fire-reports report-id
      {
        detector: tx-sender,
        bounty-id: bounty-id,
        latitude: latitude,
        longitude: longitude,
        reported-at: stacks-block-height,
        evidence-hash: evidence,
        validated: false,
        validator: none,
        validated-at: none,
        is-false-report: false
      }
    )
    
    (map-set bounties bounty-id (merge bounty-data { detection-id: (some report-id) }))
    (map-set zones (get zone-id bounty-data) (merge zone-data { total-detections: (+ (get total-detections zone-data) u1) }))
    (var-set report-nonce (+ report-id u1))
    (var-set total-fires-detected (+ (var-get total-fires-detected) u1))
    (update-detector-stats tx-sender false false u0)
    (ok report-id)
  )
)

;; Validation

(define-public (validate-report (report-id uint) (is-valid bool))
  (let
    (
      (report-data (unwrap! (map-get? fire-reports report-id) err-not-found))
      (bounty-data (unwrap! (map-get? bounties (get bounty-id report-data)) err-not-found))
    )
    (asserts! (is-validator tx-sender) err-not-authorized)
    (asserts! (not (get validated report-data)) err-already-validated)
    
    (map-set fire-reports report-id
      (merge report-data
        {
          validated: true,
          validator: (some tx-sender),
          validated-at: (some stacks-block-height),
          is-false-report: (not is-valid)
        }
      )
    )
    
    (if is-valid
      (begin
        (map-set bounties (get bounty-id report-data)
          (merge bounty-data { status: status-assigned })
        )
        (update-detector-stats (get detector report-data) true false u0)
        (ok true)
      )
      (begin
        (map-set bounties (get bounty-id report-data)
          (merge bounty-data { status: status-active, detection-id: none })
        )
        (update-detector-stats (get detector report-data) true true u0)
        (ok false)
      )
    )
  )
)

;; Response assignment

(define-public (claim-response (bounty-id uint))
  (let
    (
      (bounty-data (unwrap! (map-get? bounties bounty-id) err-not-found))
      (report-id (unwrap! (get detection-id bounty-data) err-not-validated))
      (report-data (unwrap! (map-get? fire-reports report-id) err-not-found))
      (response-id (var-get response-nonce))
    )
    (asserts! (is-responder tx-sender) err-not-authorized)
    (asserts! (is-eq (get status bounty-data) status-assigned) err-invalid-status)
    (asserts! (get validated report-data) err-not-validated)
    (asserts! (not (get is-false-report report-data)) err-invalid-status)
    (asserts! (is-none (get response-id bounty-data)) err-already-responded)
    
    (map-set responses response-id
      {
        responder: tx-sender,
        bounty-id: bounty-id,
        report-id: report-id,
        assigned-at: stacks-block-height,
        completed-at: none,
        completion-verified: false,
        verifier: none
      }
    )
    
    (map-set bounties bounty-id (merge bounty-data { response-id: (some response-id) }))
    (var-set response-nonce (+ response-id u1))
    (update-responder-stats tx-sender false u0 u0)
    (ok response-id)
  )
)

;; Completion verification and reward distribution

(define-public (verify-completion (response-id uint))
  (let
    (
      (response-data (unwrap! (map-get? responses response-id) err-not-found))
      (bounty-data (unwrap! (map-get? bounties (get bounty-id response-data)) err-not-found))
      (report-data (unwrap! (map-get? fire-reports (get report-id response-data)) err-not-found))
      (reward (get reward-amount bounty-data))
      (detector-amount (/ (* reward detector-share) u100))
      (responder-amount (/ (* reward responder-share) u100))
      (validator-amount (/ (* reward validator-share) u100))
      (validator-addr (unwrap! (get validator report-data) err-not-found))
      (response-time (- stacks-block-height (get assigned-at response-data)))
    )
    (asserts! (is-validator tx-sender) err-not-authorized)
    (asserts! (not (get completion-verified response-data)) err-already-completed)
    
    (map-set responses response-id
      (merge response-data
        {
          completed-at: (some stacks-block-height),
          completion-verified: true,
          verifier: (some tx-sender)
        }
      )
    )
    
    (map-set bounties (get bounty-id response-data)
      (merge bounty-data { status: status-completed })
    )
    
    (try! (as-contract (stx-transfer? detector-amount tx-sender (get detector report-data))))
    (try! (as-contract (stx-transfer? responder-amount tx-sender (get responder response-data))))
    (try! (as-contract (stx-transfer? validator-amount tx-sender validator-addr)))
    
    (update-detector-stats (get detector report-data) false false detector-amount)
    (update-responder-stats (get responder response-data) true responder-amount response-time)
    (update-validator-stats validator-addr validator-amount)
    
    (var-set total-bounties-paid (+ (var-get total-bounties-paid) reward))
    (var-set total-fires-contained (+ (var-get total-fires-contained) u1))
    (ok true)
  )
)

;; Emergency functions

(define-public (expire-bounty (bounty-id uint))
  (let
    (
      (bounty-data (unwrap! (map-get? bounties bounty-id) err-not-found))
      (zone-data (unwrap! (map-get? zones (get zone-id bounty-data)) err-zone-not-found))
    )
    (asserts! (>= stacks-block-height (get expires-at bounty-data)) err-invalid-status)
    (asserts! (is-eq (get status bounty-data) status-active) err-invalid-status)
    
    (try! (as-contract (stx-transfer? (get reward-amount bounty-data) tx-sender (get authority bounty-data))))
    
    (map-set bounties bounty-id (merge bounty-data { status: status-expired }))
    (map-set zones (get zone-id bounty-data) (merge zone-data { active-bounties: (- (get active-bounties zone-data) u1) }))
    (ok true)
  )
)

;; title: fire-prevention-bounty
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

