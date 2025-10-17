;; E-Commerce Analytics Platform Smart Contract
;; A decentralized marketplace contract that enables product listings, purchase transactions,
;; customer behavior tracking, merchant performance analytics, and comprehensive business
;; intelligence reporting for retail and e-commerce operations on the Stacks blockchain.

;; Contract owner definition
(define-constant contract-owner tx-sender)

;; Error codes for validation and authorization failures
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-PRODUCT-DOES-NOT-EXIST (err u101))
(define-constant ERR-DUPLICATE-RECORD (err u102))
(define-constant ERR-INVALID-QUANTITY (err u103))
(define-constant ERR-INVALID-PRICE (err u104))
(define-constant ERR-INSUFFICIENT-STOCK (err u105))
(define-constant ERR-NOT-AUTHORIZED (err u106))
(define-constant ERR-PLATFORM-DISABLED (err u107))
(define-constant ERR-INVALID-NAME (err u108))
(define-constant ERR-PRODUCT-DISABLED (err u109))
(define-constant ERR-INVALID-COMMISSION (err u110))
(define-constant ERR-INVALID-DATE-RANGE (err u111))
(define-constant ERR-INVALID-STOCK-AMOUNT (err u112))
(define-constant ERR-INVALID-CATEGORY (err u113))

;; Platform-wide configuration variables
(define-data-var commission-percentage uint u25)
(define-data-var total-revenue uint u0)
(define-data-var transaction-count uint u0)
(define-data-var platform-active bool true)

;; Auto-increment counters for unique identifiers
(define-data-var product-id-counter uint u1)
(define-data-var transaction-id-counter uint u1)

;; Product catalog storage with inventory and sales metrics
(define-map products
    { product-id: uint }
    {
        name: (string-ascii 50),
        price: uint,
        stock: uint,
        category: (string-ascii 30),
        seller: principal,
        units-sold: uint,
        revenue: uint,
        created-at: uint,
        active: bool
    }
)

;; Transaction records for all completed purchases
(define-map transactions
    { transaction-id: uint }
    {
        product-id: uint,
        buyer: principal,
        seller: principal,
        quantity: uint,
        total-amount: uint,
        timestamp: uint,
        payment-method: (string-ascii 20)
    }
)

;; Customer purchase behavior and loyalty tracking
(define-map customers
    { customer: principal }
    {
        purchase-count: uint,
        total-spent: uint,
        first-purchase: uint,
        last-purchase: uint,
        favorite-category: (string-ascii 30),
        loyalty-points: uint
    }
)

;; Merchant sales performance and reputation metrics
(define-map sellers
    { seller: principal }
    {
        product-count: uint,
        sales-count: uint,
        total-revenue: uint,
        reputation-score: uint,
        joined-at: uint,
        active: bool
    }
)

;; Category-level aggregated analytics
(define-map categories
    { category: (string-ascii 30) }
    {
        product-count: uint,
        sales-count: uint,
        revenue: uint,
        average-price: uint
    }
)

;; Access control list for analytics personnel
(define-map analysts
    { analyst: principal }
    { authorized: bool }
)

;; Validates stock amount is within acceptable range
(define-private (is-valid-stock (amount uint))
    (and (>= amount u0) (<= amount u1000000))
)

;; Validates category name length
(define-private (is-valid-category (name (string-ascii 30)))
    (and (> (len name) u0) (<= (len name) u30))
)

;; Checks if product ID exists in catalog
(define-private (product-exists (id uint))
    (and (> id u0) (< id (var-get product-id-counter)))
)

;; Returns platform-wide statistics and configuration
(define-read-only (get-platform-stats)
    {
        revenue: (var-get total-revenue),
        transactions: (var-get transaction-count),
        commission: (var-get commission-percentage),
        active: (var-get platform-active)
    }
)

;; Retrieves complete product information by ID
(define-read-only (get-product (id uint))
    (map-get? products { product-id: id })
)

;; Retrieves transaction details by ID
(define-read-only (get-transaction (id uint))
    (map-get? transactions { transaction-id: id })
)

;; Retrieves customer analytics profile
(define-read-only (get-customer-profile (address principal))
    (map-get? customers { customer: address })
)

;; Retrieves seller performance metrics
(define-read-only (get-seller-stats (address principal))
    (map-get? sellers { seller: address })
)

