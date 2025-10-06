;; Title: BitHeart Protocol
;; Synopsis: Transparent charitable giving infrastructure secured by Bitcoin's finality
;;
;; Summary:
;; BitHeart transforms philanthropy by anchoring charitable transactions to Bitcoin's 
;; immutable ledger through Stacks Layer 2. NFT-driven campaigns enable verifiable 
;; impact tracking, milestone-based rewards, and automated donation routing-ensuring 
;; every contribution is permanently recorded and transparently allocated.
;;
;; Description:
;; A decentralized charitable infrastructure leveraging Stacks' Clarity smart contracts
;; to create trustless donation flows. Contributors mint impact-NFTs representing their
;; philanthropic participation, with configurable percentage-based charity routing on
;; secondary market transactions. Campaign creators establish time-bound fundraising
;; goals with milestone checkpoints that unlock commemorative rewards for participants.
;; All state transitions are Bitcoin-finalized, providing cryptographic proof of fund
;; allocation and creating an immutable ledger of social impact. The protocol enables
;; direct NFT donations valued at market listing prices, multi-party participation
;; tracking, and owner-controlled emergency pause mechanisms for platform stability.

;; CONSTANTS

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-LISTING-EXPIRED (err u102))
(define-constant ERR-INVALID-PRICE (err u103))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u104))
(define-constant ERR-CAMPAIGN-EXPIRED (err u105))
(define-constant ERR-INSUFFICIENT-FUNDS (err u106))
(define-constant ERR-INVALID-PARAMETER (err u107))
(define-constant ERR-PAUSED (err u108))

;; DATA VARIABLES

