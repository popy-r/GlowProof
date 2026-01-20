;; title: GlowProof
;; version: 1.0.0
;; summary: Protocol for tokenizing cosmetic ingredient lists and testing data
;; description: On-chain verification of cosmetic product claims through tokenized
;;              ingredient lists, test results, and certification records

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; NFT for product certificates - each verified product gets a unique token
(define-non-fungible-token product-certificate uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-PRODUCT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-TEST-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-NOT-VERIFIER (err u106))
(define-constant ERR-INVALID-INPUT (err u107))
(define-constant ERR-CERTIFICATE-EXISTS (err u108))

;; Product status types
(define-constant STATUS-PENDING u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-REJECTED u2)
(define-constant STATUS-REVOKED u3)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Product counter for unique IDs
(define-data-var product-id-counter uint u0)

;; Test record counter
(define-data-var test-id-counter uint u0)

;; Certificate counter
(define-data-var certificate-counter uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Authorized verifiers (labs, certifying bodies)
(define-map authorized-verifiers principal bool)

;; Product registry
(define-map products
  uint
  {
    owner: principal,
    name: (string-ascii 64),
    brand: (string-ascii 64),
    ingredient-hash: (buff 32),
    created-at: uint,
    status: uint,
    verified-by: (optional principal),
    verified-at: (optional uint)
  }
)

;; Product lookup by owner
(define-map owner-products principal (list 50 uint))

;; Ingredient lists (detailed breakdown)
(define-map product-ingredients
  uint
  {
    ingredient-count: uint,
    ingredients-uri: (string-ascii 256),
    ingredients-hash: (buff 32)
  }
)

;; Test records for products
(define-map test-records
  uint
  {
    product-id: uint,
    test-type: (string-ascii 64),
    test-lab: principal,
    result-hash: (buff 32),
    passed: bool,
    tested-at: uint,
    notes-uri: (string-ascii 256)
  }
)

;; Tests linked to products
(define-map product-tests uint (list 20 uint))

;; Certificates mapping
(define-map certificates
  uint
  {
    product-id: uint,
    issued-at: uint,
    issued-by: principal,
    expiry: uint,
    certificate-uri: (string-ascii 256)
  }
)

;; Product to certificate mapping
(define-map product-certificate-id uint uint)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is authorized verifier
(define-private (is-authorized-verifier (caller principal))
  (default-to false (map-get? authorized-verifiers caller))
)

;; Get next product ID
(define-private (get-next-product-id)
  (let ((current-id (var-get product-id-counter)))
    (var-set product-id-counter (+ current-id u1))
    current-id
  )
)

;; Get next test ID
(define-private (get-next-test-id)
  (let ((current-id (var-get test-id-counter)))
    (var-set test-id-counter (+ current-id u1))
    current-id
  )
)

;; Get next certificate ID
(define-private (get-next-certificate-id)
  (let ((current-id (var-get certificate-counter)))
    (var-set certificate-counter (+ current-id u1))
    current-id
  )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Add authorized verifier
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers verifier true)
    (ok true)
  )
)

;; Remove authorized verifier
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-delete authorized-verifiers verifier)
    (ok true)
  )
)

;; Register a new cosmetic product
(define-public (register-product
    (name (string-ascii 64))
    (brand (string-ascii 64))
    (ingredient-hash (buff 32))
    (ingredient-count uint)
    (ingredients-uri (string-ascii 256))
  )
  (let
    (
      (product-id (get-next-product-id))
      (current-products (default-to (list) (map-get? owner-products tx-sender)))
    )
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len brand) u0) ERR-INVALID-INPUT)

    ;; Store product
    (map-set products product-id {
      owner: tx-sender,
      name: name,
      brand: brand,
      ingredient-hash: ingredient-hash,
      created-at: stacks-block-height,
      status: STATUS-PENDING,
      verified-by: none,
      verified-at: none
    })

    ;; Store ingredient details
    (map-set product-ingredients product-id {
      ingredient-count: ingredient-count,
      ingredients-uri: ingredients-uri,
      ingredients-hash: ingredient-hash
    })

    ;; Update owner's product list
    (map-set owner-products tx-sender
      (unwrap! (as-max-len? (append current-products product-id) u50) ERR-INVALID-INPUT))

    (ok product-id)
  )
)

