;; Blood Donation NFT Smart Contract
;; Issues and manages NFT certificates for blood donations
;; Each NFT represents a verified blood donation with rich metadata
;; Complies with SIP-009 NFT standard

;; NFT Token Definition
(define-non-fungible-token blood-donation-certificate uint)

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-TOKEN (err u203))
(define-constant ERR-INVALID-RECIPIENT (err u204))
(define-constant ERR-TOKEN-NOT-OWNED (err u205))
(define-constant ERR-BLOOD-BANK-NOT-AUTHORIZED (err u206))
(define-constant ERR-INVALID-METADATA (err u207))
(define-constant ERR-TRANSFER-LOCKED (err u208))

;; Collection Information
(define-constant COLLECTION-NAME "Hemato Blood Donation Certificates")
(define-constant COLLECTION-SYMBOL "HEMO")
(define-constant BASE-TOKEN-URI "https://api.hemato.health/metadata/")

;; Data Variables
(define-data-var next-token-id uint u1)
(define-data-var collection-royalty uint u250) ;; 2.5% royalty
(define-data-var total-supply uint u0)
(define-data-var contract-paused bool false)

;; Authorized minters (blood banks)
(define-map authorized-minters principal bool)

;; Token metadata
(define-map token-metadata 
    uint 
    {
        donor: principal,
        blood-bank: principal,
        blood-type: uint,
        volume: uint,
        donation-date: uint,
        donation-location: (string-ascii 100),
        donation-id: uint,
        certificate-issued: uint,
        verification-hash: (string-ascii 64),
        is-verified: bool,
        special-attributes: (list 5 (string-ascii 50))
    }
)

;; Token ownership
(define-map token-owners uint principal)

;; Token approval for transfers
(define-map token-approvals uint principal)

;; Operator approvals (approve all)
(define-map operator-approvals {owner: principal, operator: principal} bool)

;; Transfer locks (prevent transfers for certain tokens)
(define-map transfer-locks uint bool)

;; Token rarity levels
(define-map token-rarity uint (string-ascii 20))

;; Blood type names mapping
(define-map blood-type-names 
    uint 
    (string-ascii 10)
)

;; Achievement badges for frequent donors
(define-map donor-achievements 
    principal 
    (list 10 (string-ascii 30))
)

;; Private Functions

;; Initialize blood type names
(define-private (init-blood-types)
    (begin
        (map-set blood-type-names u1 "O+")
        (map-set blood-type-names u2 "O-")
        (map-set blood-type-names u3 "A+")
        (map-set blood-type-names u4 "A-")
        (map-set blood-type-names u5 "B+")
        (map-set blood-type-names u6 "B-")
        (map-set blood-type-names u7 "AB+")
        (map-set blood-type-names u8 "AB-")
        true
    )
)

;; Calculate token rarity based on blood type and donation volume
(define-private (calculate-rarity (blood-type uint) (volume uint))
    (if (is-eq blood-type u2) ;; O- Universal donor
        (if (>= volume u400)
            "legendary"
            "rare"
        )
        (if (or (is-eq blood-type u4) (is-eq blood-type u6) (is-eq blood-type u8)) ;; Other negative types
            (if (>= volume u350)
                "rare"
                "uncommon"
            )
            (if (>= volume u400)
                "uncommon"
                "common"
            )
        )
    )
)

;; Generate verification hash
(define-private (generate-verification-hash (donor principal) (donation-id uint) (current-block uint))
    ;; Simple hash generation - in production, use proper cryptographic hash
    "verification-hash-placeholder"
)

;; Update donor achievements
(define-private (update-achievements (donor principal) (donation-count uint))
    (let 
        (
            (current-achievements (default-to (list) (map-get? donor-achievements donor)))
            (new-achievement 
                (if (is-eq donation-count u1)
                    (some "First Donation")
                    (if (is-eq donation-count u5)
                        (some "Regular Donor")
                        (if (is-eq donation-count u10)
                            (some "Dedicated Donor")
                            (if (is-eq donation-count u25)
                                (some "Hero Donor")
                                (if (is-eq donation-count u50)
                                    (some "Champion Donor")
                                    none
                                )
                            )
                        )
                    )
                )
            )
        )
        (match new-achievement
            achievement
            (let 
                (
                    (updated-achievements (unwrap-panic (as-max-len? (append current-achievements achievement) u10)))
                )
                (map-set donor-achievements donor updated-achievements)
            )
            true
        )
    )
)

;; Public Functions

;; Initialize the contract (call once after deployment)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (init-blood-types)
        (ok true)
    )
)

