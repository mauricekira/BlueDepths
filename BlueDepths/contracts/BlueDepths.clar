;; BlueDepths - Decentralized Underwater Research Station Protocol
;; A sophisticated smart contract system for managing emergency protocols 
;; and resource allocation in deep sea research missions on the Stacks blockchain

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-MISSION-ALREADY-ACTIVE (err u101))
(define-constant ERR-MISSION-NOT-FOUND (err u102))
(define-constant ERR-INVALID-RESEARCHER (err u103))
(define-constant ERR-EMERGENCY-INITIATED (err u104))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u105))
(define-constant ERR-INVALID-DIVE-DURATION (err u106))
(define-constant ERR-ZERO-ALLOCATION (err u107))
(define-constant ERR-INVALID-SUPERVISOR (err u108))
(define-constant ERR-INVALID-RESOURCE-TYPE (err u109))
(define-constant ERR-INVALID-DIVE-LOG (err u110))
(define-constant ERR-INVALID-ALLOCATION-RATIO (err u111))

;; Constants for validation
(define-constant VALID-RESOURCE-TYPES (list 
    "OXYGEN-SUPPLY"
    "DIVING-EQUIPMENT"
    "EMERGENCY-KITS"
    "SONAR-DEVICES"
    "HABITAT-PODS"
    "PRESSURE-DATA"
))

(define-constant MAX-ALLOCATION-RATIO u100)
(define-constant MIN-ALLOCATION-RATIO u1)
(define-constant MAX-DIVE-DURATION u31536000) ;; 365 days in seconds
(define-constant MIN-DIVE-DURATION u2592000) ;; 30 days in seconds

;; Data Maps - Core storage structures for DeepSea operations
(define-map deepsea-missions
    principal
    {
        diving: bool,
        dive-supervisor: principal,
        last-emergency-check: uint,
        emergency-initiated: bool,
        total-allocations: uint
    }
)

(define-map deepsea-researchers
    { mission-leader: principal, researcher: principal }
    {
        resource-allocation: uint,
        resource-type: (string-ascii 13),
        dive-log: (optional (string-utf8 256))
    }
)

(define-map deepsea-leader-metrics
    principal
    {
        last-surface-contact: uint,
        dive-rotation: uint
    }
)

;; Define data variables
(define-data-var ocean-rescue principal tx-sender)
(define-data-var minimum-dive-rotation uint MIN-DIVE-DURATION)
(define-data-var maximum-dive-rotation uint MAX-DIVE-DURATION)

;; Private validation functions
(define-private (validate-dive-log (log (optional (string-utf8 256))))
    (match log
        dive-entry (and 
            (is-some log)
            (< (len dive-entry) u256)
            (> (len dive-entry) u0)
            (not (is-eq dive-entry u""))
        )
        true
    )
)

(define-private (validate-resource-type (resource (string-ascii 13)))
    (and
        (not (is-eq resource ""))
        (is-some (index-of VALID-RESOURCE-TYPES resource))
    )
)

(define-private (validate-allocation-ratio (allocation uint))
    (and 
        (>= allocation MIN-ALLOCATION-RATIO)
        (<= allocation MAX-ALLOCATION-RATIO)
    )
)

(define-private (validate-dive-duration (dive uint))
    (and 
        (>= dive MIN-DIVE-DURATION)
        (<= dive MAX-DIVE-DURATION)
        (> dive u0)
    )
)

(define-private (sanitize-log (input (string-utf8 256)))
    (let 
        (
            (default-log u"INVALID")
        )
        (if (> (len input) u0)
            input
            default-log
        )
    )
)

(define-private (sanitize-dive (dive uint))
    (if (and (>= dive MIN-DIVE-DURATION) (<= dive MAX-DIVE-DURATION))
        dive
        MIN-DIVE-DURATION
    )
)

(define-private (sanitize-allocation (allocation uint))
    (if (and (>= allocation MIN-ALLOCATION-RATIO) (<= allocation MAX-ALLOCATION-RATIO))
        allocation
        MIN-ALLOCATION-RATIO
    )
)

;; Public functions - Core DeepSea functionality

;; Launch new deep sea mission with DeepSea protocol
(define-public (launch-mission (dive-supervisor principal))
    (let
        (
            (leader tx-sender)
        )
        (asserts! (not (is-eq dive-supervisor leader)) ERR-INVALID-SUPERVISOR)
        (asserts! (is-none (map-get? deepsea-missions leader)) ERR-MISSION-ALREADY-ACTIVE)
        (ok (map-set deepsea-missions
            leader
            {
                diving: true,
                dive-supervisor: dive-supervisor,
                last-emergency-check: block-height,
                emergency-initiated: false,
                total-allocations: u0
            }
        ))
    )
)