;; Submit test results for a product
(define-public (submit-test-result
    (product-id uint)
    (test-type (string-ascii 64))
    (result-hash (buff 32))
    (passed bool)
    (notes-uri (string-ascii 256))
  )
  (let
    (
      (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
      (test-id (get-next-test-id))
      (current-tests (default-to (list) (map-get? product-tests product-id)))
    )
    ;; Only authorized verifiers can submit test results
    (asserts! (is-authorized-verifier tx-sender) ERR-NOT-VERIFIER)

    ;; Store test record
    (map-set test-records test-id {
      product-id: product-id,
      test-type: test-type,
      test-lab: tx-sender,
      result-hash: result-hash,
      passed: passed,
      tested-at: stacks-block-height,
      notes-uri: notes-uri
    })

    ;; Link test to product
    (map-set product-tests product-id
      (unwrap! (as-max-len? (append current-tests test-id) u20) ERR-INVALID-INPUT))

    (ok test-id)
  )
)

;; Verify a product (mark as verified)
(define-public (verify-product (product-id uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
    )
    ;; Only authorized verifiers can verify
    (asserts! (is-authorized-verifier tx-sender) ERR-NOT-VERIFIER)
    ;; Must be in pending status
    (asserts! (is-eq (get status product) STATUS-PENDING) ERR-INVALID-STATUS)

    ;; Update product status
    (map-set products product-id
      (merge product {
        status: STATUS-VERIFIED,
        verified-by: (some tx-sender),
        verified-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Reject a product
(define-public (reject-product (product-id uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
    )
    ;; Only authorized verifiers can reject
    (asserts! (is-authorized-verifier tx-sender) ERR-NOT-VERIFIER)
    ;; Must be in pending status
    (asserts! (is-eq (get status product) STATUS-PENDING) ERR-INVALID-STATUS)

    ;; Update product status
    (map-set products product-id
      (merge product {
        status: STATUS-REJECTED,
        verified-by: (some tx-sender),
        verified-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Revoke product verification
(define-public (revoke-verification (product-id uint))
  (let
    (
      (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
    )
    ;; Only contract owner or original verifier can revoke
    (asserts! (or
      (is-contract-owner)
      (is-eq (some tx-sender) (get verified-by product))
    ) ERR-NOT-AUTHORIZED)
    ;; Must be verified to revoke
    (asserts! (is-eq (get status product) STATUS-VERIFIED) ERR-INVALID-STATUS)

    ;; Update product status
    (map-set products product-id
      (merge product {
        status: STATUS-REVOKED
      })
    )

    (ok true)
  )
)

;; Issue certificate NFT for verified product
(define-public (issue-certificate
    (product-id uint)
    (validity-blocks uint)
    (certificate-uri (string-ascii 256))
  )
  (let
    (
      (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
      (cert-id (get-next-certificate-id))
      (existing-cert (map-get? product-certificate-id product-id))
    )
    ;; Only authorized verifiers can issue certificates
    (asserts! (is-authorized-verifier tx-sender) ERR-NOT-VERIFIER)
    ;; Product must be verified
    (asserts! (is-eq (get status product) STATUS-VERIFIED) ERR-INVALID-STATUS)
    ;; No existing certificate
    (asserts! (is-none existing-cert) ERR-CERTIFICATE-EXISTS)

    ;; Mint NFT certificate to product owner
    (try! (nft-mint? product-certificate cert-id (get owner product)))

    ;; Store certificate details
    (map-set certificates cert-id {
      product-id: product-id,
      issued-at: stacks-block-height,
      issued-by: tx-sender,
      expiry: (+ stacks-block-height validity-blocks),
      certificate-uri: certificate-uri
    })

    ;; Link product to certificate
    (map-set product-certificate-id product-id cert-id)

    (ok cert-id)
  )
)

;; Transfer product ownership
(define-public (transfer-product (product-id uint) (new-owner principal))
  (let
    (
      (product (unwrap! (map-get? products product-id) ERR-PRODUCT-NOT-FOUND))
    )
    ;; Only product owner can transfer
    (asserts! (is-eq (get owner product) tx-sender) ERR-NOT-AUTHORIZED)

    ;; Update product owner
    (map-set products product-id
      (merge product {
        owner: new-owner
      })
    )

    ;; Transfer certificate if exists
    (match (map-get? product-certificate-id product-id)
      cert-id (try! (nft-transfer? product-certificate cert-id tx-sender new-owner))
      true
    )

    (ok true)
  )
)

;; ============================================
;; READ ONLY FUNCTIONS
;; ============================================

;; Get product details
(define-read-only (get-product (product-id uint))
  (map-get? products product-id)
)

;; Get product ingredients
(define-read-only (get-product-ingredients (product-id uint))
  (map-get? product-ingredients product-id)
)

;; Get test record
(define-read-only (get-test-record (test-id uint))
  (map-get? test-records test-id)
)

;; Get all tests for a product
(define-read-only (get-product-test-ids (product-id uint))
  (default-to (list) (map-get? product-tests product-id))
)

;; Get certificate details
(define-read-only (get-certificate (cert-id uint))
  (map-get? certificates cert-id)
)

;; Get product certificate ID
(define-read-only (get-product-certificate (product-id uint))
  (map-get? product-certificate-id product-id)
)

;; Check if certificate is valid (not expired)
(define-read-only (is-certificate-valid (cert-id uint))
  (match (map-get? certificates cert-id)
    cert (< stacks-block-height (get expiry cert))
    false
  )
)

;; Verify ingredient hash matches
(define-read-only (verify-ingredients (product-id uint) (hash-to-verify (buff 32)))
  (match (map-get? products product-id)
    product (is-eq (get ingredient-hash product) hash-to-verify)
    false
  )
)

;; Check if principal is verifier
(define-read-only (is-verifier (principal principal))
  (is-authorized-verifier principal)
)

;; Get products owned by principal
(define-read-only (get-owner-products (owner principal))
  (default-to (list) (map-get? owner-products owner))
)

;; Get total product count
(define-read-only (get-total-products)
  (var-get product-id-counter)
)

;; Get total test count
(define-read-only (get-total-tests)
  (var-get test-id-counter)
)

;; Get total certificates issued
(define-read-only (get-total-certificates)
  (var-get certificate-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Check product verification status
(define-read-only (get-product-status (product-id uint))
  (match (map-get? products product-id)
    product (some (get status product))
    none
  )
)

;; Check if product is verified
(define-read-only (is-product-verified (product-id uint))
  (match (map-get? products product-id)
    product (is-eq (get status product) STATUS-VERIFIED)
    false
  )
)
