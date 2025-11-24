;; Contract: maintenance-futures
;;
;; Description: This contract creates a futures market for heavy machinery maintenance.
;; A service provider can issue pre-paid maintenance vouchers as NFTs to mining companies.
;; Each NFT contains details like service hours and machine type. The core function allows
;; the provider to "redeem" a voucher on behalf of its owner, burning the NFT and logging
;; the service event. This system provides capital flow predictability for the provider
;; and operational flexibility for the mining company, which can also trade the voucher.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Constants, Variables, and Errors
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_VOUCHER_NOT_FOUND (err u101))
(define-constant ERR_NOT_VOUCHER_OWNER (err u102))
(define-constant ERR_VOUCHER_ALREADY_REDEEMED (err u103))
(define-constant ERR_INVALID_REDEEMER (err u104))
(define-constant ERR_OWNER_MISMATCH (err u105))

;; --- NFT Definition ---
(define-non-fungible-token maintenance-voucher uint)

;; --- Data Variables ---
(define-data-var last-voucher-id uint u0)
(define-data-var service-provider principal CONTRACT_OWNER)
(define-data-var redemption-log-nonce uint u0)

;; --- Data Maps ---
;; Stores metadata for each maintenance voucher NFT.
(define-map voucher-metadata uint {
  service-hours: uint,
  machine-type: (string-ascii 64),
  issue-date-term: uint, ;; Represents a term or date, managed externally
  is-redeemed: bool
})

;; Logs the details of each redemption event.
(define-map redemption-log uint {
  voucher-id: uint,
  redeemed-by: principal,
  original-owner: principal,
  work-order-uri: (string-utf8 256)
})

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Administrative Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Sets the certified service provider.
;; @param new-provider: The principal of the new provider.
;; @returns (response bool bool)
(define-public (set-service-provider (new-provider principal))
  (begin
    (asserts! (is-eq tx-sender (var-get service-provider)) ERR_UNAUTHORIZED)
    (ok (var-set service-provider new-provider))
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Core Voucher Issuance and Redemption
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Issues a new maintenance voucher to a mining company.
;; @param company: The principal of the mining company receiving the voucher.
;; @param service-hours: The number of pre-paid maintenance hours.
;; @param machine-type: The type of equipment covered (e.g., "Haul Truck 797F").
;; @param issue-date-term: A numeric representation of the issue date.
;; @returns (response uint) The new voucher ID.
(define-public (issue-voucher (company principal) (service-hours uint) (machine-type (string-ascii 64)) (issue-date-term uint))
  (let ((voucher-id (+ u1 (var-get last-voucher-id))))
    (asserts! (is-eq tx-sender (var-get service-provider)) ERR_UNAUTHORIZED)
    (try! (nft-mint? maintenance-voucher voucher-id company))
    (map-set voucher-metadata voucher-id {
      service-hours: service-hours,
      machine-type: machine-type,
      issue-date-term: issue-date-term,
      is-redeemed: false
    })
    (var-set last-voucher-id voucher-id)
    (ok voucher-id)
  )
)

;; @desc Redeems a maintenance voucher after service is complete.
;; This function is the core of the contract. It can only be called by the service
;; provider, burns the NFT, and creates a permanent record of the work done.
;; @param voucher-id: The ID of the voucher to redeem.
;; @param voucher-owner: The principal of the company that owns the voucher.
;; @param work-order-uri: A link to the service report (e.g., IPFS hash).
;; @returns (response uint) The redemption log ID.
(define-public (redeem-voucher (voucher-id uint) (voucher-owner principal) (work-order-uri (string-utf8 256)))
  (let (
    (current-owner (unwrap! (nft-get-owner? maintenance-voucher voucher-id) ERR_VOUCHER_NOT_FOUND))
    (metadata (unwrap! (map-get? voucher-metadata voucher-id) ERR_VOUCHER_NOT_FOUND))
    (log-id (+ u1 (var-get redemption-log-nonce)))
  )
    ;; --- Validation ---
    (asserts! (is-eq tx-sender (var-get service-provider)) ERR_INVALID_REDEEMER)
    (asserts! (is-eq current-owner voucher-owner) ERR_OWNER_MISMATCH)
    (asserts! (not (get is-redeemed metadata)) ERR_VOUCHER_ALREADY_REDEEMED)

    ;; --- State Update (Burn NFT and update metadata) ---
    (try! (nft-burn? maintenance-voucher voucher-id voucher-owner))
    (map-set voucher-metadata voucher-id (merge metadata { is-redeemed: true }))

    ;; --- Logging ---
    (map-set redemption-log log-id {
      voucher-id: voucher-id,
      redeemed-by: tx-sender,
      original-owner: voucher-owner,
      work-order-uri: work-order-uri
    })
    (var-set redemption-log-nonce log-id)
    (ok log-id)
  )
)

;; @desc Standard NFT transfer for selling or transferring a voucher.
;; @param voucher-id: The voucher ID.
;; @param sender: The current owner.
;; @param recipient: The new owner.
;; @returns (response bool bool)
(define-public (transfer-voucher (voucher-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
    (nft-transfer? maintenance-voucher voucher-id sender recipient)
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Read-Only Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Gets the owner of a specific voucher.
;; @param voucher-id: The ID of the voucher.
;; @returns (response (optional principal))
(define-read-only (get-owner (voucher-id uint))
  (ok (nft-get-owner? maintenance-voucher voucher-id))
)

;; @desc Gets the metadata for a specific voucher.
;; @param voucher-id: The ID of the voucher.
;; @returns (response (optional (tuple)))
(define-read-only (get-voucher-metadata (voucher-id uint))
  (ok (map-get? voucher-metadata voucher-id))
)

;; @desc Gets the details of a specific redemption event.
;; @param log-id: The ID of the redemption log.
;; @returns (response (optional (tuple)))
(define-read-only (get-redemption-details (log-id uint))
  (ok (map-get? redemption-log log-id))
)

;; @desc Gets the current service provider.
;; @returns (response principal)
(define-read-only (get-service-provider)
  (ok (var-get service-provider))
)

;; @desc Gets the total number of vouchers ever issued.
;; @returns (response uint)
(define-read-only (get-last-voucher-id)
  (ok (var-get last-voucher-id))
)