;; Assign mission researcher with comprehensive input validation
(define-public (assign-researcher (researcher principal) (allocation uint) (resource (string-ascii 13)) (log (optional (string-utf8 256))))
    (let
        (
            (leader tx-sender)
            (mission-data (unwrap! (map-get? deepsea-missions leader) ERR-MISSION-NOT-FOUND))
            (current-researcher-data (map-get? deepsea-researchers { mission-leader: leader, researcher: researcher }))
            (current-allocation (default-to u0 (get resource-allocation current-researcher-data)))
            (sanitized-allocation (sanitize-allocation allocation))
            (is-valid-allocation (validate-allocation-ratio sanitized-allocation))
        )
        (asserts! (not (is-eq researcher leader)) ERR-INVALID-RESEARCHER)
        (asserts! (not (get emergency-initiated mission-data)) ERR-EMERGENCY-INITIATED)
        (asserts! is-valid-allocation ERR-ZERO-ALLOCATION)
        (asserts! (validate-resource-type resource) ERR-INVALID-RESOURCE-TYPE)
        (asserts! (validate-dive-log log) ERR-INVALID-DIVE-LOG)
        (asserts! (<= (- (+ (get total-allocations mission-data) sanitized-allocation) current-allocation) MAX-ALLOCATION-RATIO) ERR-INVALID-ALLOCATION-RATIO)
        
        ;; Update total allocations in mission
        (map-set deepsea-missions
            leader
            (merge mission-data { 
                total-allocations: (- (+ (get total-allocations mission-data) sanitized-allocation) current-allocation), 
                last-emergency-check: block-height
            })
        )
        
        ;; Set researcher data
        (ok (map-set deepsea-researchers
            { mission-leader: leader, researcher: researcher }
            {
                resource-allocation: sanitized-allocation,
                resource-type: resource,
                dive-log: log
            }
        ))
    )
)

;; Submit surface contact report with enhanced rotation validation
(define-public (submit-surface-report (optional-rotation (optional uint)))
    (let
        (
            (leader tx-sender)
            (current-time block-height)
            (raw-rotation (match optional-rotation
                rotation rotation
                (var-get minimum-dive-rotation)
            ))
            (sanitized-rotation (sanitize-dive raw-rotation))
        )
        (asserts! (validate-dive-duration sanitized-rotation) ERR-INVALID-DIVE-DURATION)
        
        (ok (map-set deepsea-leader-metrics
            leader
            {
                last-surface-contact: current-time,
                dive-rotation: sanitized-rotation
            }
        ))
    )
)

;; Execute DeepSea emergency protocol
(define-public (execute-emergency-protocol (mission-leader principal))
    (let
        (
            (supervisor tx-sender)
            (mission-data (unwrap! (map-get? deepsea-missions mission-leader) ERR-MISSION-NOT-FOUND))
            (metrics-data (unwrap! (map-get? deepsea-leader-metrics mission-leader) ERR-MISSION-NOT-FOUND))
        )
        (asserts! (is-eq supervisor (get dive-supervisor mission-data)) ERR-ACCESS-DENIED)
        (asserts! (get diving mission-data) ERR-ACCESS-DENIED)
        (asserts! (not (get emergency-initiated mission-data)) ERR-EMERGENCY-INITIATED)
        (asserts! (> block-height (+ (get last-surface-contact metrics-data) (get dive-rotation metrics-data))) ERR-ACCESS-DENIED)
        (asserts! (> (get total-allocations mission-data) u0) ERR-INVALID-RESEARCHER)
        
        (ok (map-set deepsea-missions
            mission-leader
            (merge mission-data { 
                emergency-initiated: true,
                diving: false,
                last-emergency-check: block-height
            })
        ))
    )
)

;; Surface mission from DeepSea network
(define-public (surface-mission)
    (let
        (
            (leader tx-sender)
            (mission-data (unwrap! (map-get? deepsea-missions leader) ERR-MISSION-NOT-FOUND))
        )
        (asserts! (not (get emergency-initiated mission-data)) ERR-EMERGENCY-INITIATED)
        (ok (map-set deepsea-missions
            leader
            (merge mission-data { 
                diving: false,
                last-emergency-check: block-height
            })
        ))
    )
)

;; Update dive supervisor in DeepSea system
(define-public (update-dive-supervisor (new-supervisor principal))
    (let
        (
            (leader tx-sender)
            (mission-data (unwrap! (map-get? deepsea-missions leader) ERR-MISSION-NOT-FOUND))
        )
        (asserts! (not (is-eq new-supervisor leader)) ERR-INVALID-SUPERVISOR)
        (asserts! (not (get emergency-initiated mission-data)) ERR-EMERGENCY-INITIATED)
        (ok (map-set deepsea-missions
            leader
            (merge mission-data { 
                dive-supervisor: new-supervisor,
                last-emergency-check: block-height
            })
        ))
    )
)

;; Read-only functions - DeepSea data access

;; Get mission details from DeepSea registry
(define-read-only (get-mission (leader principal))
    (map-get? deepsea-missions leader)
)

;; Get researcher details from DeepSea system
(define-read-only (get-researcher (mission-leader principal) (researcher principal))
    (map-get? deepsea-researchers { mission-leader: mission-leader, researcher: researcher })
)

;; Check if mission is diving in DeepSea network
(define-read-only (is-mission-diving (leader principal))
    (match (map-get? deepsea-missions leader)
        mission-data (and (get diving mission-data) (not (get emergency-initiated mission-data)))
        false
    )
)

;; Get leader metrics from DeepSea monitoring
(define-read-only (get-leader-metrics (leader principal))
    (map-get? deepsea-leader-metrics leader)
)

;; Get valid resource types supported by DeepSea
(define-read-only (get-valid-resource-types)
    VALID-RESOURCE-TYPES
)

;; Calculate time since last surface contact
(define-private (time-since-last-surface-contact (leader principal))
    (match (map-get? deepsea-leader-metrics leader)
        metrics-data (- block-height  (get last-surface-contact metrics-data))
        u0
    )
)