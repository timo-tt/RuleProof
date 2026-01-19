;; title: RuleProof
;; version: 1.0.0
;; summary: On-chain compliance attestation protocol
;; description: A protocol for on-chain compliance attestation, scoring the effectiveness
;;              of regulatory officers using verifiable execution logs.

;; ========================
;; TRAITS
;; ========================

;; ========================
;; CONSTANTS
;; ========================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-OFFICER-NOT-FOUND (err u101))
(define-constant ERR-OFFICER-ALREADY-EXISTS (err u102))
(define-constant ERR-ATTESTATION-NOT-FOUND (err u103))
(define-constant ERR-INVALID-SCORE (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-OFFICER-NOT-ACTIVE (err u106))
(define-constant ERR-SELF-ATTESTATION (err u107))
(define-constant ERR-LOG-NOT-FOUND (err u108))

;; Status codes for officers
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-SUSPENDED u2)
(define-constant STATUS-REVOKED u3)

;; Attestation result codes
(define-constant RESULT-COMPLIANT u1)
(define-constant RESULT-NON-COMPLIANT u2)
(define-constant RESULT-PENDING-REVIEW u3)

;; Scoring constants
(define-constant MAX-SCORE u1000)
(define-constant MIN-SCORE u0)
(define-constant INITIAL-SCORE u500)
(define-constant SCORE-INCREMENT u10)
(define-constant SCORE-DECREMENT u15)

;; ========================
;; DATA VARIABLES
;; ========================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Counters for IDs
(define-data-var attestation-counter uint u0)
(define-data-var log-counter uint u0)

;; ========================
;; DATA MAPS
;; ========================

;; Regulatory officers registry
(define-map officers
    principal
    {
        name: (string-ascii 64),
        status: uint,
        score: uint,
        total-attestations: uint,
        successful-attestations: uint,
        registered-at: uint,
        last-active: uint
    }
)

;; Compliance attestations
(define-map attestations
    uint
    {
        officer: principal,
        subject: principal,
        result: uint,
        rule-id: (string-ascii 32),
        evidence-hash: (buff 32),
        timestamp: uint,
        notes: (string-ascii 256)
    }
)

;; Execution logs for verifiability
(define-map execution-logs
    uint
    {
        attestation-id: uint,
        officer: principal,
        action: (string-ascii 32),
        details: (string-ascii 256),
        timestamp: uint,
        block-height: uint
    }
)

;; Track attestations by officer
(define-map officer-attestations
    { officer: principal, index: uint }
    uint
)

;; Count of attestations per officer
(define-map officer-attestation-count
    principal
    uint
)

;; Track attestations by subject
(define-map subject-attestations
    { subject: principal, index: uint }
    uint
)

;; Count of attestations per subject
(define-map subject-attestation-count
    principal
    uint
)

;; ========================
;; PRIVATE FUNCTIONS
;; ========================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if officer is active
(define-private (is-officer-active (officer principal))
    (match (map-get? officers officer)
        officer-data (is-eq (get status officer-data) STATUS-ACTIVE)
        false
    )
)

;; Calculate new score after successful attestation
(define-private (calculate-score-increase (current-score uint))
    (if (> (+ current-score SCORE-INCREMENT) MAX-SCORE)
        MAX-SCORE
        (+ current-score SCORE-INCREMENT)
    )
)

;; Calculate new score after failed/disputed attestation
(define-private (calculate-score-decrease (current-score uint))
    (if (< current-score SCORE-DECREMENT)
        MIN-SCORE
        (- current-score SCORE-DECREMENT)
    )
)

;; Create execution log entry
(define-private (create-log (attestation-id uint) (officer principal) (action (string-ascii 32)) (details (string-ascii 256)))
    (let
        (
            (log-id (+ (var-get log-counter) u1))
        )
        (var-set log-counter log-id)
        (map-set execution-logs log-id
            {
                attestation-id: attestation-id,
                officer: officer,
                action: action,
                details: details,
                timestamp: stacks-block-height,
                block-height: stacks-block-height
            }
        )
        log-id
    )
)

;; ========================
;; PUBLIC FUNCTIONS
;; ========================

;; Register a new regulatory officer
(define-public (register-officer (officer principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? officers officer)) ERR-OFFICER-ALREADY-EXISTS)
        (map-set officers officer
            {
                name: name,
                status: STATUS-ACTIVE,
                score: INITIAL-SCORE,
                total-attestations: u0,
                successful-attestations: u0,
                registered-at: stacks-block-height,
                last-active: stacks-block-height
            }
        )
        (map-set officer-attestation-count officer u0)
        (ok true)
    )
)

;; Update officer status (suspend/reactivate/revoke)
(define-public (update-officer-status (officer principal) (new-status uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq new-status STATUS-ACTIVE)
                      (or (is-eq new-status STATUS-SUSPENDED)
                          (is-eq new-status STATUS-REVOKED)))
                  ERR-INVALID-STATUS)
        (match (map-get? officers officer)
            officer-data
                (begin
                    (map-set officers officer
                        (merge officer-data { status: new-status })
                    )
                    (ok true)
                )
            ERR-OFFICER-NOT-FOUND
        )
    )
)