;; Authorize a blood bank to mint NFTs
(define-public (authorize-minter (minter principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (map-set authorized-minters minter true)
        (ok true)
    )
)

;; Revoke minter authorization
(define-public (revoke-minter (minter principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (map-delete authorized-minters minter)
        (ok true)
    )
)

;; Mint a new blood donation certificate NFT
(define-public (mint-certificate 
    (recipient principal)
    (blood-type uint)
    (volume uint)
    (donation-location (string-ascii 100))
    (donation-id uint)
    (special-attributes (list 5 (string-ascii 50)))
)
    (let 
        (
            (token-id (var-get next-token-id))
            (minter tx-sender)
            (verification-hash (generate-verification-hash recipient donation-id burn-block-height))
            (rarity (calculate-rarity blood-type volume))
        )
        
        ;; Validate contract not paused
        (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
        
        ;; Validate minter authorization
        (asserts! (default-to false (map-get? authorized-minters minter)) ERR-UNAUTHORIZED)
        
        ;; Validate blood type
        (asserts! (and (>= blood-type u1) (<= blood-type u8)) ERR-INVALID-METADATA)
        
        ;; Validate volume
        (asserts! (and (>= volume u100) (<= volume u500)) ERR-INVALID-METADATA)
        
        ;; Mint the NFT
        (try! (nft-mint? blood-donation-certificate token-id recipient))
        
        ;; Store metadata
        (map-set token-metadata token-id {
            donor: recipient,
            blood-bank: minter,
            blood-type: blood-type,
            volume: volume,
            donation-date: burn-block-height,
            donation-location: donation-location,
            donation-id: donation-id,
            certificate-issued: burn-block-height,
            verification-hash: verification-hash,
            is-verified: true,
            special-attributes: special-attributes
        })
        
        ;; Store token owner
        (map-set token-owners token-id recipient)
        
        ;; Set rarity
        (map-set token-rarity token-id rarity)
        
        ;; Update achievements
        (update-achievements recipient (+ (get-donor-nft-count recipient) u1))
        
        ;; Update counters
        (var-set next-token-id (+ token-id u1))
        (var-set total-supply (+ (var-get total-supply) u1))
        
        (ok token-id)
    )
)

;; Transfer NFT (implements SIP-009)
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (let 
        (
            (token-owner (unwrap! (nft-get-owner? blood-donation-certificate token-id) ERR-NOT-FOUND))
        )
        ;; Validate ownership
        (asserts! (is-eq sender token-owner) ERR-TOKEN-NOT-OWNED)
        
        ;; Validate sender authorization
        (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender recipient)) ERR-UNAUTHORIZED)
        
        ;; Check if transfer is locked
        (asserts! (not (default-to false (map-get? transfer-locks token-id))) ERR-TRANSFER-LOCKED)
        
        ;; Execute transfer
        (try! (nft-transfer? blood-donation-certificate token-id sender recipient))
        
        ;; Update token owner mapping
        (map-set token-owners token-id recipient)
        
        ;; Clear any approvals
        (map-delete token-approvals token-id)
        
        (ok true)
    )
)

;; Get the owner of a token (implements SIP-009)
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? blood-donation-certificate token-id))
)

;; Get the last token ID (implements SIP-009)
(define-read-only (get-last-token-id)
    (ok (- (var-get next-token-id) u1))
)

;; Get token URI (implements SIP-009)
(define-read-only (get-token-uri (token-id uint))
    (ok (some (concat BASE-TOKEN-URI (uint-to-ascii token-id))))
)

;; Additional Read-only Functions

;; Get token metadata
(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id)
)

;; Get token rarity
(define-read-only (get-token-rarity (token-id uint))
    (map-get? token-rarity token-id)
)

;; Get blood type name
(define-read-only (get-blood-type-name (blood-type uint))
    (map-get? blood-type-names blood-type)
)

;; Get donor achievements
(define-read-only (get-donor-achievements (donor principal))
    (map-get? donor-achievements donor)
)

;; Get donor's NFT count (simplified implementation)
(define-read-only (get-donor-nft-count (donor principal))
    ;; Simplified implementation - in production, maintain a proper counter per donor
    u1
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-supply: (var-get total-supply),
        next-token-id: (var-get next-token-id),
        contract-paused: (var-get contract-paused),
        collection-royalty: (var-get collection-royalty)
    }
)

;; Get collection info
(define-read-only (get-collection-info)
    {
        name: COLLECTION-NAME,
        symbol: COLLECTION-SYMBOL,
        base-uri: BASE-TOKEN-URI,
        total-supply: (var-get total-supply)
    }
)

;; Verify certificate authenticity
(define-read-only (verify-certificate (token-id uint) (expected-hash (string-ascii 64)))
    (match (map-get? token-metadata token-id)
        metadata
        (and 
            (get is-verified metadata)
            (is-eq (get verification-hash metadata) expected-hash)
        )
        false
    )
)

;; Admin Functions

;; Pause/unpause contract
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (var-set contract-paused paused)
        (ok true)
    )
)

;; Set collection royalty
(define-public (set-collection-royalty (royalty uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (<= royalty u1000) ERR-INVALID-METADATA) ;; Max 10%
        (var-set collection-royalty royalty)
        (ok true)
    )
)

;; Lock/unlock token transfers
(define-public (set-transfer-lock (token-id uint) (locked bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (if locked
            (map-set transfer-locks token-id true)
            (map-delete transfer-locks token-id)
        )
        (ok true)
    )
)

;; Helper function to convert uint to string (simplified)
(define-read-only (uint-to-ascii (value uint))
    "token-id" ;; Placeholder - implement proper conversion in production
)

