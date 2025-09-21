;; Blood Bank Registry Smart Contract
;; A comprehensive system for tracking blood donations, donor profiles, and blood bank operations
;; Supports multiple blood types, donation eligibility checking, and secure record keeping

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-BLOOD-TYPE (err u103))
(define-constant ERR-NOT-ELIGIBLE (err u104))
(define-constant ERR-INVALID-VOLUME (err u105))
(define-constant ERR-BLOOD-BANK-NOT-AUTHORIZED (err u106))
(define-constant ERR-INVALID-DONATION-ID (err u107))
(define-constant ERR-ALREADY-AUTHORIZED (err u108))

;; Minimum donation interval in blocks (approximately 56 days at 10-minute blocks)
(define-constant MIN-DONATION-INTERVAL u8064)
(define-constant MAX-DONATION-VOLUME u500) ;; 500ml maximum
(define-constant MIN-DONATION-VOLUME u100) ;; 100ml minimum

;; Blood type constants
(define-constant BLOOD-TYPE-O-POS u1)
(define-constant BLOOD-TYPE-O-NEG u2)
(define-constant BLOOD-TYPE-A-POS u3)
(define-constant BLOOD-TYPE-A-NEG u4)
(define-constant BLOOD-TYPE-B-POS u5)
(define-constant BLOOD-TYPE-B-NEG u6)
(define-constant BLOOD-TYPE-AB-POS u7)
(define-constant BLOOD-TYPE-AB-NEG u8)

;; Data Variables
(define-data-var next-donation-id uint u1)
(define-data-var total-donations uint u0)
(define-data-var total-volume-donated uint u0)

;; Data Maps

;; Donor Profile Structure
(define-map donors 
    principal 
    {
        blood-type: uint,
        registration-block: uint,
        total-donations: uint,
        last-donation-block: uint,
        total-volume: uint,
        is-active: bool,
        emergency-contact: (optional principal)
    }
)

;; Blood Bank Authorization
(define-map authorized-blood-banks 
    principal 
    {
        name: (string-ascii 50),
        license-number: (string-ascii 30),
        authorized-at: uint,
        is-active: bool
    }
)

;; Donation Records
(define-map donation-records 
    uint 
    {
        donor: principal,
        blood-bank: principal,
        blood-type: uint,
        volume: uint,
        donation-date: uint,
        location: (string-ascii 100),
        nft-token-id: (optional uint),
        status: (string-ascii 20)
    }
)

;; Donor donation history (by principal)
(define-map donor-donations 
    principal 
    (list 100 uint)
)

;; Blood type compatibility matrix
(define-map blood-compatibility 
    uint 
    (list 8 uint)
)

;; Private Functions

;; Initialize blood type compatibility
(define-private (init-compatibility)
    (begin
        ;; O+ can donate to O+, A+, B+, AB+
        (map-set blood-compatibility BLOOD-TYPE-O-POS (list BLOOD-TYPE-O-POS BLOOD-TYPE-A-POS BLOOD-TYPE-B-POS BLOOD-TYPE-AB-POS))
        ;; O- can donate to all types (universal donor)
        (map-set blood-compatibility BLOOD-TYPE-O-NEG (list BLOOD-TYPE-O-POS BLOOD-TYPE-O-NEG BLOOD-TYPE-A-POS BLOOD-TYPE-A-NEG BLOOD-TYPE-B-POS BLOOD-TYPE-B-NEG BLOOD-TYPE-AB-POS BLOOD-TYPE-AB-NEG))
        ;; A+ can donate to A+, AB+
        (map-set blood-compatibility BLOOD-TYPE-A-POS (list BLOOD-TYPE-A-POS BLOOD-TYPE-AB-POS))
        ;; A- can donate to A+, A-, AB+, AB-
        (map-set blood-compatibility BLOOD-TYPE-A-NEG (list BLOOD-TYPE-A-POS BLOOD-TYPE-A-NEG BLOOD-TYPE-AB-POS BLOOD-TYPE-AB-NEG))
        ;; B+ can donate to B+, AB+
        (map-set blood-compatibility BLOOD-TYPE-B-POS (list BLOOD-TYPE-B-POS BLOOD-TYPE-AB-POS))
        ;; B- can donate to B+, B-, AB+, AB-
        (map-set blood-compatibility BLOOD-TYPE-B-NEG (list BLOOD-TYPE-B-POS BLOOD-TYPE-B-NEG BLOOD-TYPE-AB-POS BLOOD-TYPE-AB-NEG))
        ;; AB+ can donate to AB+ only
        (map-set blood-compatibility BLOOD-TYPE-AB-POS (list BLOOD-TYPE-AB-POS))
        ;; AB- can donate to AB+, AB-
        (map-set blood-compatibility BLOOD-TYPE-AB-NEG (list BLOOD-TYPE-AB-POS BLOOD-TYPE-AB-NEG))
        true
    )
)

;; Validate blood type
(define-private (is-valid-blood-type (blood-type uint))
    (and (>= blood-type u1) (<= blood-type u8))
)

;; Check if donor is eligible for donation
(define-private (check-eligibility (donor principal))
    (match (map-get? donors donor)
        donor-info
        (let 
            (
                (last-donation (get last-donation-block donor-info))
                (current-block burn-block-height)
                (is-active (get is-active donor-info))
            )
            (and 
                is-active
                (or 
                    (is-eq last-donation u0)
                    (>= (- current-block last-donation) MIN-DONATION-INTERVAL)
                )
            )
        )
        false
    )
)