(define-data-var total-nfts uint u0)
(define-data-var charity-address principal 'SP000000000000000000002Q6VF78)
(define-data-var donation-percentage uint u20)
(define-data-var total-donations uint u0)
(define-data-var campaign-counter uint u0)
(define-data-var paused bool false)

;; DATA MAPS - NFT CORE

(define-map nft-owners uint principal)

(define-map token-uri uint (string-utf8 256))

(define-map nft-price uint uint)

(define-map nft-metadata
    uint
    {
        creator: principal,
        timestamp: uint,
        category: (string-utf8 64)
    }
)

;; DATA MAPS - CHARITY CAMPAIGNS

(define-map charity-campaigns
    uint
    {
        name: (string-utf8 64),
        description: (string-utf8 256),
        goal: uint,
        raised: uint,
        deadline: uint,
        active: bool
    }
)

(define-map campaign-nfts uint (list 100 uint))

(define-map user-campaign-participation
    { user: principal, campaign-id: uint }
    {
        nfts-donated: (list 100 uint),
        total-value: uint
    }
)

(define-map campaign-milestones
    { campaign-id: uint, milestone-id: uint }
    {
        description: (string-utf8 256),
        target-amount: uint,
        reached: bool,
        reward-uri: (string-utf8 256)
    }
)

(define-map user-rewards principal (list 100 uint))

(define-map user-donations
    { user: principal, campaign-id: uint }
    {
        amount: uint,
        timestamp: uint
    }
)

;; READ-ONLY FUNCTIONS - NFT QUERIES

(define-read-only (get-token-uri (token-id uint))
    (map-get? token-uri token-id)
)

(define-read-only (get-owner (token-id uint))
    (map-get? nft-owners token-id)
)

(define-read-only (get-price (token-id uint))
    (map-get? nft-price token-id)
)

(define-read-only (get-token-metadata (token-id uint))
    (map-get? nft-metadata token-id)
)

;; READ-ONLY FUNCTIONS - CAMPAIGN QUERIES

(define-read-only (get-campaign-details (campaign-id uint))
    (map-get? charity-campaigns campaign-id)
)

(define-read-only (get-campaign-nfts (campaign-id uint))
    (map-get? campaign-nfts campaign-id)
)

(define-read-only (get-user-campaign-stats (user principal) (campaign-id uint))
    (map-get? user-campaign-participation { user: user, campaign-id: campaign-id })
)

(define-read-only (get-campaign-milestone (campaign-id uint) (milestone-id uint))
    (map-get? campaign-milestones { campaign-id: campaign-id, milestone-id: milestone-id })
)

(define-read-only (get-user-rewards (user principal))
    (map-get? user-rewards user)
)

(define-read-only (get-user-donation-history (user principal) (campaign-id uint))
    (map-get? user-donations { user: user, campaign-id: campaign-id })
)

;; PRIVATE FUNCTIONS

(define-private (check-owner (token-id uint) (acc uint))
    (if (is-eq (some tx-sender) (map-get? nft-owners token-id))
        (+ acc u1)
        acc
    )
)

(define-private (transfer-token (token-id uint) (sender principal) (recipient principal))
    (begin
        (map-set nft-owners token-id recipient)
        (ok true)
    )
)

;; PUBLIC FUNCTIONS - NFT CORE

(define-public (mint (uri (string-utf8 256)) (category (string-utf8 64)))
    (let ((token-id (+ (var-get total-nfts) u1)))
        (begin
            (asserts! (not (var-get paused)) ERR-PAUSED)
            (map-set nft-owners token-id tx-sender)
            (map-set token-uri token-id uri)
            (map-set nft-metadata token-id {
                creator: tx-sender,
                timestamp: stacks-block-height,
                category: category
            })
            (var-set total-nfts token-id)
            (ok token-id)
        )
    )
)

(define-public (transfer (token-id uint) (recipient principal))
    (let ((owner (unwrap! (map-get? nft-owners token-id) ERR-NOT-TOKEN-OWNER)))
        (begin
            (asserts! (is-eq tx-sender owner) ERR-NOT-TOKEN-OWNER)
            (transfer-token token-id owner recipient)
        )
    )
)

(define-public (list-for-sale (token-id uint) (price uint))
    (let ((owner (unwrap! (map-get? nft-owners token-id) ERR-NOT-TOKEN-OWNER)))
        (begin
            (asserts! (not (var-get paused)) ERR-PAUSED)
            (asserts! (is-eq tx-sender owner) ERR-NOT-TOKEN-OWNER)
            (asserts! (> price u0) ERR-INVALID-PRICE)
            (map-set nft-price token-id price)
            (ok true)
        )
    )
)

(define-public (buy-nft (token-id uint))
    (let (
        (price (unwrap! (map-get? nft-price token-id) ERR-INVALID-PRICE))
        (owner (unwrap! (map-get? nft-owners token-id) ERR-NOT-TOKEN-OWNER))
        (donation-amount (/ (* price (var-get donation-percentage)) u100))
        (seller-amount (- price donation-amount))
    )
        (begin
            (asserts! (not (var-get paused)) ERR-PAUSED)
            (asserts! (>= (stx-get-balance tx-sender) price) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer payment to seller
            (unwrap! (stx-transfer? seller-amount tx-sender owner) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer donation to charity
            (unwrap! (stx-transfer? donation-amount tx-sender (var-get charity-address)) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer NFT ownership
            (unwrap! (transfer-token token-id owner tx-sender) ERR-NOT-TOKEN-OWNER)
            
            ;; Cleanup and update state
            (map-delete nft-price token-id)
            (var-set total-donations (+ (var-get total-donations) donation-amount))
            (ok true)
        )
    )
)

;; PUBLIC FUNCTIONS - CHARITY CAMPAIGNS

(define-public (create-charity-campaign 
    (name (string-utf8 64))
    (description (string-utf8 256))
    (goal uint)
    (duration uint)
)
    (let ((campaign-id (+ (var-get campaign-counter) u1)))
        (begin
            (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
            (asserts! (> goal u0) ERR-INVALID-PARAMETER)
            (map-set charity-campaigns campaign-id {
                name: name,
                description: description,
                goal: goal,
                raised: u0,
                deadline: (+ stacks-block-height duration),
                active: true
            })
            (var-set campaign-counter campaign-id)
            (ok campaign-id)
        )
    )
)

(define-public (donate-to-campaign (campaign-id uint) (amount uint))
    (let ((campaign (unwrap! (map-get? charity-campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (begin
            (asserts! (get active campaign) ERR-CAMPAIGN-NOT-FOUND)
            (asserts! (<= stacks-block-height (get deadline campaign)) ERR-CAMPAIGN-EXPIRED)
            
            (try! (stx-transfer? amount tx-sender (var-get charity-address)))
            
            (map-set charity-campaigns campaign-id
                (merge campaign { raised: (+ (get raised campaign) amount) })
            )
            (map-set user-donations { user: tx-sender, campaign-id: campaign-id } {
                amount: amount,
                timestamp: stacks-block-height
            })
            (var-set total-donations (+ (var-get total-donations) amount))
            (ok true)
        )
    )
)

(define-public (donate-nft-to-campaign (token-id uint) (campaign-id uint))
    (let (
        (campaign (unwrap! (map-get? charity-campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
        (owner (unwrap! (map-get? nft-owners token-id) ERR-NOT-TOKEN-OWNER))
        (current-nfts (default-to (list) (map-get? campaign-nfts campaign-id)))
        (user-stats (default-to { nfts-donated: (list), total-value: u0 }
            (map-get? user-campaign-participation { user: tx-sender, campaign-id: campaign-id })
        ))
    )
        (begin
            ;; Validation checks
            (asserts! (get active campaign) ERR-CAMPAIGN-NOT-FOUND)
            (asserts! (<= stacks-block-height (get deadline campaign)) ERR-CAMPAIGN-EXPIRED)
            (asserts! (is-eq tx-sender owner) ERR-NOT-TOKEN-OWNER)
            (asserts! (not (var-get paused)) ERR-PAUSED)
            (asserts! (< (len current-nfts) u100) ERR-INVALID-PARAMETER)
            (asserts! (< (len (get nfts-donated user-stats)) u100) ERR-INVALID-PARAMETER)
            
            (let ((nft-value (default-to u0 (map-get? nft-price token-id))))
                (begin
                    ;; Transfer NFT to contract
                    (try! (transfer token-id CONTRACT-OWNER))
                    
                    ;; Update campaign NFT list
                    (map-set campaign-nfts campaign-id
                        (unwrap! (as-max-len? (append current-nfts token-id) u100) ERR-INVALID-PARAMETER)
                    )
                    
                    ;; Update user participation stats
                    (map-set user-campaign-participation { user: tx-sender, campaign-id: campaign-id } {
                        nfts-donated: (unwrap! 
                            (as-max-len? (append (get nfts-donated user-stats) token-id) u100)
                            ERR-INVALID-PARAMETER
                        ),
                        total-value: (+ (get total-value user-stats) nft-value)
                    })
                    
                    ;; Update campaign raised amount
                    (map-set charity-campaigns campaign-id
                        (merge campaign { raised: (+ (get raised campaign) nft-value) })
                    )
                    (ok true)
                )
            )
        )
    )
)

(define-public (end-campaign (campaign-id uint))
    (let ((campaign (unwrap! (map-get? charity-campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (begin
            (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
            (map-set charity-campaigns campaign-id (merge campaign { active: false }))
            (ok true)
        )
    )
)

;; PUBLIC FUNCTIONS - MILESTONE REWARDS

(define-public (add-campaign-milestone
    (campaign-id uint)
    (milestone-id uint)
    (description (string-utf8 256))
    (target-amount uint)
    (reward-uri (string-utf8 256))
)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (is-some (map-get? charity-campaigns campaign-id)) ERR-CAMPAIGN-NOT-FOUND)
        (map-set campaign-milestones { campaign-id: campaign-id, milestone-id: milestone-id } {
            description: description,
            target-amount: target-amount,
            reached: false,
            reward-uri: reward-uri
        })
        (ok true)
    )
)

(define-public (check-and-claim-milestone-reward (campaign-id uint) (milestone-id uint))
    (let (
        (milestone (unwrap!
            (map-get? campaign-milestones { campaign-id: campaign-id, milestone-id: milestone-id })
            ERR-CAMPAIGN-NOT-FOUND
        ))
        (user-participation (unwrap!
            (map-get? user-campaign-participation { user: tx-sender, campaign-id: campaign-id })
            ERR-CAMPAIGN-NOT-FOUND
        ))
        (current-rewards (default-to (list) (map-get? user-rewards tx-sender)))
    )
        (begin
            (asserts! (not (get reached milestone)) ERR-INVALID-PARAMETER)
            (asserts! (>= (get total-value user-participation) (get target-amount milestone)) ERR-INVALID-PARAMETER)
            
            ;; Mint reward NFT
            (let ((new-token-id (try! (mint (get reward-uri milestone) u"milestone-reward"))))
                ;; Update milestone status
                (map-set campaign-milestones { campaign-id: campaign-id, milestone-id: milestone-id }
                    (merge milestone { reached: true })
                )
                
                ;; Add to user rewards
                (map-set user-rewards tx-sender
                    (unwrap! (as-max-len? (append current-rewards new-token-id) u100) ERR-INVALID-PARAMETER)
                )
                (ok new-token-id)
            )
        )
    )
)

;; PUBLIC FUNCTIONS - ANALYTICS

(define-public (generate-campaign-report (campaign-id uint))
    (let (
        (campaign (unwrap! (map-get? charity-campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
        (campaign-nft-list (default-to (list) (map-get? campaign-nfts campaign-id)))
    )
        (ok {
            name: (get name campaign),
            total-raised: (get raised campaign),
            goal-percentage: (/ (* (get raised campaign) u100) (get goal campaign)),
            total-nfts: (len campaign-nft-list),
            is-active: (get active campaign),
            remaining-blocks: (- (get deadline campaign) stacks-block-height)
        })
    )
)

;; ADMINISTRATIVE FUNCTIONS

(define-public (set-charity-address (new-address principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set charity-address new-address)
        (ok true)
    )
)

(define-public (set-donation-percentage (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (<= new-percentage u100) ERR-INVALID-PARAMETER)
        (var-set donation-percentage new-percentage)
        (ok true)
    )
)

(define-public (toggle-pause)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set paused (not (var-get paused)))
        (ok true)
    )
)