;; Retrieves category performance data
(define-read-only (get-category-stats (name (string-ascii 30)))
    (map-get? categories { category: name })
)

;; Calculates average purchase value for a customer
(define-read-only (get-customer-average-order (address principal))
    (match (map-get? customers { customer: address })
        profile
        (let ((spent (get total-spent profile))
              (orders (get purchase-count profile)))
            (if (> orders u0)
                (/ spent orders)
                u0))
        u0)
)

;; Determines if product meets high-performer threshold
(define-read-only (is-top-product (id uint) (threshold uint))
    (match (map-get? products { product-id: id })
        product
        (>= (get units-sold product) threshold)
        false)
)

;; Checks if address has analytics access
(define-read-only (is-analyst (address principal))
    (default-to false (get authorized (map-get? analysts { analyst: address })))
)

;; Creates new product listing in marketplace
(define-public (create-product (name (string-ascii 50)) (price uint) (stock uint) (category (string-ascii 30)))
    (let ((id (var-get product-id-counter))
          (seller tx-sender))
        (asserts! (var-get platform-active) ERR-PLATFORM-DISABLED)
        (asserts! (> price u0) ERR-INVALID-PRICE)
        (asserts! (> (len name) u0) ERR-INVALID-NAME)
        (asserts! (is-valid-stock stock) ERR-INVALID-STOCK-AMOUNT)
        (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
        
        (map-set products
            { product-id: id }
            {
                name: name,
                price: price,
                stock: stock,
                category: category,
                seller: seller,
                units-sold: u0,
                revenue: u0,
                created-at: block-height,
                active: true
            }
        )
        
        (update-seller-metrics seller u1 u0 u0)
        (update-category-metrics category u1 u0 u0 price)
        (var-set product-id-counter (+ id u1))
        
        (ok id))
)

;; Processes customer purchase transaction
(define-public (purchase-product (id uint) (quantity uint))
    (let ((buyer tx-sender)
          (tx-id (var-get transaction-id-counter)))
        (asserts! (var-get platform-active) ERR-PLATFORM-DISABLED)
        (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
        (asserts! (product-exists id) ERR-PRODUCT-DOES-NOT-EXIST)
        
        (match (map-get? products { product-id: id })
            product
            (let ((seller (get seller product))
                  (price (get price product))
                  (current-stock (get stock product))
                  (total (+ price quantity))
                  (commission (/ (* total (var-get commission-percentage)) u10000)))
                
                (asserts! (get active product) ERR-PRODUCT-DISABLED)
                (asserts! (>= current-stock quantity) ERR-INSUFFICIENT-STOCK)
                
                (map-set products
                    { product-id: id }
                    (merge product {
                        stock: (- current-stock quantity),
                        units-sold: (+ (get units-sold product) quantity),
                        revenue: (+ (get revenue product) total)
                    })
                )
                
                (map-set transactions
                    { transaction-id: tx-id }
                    {
                        product-id: id,
                        buyer: buyer,
                        seller: seller,
                        quantity: quantity,
                        total-amount: total,
                        timestamp: block-height,
                        payment-method: "STX"
                    }
                )
                
                (update-customer-metrics buyer total (get category product))
                (update-seller-metrics seller u0 quantity total)
                (update-category-metrics (get category product) u0 quantity total price)
                
                (var-set total-revenue (+ (var-get total-revenue) total))
                (var-set transaction-count (+ (var-get transaction-count) u1))
                (var-set transaction-id-counter (+ tx-id u1))
                
                (ok tx-id))
            ERR-PRODUCT-DOES-NOT-EXIST))
)

;; Updates product price and adds inventory
(define-public (update-product (id uint) (new-price uint) (add-stock uint))
    (begin
        (asserts! (product-exists id) ERR-PRODUCT-DOES-NOT-EXIST)
        (asserts! (> new-price u0) ERR-INVALID-PRICE)
        (asserts! (is-valid-stock add-stock) ERR-INVALID-STOCK-AMOUNT)
        
        (match (map-get? products { product-id: id })
            product
            (begin
                (asserts! (is-eq tx-sender (get seller product)) ERR-NOT-AUTHORIZED)
                
                (map-set products
                    { product-id: id }
                    (merge product {
                        price: new-price,
                        stock: (+ (get stock product) add-stock)
                    })
                )
                (ok true))
            ERR-PRODUCT-DOES-NOT-EXIST))
)

;; Deactivates product listing
(define-public (deactivate-product (id uint))
    (begin
        (asserts! (product-exists id) ERR-PRODUCT-DOES-NOT-EXIST)
        
        (match (map-get? products { product-id: id })
            product
            (begin
                (asserts! (is-eq tx-sender (get seller product)) ERR-NOT-AUTHORIZED)
                
                (map-set products
                    { product-id: id }
                    (merge product { active: false })
                )
                (ok true))
            ERR-PRODUCT-DOES-NOT-EXIST))
)

;; Updates platform commission rate
(define-public (set-commission (rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
        (asserts! (<= rate u1000) ERR-INVALID-COMMISSION)
        (var-set commission-percentage rate)
        (ok true))
)

;; Toggles platform operational status
(define-public (toggle-platform)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
        (var-set platform-active (not (var-get platform-active)))
        (ok (var-get platform-active)))
)

;; Grants analytics access to address
(define-public (authorize-analyst (address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
        (asserts! (not (is-eq address contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set analysts { analyst: address } { authorized: true })
        (ok true))
)

;; Revokes analytics access from address
(define-public (revoke-analyst (address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
        (asserts! (not (is-eq address contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set analysts { analyst: address } { authorized: false })
        (ok true))
)

;; Updates customer analytics after purchase
(define-private (update-customer-metrics (address principal) (amount uint) (category (string-ascii 30)))
    (let ((profile (default-to
            {
                purchase-count: u0,
                total-spent: u0,
                first-purchase: block-height,
                last-purchase: u0,
                favorite-category: category,
                loyalty-points: u0
            }
            (map-get? customers { customer: address }))))
        
        (map-set customers
            { customer: address }
            {
                purchase-count: (+ (get purchase-count profile) u1),
                total-spent: (+ (get total-spent profile) amount),
                first-purchase: (if (is-eq (get purchase-count profile) u0) 
                                   block-height 
                                   (get first-purchase profile)),
                last-purchase: block-height,
                favorite-category: category,
                loyalty-points: (+ (get loyalty-points profile) (/ amount u100))
            }
        )
    )
)

;; Updates seller performance metrics
(define-private (update-seller-metrics (address principal) (new-products uint) (new-sales uint) (revenue uint))
    (let ((profile (default-to
            {
                product-count: u0,
                sales-count: u0,
                total-revenue: u0,
                reputation-score: u5,
                joined-at: block-height,
                active: true
            }
            (map-get? sellers { seller: address }))))
        
        (map-set sellers
            { seller: address }
            {
                product-count: (+ (get product-count profile) new-products),
                sales-count: (+ (get sales-count profile) new-sales),
                total-revenue: (+ (get total-revenue profile) revenue),
                reputation-score: (get reputation-score profile),
                joined-at: (if (is-eq (get product-count profile) u0) 
                              block-height 
                              (get joined-at profile)),
                active: true
            }
        )
    )
)

;; Updates category aggregated metrics
(define-private (update-category-metrics (name (string-ascii 30)) (new-products uint) (new-sales uint) (revenue uint) (price uint))
    (let ((stats (default-to
            {
                product-count: u0,
                sales-count: u0,
                revenue: u0,
                average-price: u0
            }
            (map-get? categories { category: name }))))
        
        (let ((total-products (+ (get product-count stats) new-products))
              (category-revenue (+ (get revenue stats) revenue)))
            
            (map-set categories
                { category: name }
                {
                    product-count: total-products,
                    sales-count: (+ (get sales-count stats) new-sales),
                    revenue: category-revenue,
                    average-price: (if (> total-products u0)
                                      (/ category-revenue total-products)
                                      u0)
                }
            )
        )
    )
)

;; Generates sales report for specified block range
(define-public (generate-sales-report (start-block uint) (end-block uint))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (is-analyst tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (<= start-block end-block) ERR-INVALID-DATE-RANGE)
        (ok (get-platform-stats)))
)

;; Generates detailed customer insights report
(define-public (generate-customer-report (address principal))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (is-analyst tx-sender)) ERR-NOT-AUTHORIZED)
        (match (map-get? customers { customer: address })
            profile
            (ok {
                customer: address,
                lifetime-value: (get-customer-average-order address),
                analytics: profile
            })
            ERR-PRODUCT-DOES-NOT-EXIST))
)