;; Add donation to donor's history
(define-private (add-to-donor-history (donor principal) (donation-id uint))
    (let 
        (
            (current-history (default-to (list) (map-get? donor-donations donor)))
            (updated-history (unwrap-panic (as-max-len? (append current-history donation-id) u100)))
        )
        (map-set donor-donations donor updated-history)
    )
)

;; Public Functions

;; Initialize the contract (call once after deployment)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (init-compatibility)
        (ok true)
    )
)

;; Register a new donor
(define-public (register-donor (blood-type uint) (emergency-contact (optional principal)))
    (begin
        ;; Validate blood type
        (asserts! (is-valid-blood-type blood-type) ERR-INVALID-BLOOD-TYPE)
        ;; Check if donor is not already registered
        (asserts! (is-none (map-get? donors tx-sender)) ERR-ALREADY-REGISTERED)
        
        ;; Register donor
        (map-set donors tx-sender {
            blood-type: blood-type,
            registration-block: burn-block-height,
            total-donations: u0,
            last-donation-block: u0,
            total-volume: u0,
            is-active: true,
            emergency-contact: emergency-contact
        })
        
        (ok true)
    )
)

;; Authorize a blood bank
(define-public (authorize-blood-bank (blood-bank principal) (name (string-ascii 50)) (license-number (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (is-none (map-get? authorized-blood-banks blood-bank)) ERR-ALREADY-AUTHORIZED)
        
        (map-set authorized-blood-banks blood-bank {
            name: name,
            license-number: license-number,
            authorized-at: burn-block-height,
            is-active: true
        })
        
        (ok true)
    )
)

;; Record a new donation
(define-public (record-donation (donor principal) (blood-type uint) (volume uint) (location (string-ascii 100)))
    (let 
        (
            (donation-id (var-get next-donation-id))
            (blood-bank tx-sender)
        )
        
        ;; Validate blood bank authorization
        (asserts! (is-some (map-get? authorized-blood-banks blood-bank)) ERR-BLOOD-BANK-NOT-AUTHORIZED)
        
        ;; Validate donor exists
        (asserts! (is-some (map-get? donors donor)) ERR-NOT-FOUND)
        
        ;; Validate blood type
        (asserts! (is-valid-blood-type blood-type) ERR-INVALID-BLOOD-TYPE)
        
        ;; Validate volume
        (asserts! (and (>= volume MIN-DONATION-VOLUME) (<= volume MAX-DONATION-VOLUME)) ERR-INVALID-VOLUME)
        
        ;; Check donor eligibility
        (asserts! (check-eligibility donor) ERR-NOT-ELIGIBLE)
        
        ;; Update donor profile
        (match (map-get? donors donor)
            donor-info
            (map-set donors donor {
                blood-type: (get blood-type donor-info),
                registration-block: (get registration-block donor-info),
                total-donations: (+ (get total-donations donor-info) u1),
                last-donation-block: burn-block-height,
                total-volume: (+ (get total-volume donor-info) volume),
                is-active: (get is-active donor-info),
                emergency-contact: (get emergency-contact donor-info)
            })
            false ;; This should never happen due to earlier check
        )
        
        ;; Create donation record
        (map-set donation-records donation-id {
            donor: donor,
            blood-bank: blood-bank,
            blood-type: blood-type,
            volume: volume,
            donation-date: burn-block-height,
            location: location,
            nft-token-id: none,
            status: "recorded"
        })
        
        ;; Add to donor history
        (add-to-donor-history donor donation-id)
        
        ;; Update global counters
        (var-set next-donation-id (+ donation-id u1))
        (var-set total-donations (+ (var-get total-donations) u1))
        (var-set total-volume-donated (+ (var-get total-volume-donated) volume))
        
        (ok donation-id)
    )
)

;; Update donation with NFT token ID
(define-public (link-nft-to-donation (donation-id uint) (token-id uint))
    (let 
        (
            (donation-record (unwrap! (map-get? donation-records donation-id) ERR-NOT-FOUND))
        )
        ;; Only the blood bank that recorded the donation can link NFT
        (asserts! (is-eq tx-sender (get blood-bank donation-record)) ERR-UNAUTHORIZED)
        
        ;; Update donation record with NFT token ID
        (map-set donation-records donation-id (merge donation-record { nft-token-id: (some token-id), status: "nft-linked" }))
        
        (ok true)
    )
)

;; Check blood type compatibility
(define-public (check-compatibility (donor-type uint) (recipient-type uint))
    (begin
        (asserts! (is-valid-blood-type donor-type) ERR-INVALID-BLOOD-TYPE)
        (asserts! (is-valid-blood-type recipient-type) ERR-INVALID-BLOOD-TYPE)
        
        (match (map-get? blood-compatibility donor-type)
            compatible-types
            (ok (is-some (index-of compatible-types recipient-type)))
            (ok false)
        )
    )
)

;; Read-only functions

;; Get donor profile
(define-read-only (get-donor-profile (donor principal))
    (map-get? donors donor)
)

;; Get donation record
(define-read-only (get-donation-record (donation-id uint))
    (map-get? donation-records donation-id)
)

;; Get donor's donation history
(define-read-only (get-donor-history (donor principal))
    (map-get? donor-donations donor)
)

;; Check if donor is eligible
(define-read-only (is-eligible-to-donate (donor principal))
    (check-eligibility donor)
)

;; Get blood bank info
(define-read-only (get-blood-bank-info (blood-bank principal))
    (map-get? authorized-blood-banks blood-bank)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-donations: (var-get total-donations),
        total-volume-donated: (var-get total-volume-donated),
        next-donation-id: (var-get next-donation-id)
    }
)

;; Get blood type compatibility list
(define-read-only (get-blood-compatibility (blood-type uint))
    (map-get? blood-compatibility blood-type)
)