;; Create a compliance attestation
(define-public (create-attestation
    (subject principal)
    (result uint)
    (rule-id (string-ascii 32))
    (evidence-hash (buff 32))
    (notes (string-ascii 256)))
    (let
        (
            (officer tx-sender)
            (attestation-id (+ (var-get attestation-counter) u1))
        )
        ;; Validations
        (asserts! (is-officer-active officer) ERR-OFFICER-NOT-ACTIVE)
        (asserts! (not (is-eq officer subject)) ERR-SELF-ATTESTATION)
        (asserts! (or (is-eq result RESULT-COMPLIANT)
                      (or (is-eq result RESULT-NON-COMPLIANT)
                          (is-eq result RESULT-PENDING-REVIEW)))
                  ERR-INVALID-STATUS)

        ;; Create attestation
        (var-set attestation-counter attestation-id)
        (map-set attestations attestation-id
            {
                officer: officer,
                subject: subject,
                result: result,
                rule-id: rule-id,
                evidence-hash: evidence-hash,
                timestamp: stacks-block-height,
                notes: notes
            }
        )

        ;; Update officer stats
        (match (map-get? officers officer)
            officer-data
                (map-set officers officer
                    (merge officer-data
                        {
                            total-attestations: (+ (get total-attestations officer-data) u1),
                            last-active: stacks-block-height
                        }
                    )
                )
            false
        )

        ;; Track attestation for officer
        (let
            (
                (officer-count (default-to u0 (map-get? officer-attestation-count officer)))
            )
            (map-set officer-attestations { officer: officer, index: officer-count } attestation-id)
            (map-set officer-attestation-count officer (+ officer-count u1))
        )

        ;; Track attestation for subject
        (let
            (
                (subject-count (default-to u0 (map-get? subject-attestation-count subject)))
            )
            (map-set subject-attestations { subject: subject, index: subject-count } attestation-id)
            (map-set subject-attestation-count subject (+ subject-count u1))
        )

        ;; Create execution log
        (create-log attestation-id officer "attestation-created" notes)

        (ok attestation-id)
    )
)

;; Verify and score an attestation (by contract owner or another officer)
(define-public (verify-attestation (attestation-id uint) (is-valid bool))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? attestations attestation-id)
            attestation-data
                (let
                    (
                        (officer (get officer attestation-data))
                    )
                    (match (map-get? officers officer)
                        officer-data
                            (begin
                                (if is-valid
                                    ;; Increase score for valid attestation
                                    (map-set officers officer
                                        (merge officer-data
                                            {
                                                score: (calculate-score-increase (get score officer-data)),
                                                successful-attestations: (+ (get successful-attestations officer-data) u1)
                                            }
                                        )
                                    )
                                    ;; Decrease score for invalid attestation
                                    (map-set officers officer
                                        (merge officer-data
                                            { score: (calculate-score-decrease (get score officer-data)) }
                                        )
                                    )
                                )
                                (create-log attestation-id tx-sender "attestation-verified"
                                    (if is-valid "valid" "invalid"))
                                (ok true)
                            )
                        ERR-OFFICER-NOT-FOUND
                    )
                )
            ERR-ATTESTATION-NOT-FOUND
        )
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ========================
;; READ-ONLY FUNCTIONS
;; ========================

;; Get officer details
(define-read-only (get-officer (officer principal))
    (map-get? officers officer)
)

;; Get officer score
(define-read-only (get-officer-score (officer principal))
    (match (map-get? officers officer)
        officer-data (ok (get score officer-data))
        ERR-OFFICER-NOT-FOUND
    )
)

;; Get officer effectiveness rating (percentage of successful attestations)
(define-read-only (get-officer-effectiveness (officer principal))
    (match (map-get? officers officer)
        officer-data
            (let
                (
                    (total (get total-attestations officer-data))
                    (successful (get successful-attestations officer-data))
                )
                (if (is-eq total u0)
                    (ok u0)
                    (ok (/ (* successful u100) total))
                )
            )
        ERR-OFFICER-NOT-FOUND
    )
)

;; Get attestation details
(define-read-only (get-attestation (attestation-id uint))
    (map-get? attestations attestation-id)
)

;; Get execution log
(define-read-only (get-execution-log (log-id uint))
    (map-get? execution-logs log-id)
)

;; Get total attestation count
(define-read-only (get-total-attestations)
    (var-get attestation-counter)
)

;; Get total log count
(define-read-only (get-total-logs)
    (var-get log-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if principal is an active officer
(define-read-only (is-active-officer (officer principal))
    (is-officer-active officer)
)

;; Get officer's attestation at specific index
(define-read-only (get-officer-attestation-at-index (officer principal) (index uint))
    (map-get? officer-attestations { officer: officer, index: index })
)

;; Get number of attestations by officer
(define-read-only (get-officer-attestation-count (officer principal))
    (default-to u0 (map-get? officer-attestation-count officer))
)

;; Get subject's attestation at specific index
(define-read-only (get-subject-attestation-at-index (subject principal) (index uint))
    (map-get? subject-attestations { subject: subject, index: index })
)

;; Get number of attestations for subject
(define-read-only (get-subject-attestation-count (subject principal))
    (default-to u0 (map-get? subject-attestation-count subject))
)

;; Get compliance status for a subject (most recent attestation result)
(define-read-only (get-subject-compliance-status (subject principal))
    (let
        (
            (count (default-to u0 (map-get? subject-attestation-count subject)))
        )
        (if (is-eq count u0)
            (ok none)
            (match (map-get? subject-attestations { subject: subject, index: (- count u1) })
                attestation-id
                    (match (map-get? attestations attestation-id)
                        attestation-data (ok (some (get result attestation-data)))
                        (ok none)
                    )
                (ok none)
            )
        )
    )
)
