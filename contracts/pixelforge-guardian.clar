;; PixelForge-Guardian: Advanced Digital Creation Protection Framework
;; Comprehensive solution for safeguarding digital masterpieces across decentralized networks

;; System Constants and Error Management
(define-constant ERR-ITEM-MISSING (err u301))
(define-constant ERR-DUPLICATE-ENTRY (err u302)) 
(define-constant ERR-INVALID-FORMAT (err u303))
(define-constant ERR-SIZE-VIOLATION (err u304)) 
(define-constant ERR-UNAUTHORIZED-USER (err u305)) 
(define-constant ERR-PERMISSION-DENIED (err u306))
(define-constant ERR-REQUIRES-ADMIN (err u307))
(define-constant ERR-OPERATION-BLOCKED (err u308))  
(define-constant SYSTEM-ADMIN tx-sender)  

;; Global State Management Variables
(define-data-var total-registered-items uint u0)  
(define-data-var exhibition-registry-count uint u0)  

;; Primary Data Storage: Registered Digital Creations
(define-map digital-creations-registry
    {creation-id: uint}
    {
        creation-name: (string-ascii 64),
        artist-identifier: (string-ascii 32),
        legal-holder: principal,
        runtime-length: uint,
        block-registered: uint,
        category-type: (string-ascii 32),
        metadata-labels: (list 8 (string-ascii 24))
    }
)

;; User Authorization Matrix for Digital Assets
(define-map user-authorization-matrix
    {creation-id: uint, authorized-user: principal}
    {has-permission: bool}
)

;; Complete Authorization Transaction Ledger
(define-map permission-transaction-log
    {creation-id: uint, permission-grantor: principal, permission-recipient: principal}
    {
        authorization-timestamp: uint,
        termination-timestamp: uint,
        current-status: bool
    }
)

;; User Evaluation and Rating System
(define-map creation-evaluation-data
    {creation-id: uint, evaluator: principal}
    {
        score-value: uint,
        evaluation-commentary: (optional (string-ascii 256)),
        last-updated: uint,
        initial-evaluation: uint
    }
)

;; Statistical Aggregation for Evaluations
(define-map evaluation-statistics
    {creation-id: uint}
    {
        evaluation-count: uint,
        most-recent-evaluation: uint
    }
)

;; Personal Collection Management System
(define-map personal-collection-registry
    {collection-owner: principal, collection-number: uint}
    {
        collection-title: (string-ascii 64),
        collection-summary: (string-ascii 128),
        establishment-timestamp: uint,
        modification-timestamp: uint,
        contained-items: uint,
        visibility-public: bool
    }
)

;; Collection Item Associations
(define-map collection-item-mapping
    {collection-owner: principal, collection-number: uint, creation-id: uint}
    {
        insertion-timestamp: uint,
        arrangement-position: uint
    }
)

;; Collection Counter Management
(define-map owner-collection-tracking
    {collection-owner: principal}
    {latest-collection-number: uint}
)

;; Thematic Exhibition Framework
(define-map thematic-exhibition-catalog
    {exhibition-number: uint}
    {
        exhibition-title: (string-ascii 64),
        exhibition-description: (string-ascii 256),
        exhibition-creator: principal,
        thematic-focus: (string-ascii 32),
        creation-timestamp: uint,
        last-modification: uint,
        total-exhibits: uint,
        open-collaboration: bool
    }
)

;; Exhibition Participation Registry
(define-map exhibition-participation-registry
    {exhibition-number: uint, participant-user: principal}
    {
        participation-active: bool,
        participation-start: uint,
        creator-privilege: bool
    }
)

;; Exhibition Content Mapping
(define-map exhibition-content-registry
    {exhibition-number: uint, creation-id: uint}
    {
        content-contributor: principal,
        addition-timestamp: uint
    }
)

;; Validation Helper Functions

;; Confirms digital creation exists in registry
(define-private (creation-registered (creation-id uint))
    (is-some (map-get? digital-creations-registry {creation-id: creation-id}))
)

;; Verifies ownership of specified digital creation
(define-private (verify-creation-ownership (creation-id uint) (user-principal principal))
    (match (map-get? digital-creations-registry {creation-id: creation-id})
        creation-record (is-eq (get legal-holder creation-record) user-principal)
        false
    )
)

;; Retrieves duration value for digital creation
(define-private (extract-creation-duration (creation-id uint))
    (default-to u0 
        (get runtime-length 
            (map-get? digital-creations-registry {creation-id: creation-id})
        )
    )
)

;; Validates individual metadata label format
(define-private (validate-single-label (label (string-ascii 24)))
    (and 
        (> (len label) u0)
        (< (len label) u25)
    )
)

;; Validates complete metadata label collection
(define-private (validate-label-collection (labels (list 8 (string-ascii 24))))
    (and
        (> (len labels) u0)
        (<= (len labels) u8)
        (is-eq (len (filter validate-single-label labels)) (len labels))
    )
)

;; Retrieves most recent collection identifier
(define-private (fetch-latest-collection-id (owner-principal principal))
    (get latest-collection-number (default-to {latest-collection-number: u0} 
        (map-get? owner-collection-tracking {collection-owner: owner-principal})))
)

;; Transforms creation ID for batch processing
(define-private (transform-creation-identifier (creation-id uint))
    {creation-id: creation-id}
)

;; Processes creation addition to exhibition
(define-private (process-exhibition-addition (creation-data {creation-id: uint}))
    (let
        ((target-creation-id (get creation-id creation-data)))
        (and 
            (creation-registered target-creation-id)
            (map-insert exhibition-content-registry
                {exhibition-number: (var-get exhibition-registry-count), creation-id: target-creation-id}
                {
                    content-contributor: tx-sender,
                    addition-timestamp: block-height
                }
            )
        )
    )
)

;; Core Public Interface Functions

;; Digital Creation Registration Process
(define-public (register-new-creation 
        (creation-name (string-ascii 64))
        (artist-identifier (string-ascii 32))
        (runtime-length uint)
        (category-type (string-ascii 32))
        (metadata-labels (list 8 (string-ascii 24)))
    )
    (let
        ((next-creation-id (+ (var-get total-registered-items) u1)))

        ;; Input validation and constraint checking
        (asserts! (and (> (len creation-name) u0) (< (len creation-name) u65)) ERR-INVALID-FORMAT)
        (asserts! (and (> (len artist-identifier) u0) (< (len artist-identifier) u33)) ERR-INVALID-FORMAT)
        (asserts! (and (> runtime-length u0) (< runtime-length u10000)) ERR-SIZE-VIOLATION)
        (asserts! (and (> (len category-type) u0) (< (len category-type) u33)) ERR-INVALID-FORMAT)
        (asserts! (validate-label-collection metadata-labels) ERR-INVALID-FORMAT)

        ;; Register digital creation in primary registry
        (map-insert digital-creations-registry
            {creation-id: next-creation-id}
            {
                creation-name: creation-name,
                artist-identifier: artist-identifier,
                legal-holder: tx-sender,
                runtime-length: runtime-length,
                block-registered: block-height,
                category-type: category-type,
                metadata-labels: metadata-labels
            }
        )

        ;; Establish default owner authorization
        (map-insert user-authorization-matrix
            {creation-id: next-creation-id, authorized-user: tx-sender}
            {has-permission: true}
        )

        ;; Update global counter and return new identifier
        (var-set total-registered-items next-creation-id)
        (ok next-creation-id)
    )
)

;; Authorization Grant Management
(define-public (establish-user-authorization 
        (creation-id uint)
        (target-recipient principal)
    )
    (let
        ((creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING)))

        ;; Security and ownership validation
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (is-eq (get legal-holder creation-record) tx-sender) ERR-UNAUTHORIZED-USER)
        (asserts! (not (is-eq tx-sender target-recipient)) ERR-INVALID-FORMAT)

        ;; Prevent duplicate authorization grants
        (asserts! (is-none (map-get? user-authorization-matrix {creation-id: creation-id, authorized-user: target-recipient})) 
                 ERR-DUPLICATE-ENTRY)

        ;; Execute authorization establishment
        (map-insert user-authorization-matrix
            {creation-id: creation-id, authorized-user: target-recipient}
            {has-permission: true}
        )

        ;; Maintain comprehensive transaction log
        (map-insert permission-transaction-log
            {creation-id: creation-id, permission-grantor: tx-sender, permission-recipient: target-recipient}
            {
                authorization-timestamp: block-height,
                termination-timestamp: u0,
                current-status: true
            }
        )

        (ok true)
    )
)

;; Authorization Termination Process
(define-public (terminate-user-authorization 
        (creation-id uint)
        (target-recipient principal)
    )
    (let
        ((creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING))
         (transaction-record (unwrap! (map-get? permission-transaction-log {creation-id: creation-id, permission-grantor: tx-sender, permission-recipient: target-recipient}) ERR-ITEM-MISSING)))

        ;; Authorization and status validation
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (is-eq (get legal-holder creation-record) tx-sender) ERR-UNAUTHORIZED-USER)
        (asserts! (get current-status transaction-record) ERR-PERMISSION-DENIED)

        (ok true)
    )
)

;; User Evaluation Submission System
(define-public (submit-creation-evaluation 
        (creation-id uint)
        (score-value uint)
        (evaluation-commentary (optional (string-ascii 256)))
    )
    (let
        ((creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING))
         (user-access-status (default-to {has-permission: false} (map-get? user-authorization-matrix {creation-id: creation-id, authorized-user: tx-sender})))
         (prior-evaluation (map-get? creation-evaluation-data {creation-id: creation-id, evaluator: tx-sender})))

        ;; Access control and parameter validation
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (or 
                    (is-eq (get legal-holder creation-record) tx-sender)
                    (get has-permission user-access-status)
                  ) 
                ERR-PERMISSION-DENIED)
        (asserts! (and (>= score-value u1) (<= score-value u5)) ERR-INVALID-FORMAT)

        ;; Commentary length validation when provided
        (if (is-some evaluation-commentary)
            (asserts! (and 
                        (> (len (default-to "" evaluation-commentary)) u0) 
                        (< (len (default-to "" evaluation-commentary)) u257)
                      ) 
                    ERR-INVALID-FORMAT)
            true
        )

        ;; Process evaluation submission or update
        (if (is-some prior-evaluation)
            ;; Update existing evaluation record
            (map-set creation-evaluation-data
                {creation-id: creation-id, evaluator: tx-sender}
                {
                    score-value: score-value,
                    evaluation-commentary: evaluation-commentary,
                    last-updated: block-height,
                    initial-evaluation: (get initial-evaluation (unwrap! prior-evaluation ERR-ITEM-MISSING))
                }
            )
            ;; Create new evaluation record
            (map-insert creation-evaluation-data
                {creation-id: creation-id, evaluator: tx-sender}
                {
                    score-value: score-value,
                    evaluation-commentary: evaluation-commentary,
                    last-updated: block-height,
                    initial-evaluation: block-height
                }
            )
        )

        ;; Maintain evaluation statistics
        (match (map-get? evaluation-statistics {creation-id: creation-id})
            current-stats (map-set evaluation-statistics
                {creation-id: creation-id}
                (merge current-stats {
                    evaluation-count: (if (is-some prior-evaluation) 
                                      (get evaluation-count current-stats) 
                                      (+ (get evaluation-count current-stats) u1)),
                    most-recent-evaluation: block-height
                })
            )
            (map-insert evaluation-statistics
                {creation-id: creation-id}
                {
                    evaluation-count: u1,
                    most-recent-evaluation: block-height
                }
            )
        )

        (ok true)
    )
)

;; Digital Creation Removal Process
(define-public (remove-registered-creation (creation-id uint))
    (let
        ((creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING)))

        ;; Ownership and existence validation
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (is-eq (get legal-holder creation-record) tx-sender) ERR-UNAUTHORIZED-USER)

        ;; Execute removal from system registries
        (map-delete digital-creations-registry {creation-id: creation-id})
        (map-delete user-authorization-matrix {creation-id: creation-id, authorized-user: tx-sender})
        (ok true)
    )
)

;; Ownership Transfer Management
(define-public (execute-ownership-transfer (creation-id uint) (new-legal-holder principal))
    (let
        ((creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING)))

        ;; Authorization and existence verification
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (is-eq (get legal-holder creation-record) tx-sender) ERR-UNAUTHORIZED-USER)

        ;; Execute ownership modification
        (map-set digital-creations-registry
            {creation-id: creation-id}
            (merge creation-record {legal-holder: new-legal-holder})
        )
        (ok true)
    )
)

;; Metadata Update Operations
(define-public (modify-creation-metadata 
        (creation-id uint) 
        (updated-name (string-ascii 64)) 
        (updated-duration uint) 
        (updated-category (string-ascii 32)) 
        (updated-labels (list 8 (string-ascii 24)))
    )
    (let
        ((creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING)))

        ;; Comprehensive validation checks
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (is-eq (get legal-holder creation-record) tx-sender) ERR-UNAUTHORIZED-USER)
        (asserts! (and (> (len updated-name) u0) (< (len updated-name) u65)) ERR-INVALID-FORMAT)
        (asserts! (and (> updated-duration u0) (< updated-duration u10000)) ERR-SIZE-VIOLATION)
        (asserts! (and (> (len updated-category) u0) (< (len updated-category) u33)) ERR-INVALID-FORMAT)
        (asserts! (validate-label-collection updated-labels) ERR-INVALID-FORMAT)

        ;; Apply metadata modifications
        (map-set digital-creations-registry
            {creation-id: creation-id}
            (merge creation-record {
                creation-name: updated-name,
                runtime-length: updated-duration,
                category-type: updated-category,
                metadata-labels: updated-labels
            })
        )
        (ok true)
    )
)

;; Personal Collection Integration
(define-public (integrate-into-collection 
        (collection-number uint)
        (creation-id uint)
    )
    (let
        ((collection-record (unwrap! (map-get? personal-collection-registry {collection-owner: tx-sender, collection-number: collection-number}) ERR-ITEM-MISSING))
         (creation-record (unwrap! (map-get? digital-creations-registry {creation-id: creation-id}) ERR-ITEM-MISSING))
         (user-access-status (default-to {has-permission: false} (map-get? user-authorization-matrix {creation-id: creation-id, authorized-user: tx-sender}))))

        ;; Comprehensive access validation
        (asserts! (creation-registered creation-id) ERR-ITEM-MISSING)
        (asserts! (or 
                    (is-eq (get legal-holder creation-record) tx-sender)
                    (get has-permission user-access-status)
                  ) 
                ERR-PERMISSION-DENIED)

        ;; Prevent duplicate collection entries
        (asserts! (is-none (map-get? collection-item-mapping {collection-owner: tx-sender, collection-number: collection-number, creation-id: creation-id})) 
                 ERR-DUPLICATE-ENTRY)

        (ok true)
    )
)

;; Thematic Exhibition Creation Framework
(define-public (establish-thematic-exhibition
        (exhibition-title (string-ascii 64))
        (exhibition-description (string-ascii 256))
        (thematic-focus (string-ascii 32))
        (founding-creations (list 20 uint))
        (open-collaboration bool)
    )
    (let
        ((new-exhibition-number (+ (var-get exhibition-registry-count) u1))
         (validated-creations (filter creation-registered founding-creations)))

        ;; Input parameter validation
        (asserts! (and (> (len exhibition-title) u0) (< (len exhibition-title) u65)) ERR-INVALID-FORMAT)
        (asserts! (and (> (len exhibition-description) u0) (< (len exhibition-description) u257)) ERR-INVALID-FORMAT)
        (asserts! (and (> (len thematic-focus) u0) (< (len thematic-focus) u33)) ERR-INVALID-FORMAT)

        ;; Establish exhibition creator participation
        (map-insert exhibition-participation-registry
            {exhibition-number: new-exhibition-number, participant-user: tx-sender}
            {
                participation-active: true,
                participation-start: block-height,
                creator-privilege: true
            }
        )

        ;; Process validated creation additions
        (map process-exhibition-addition (map transform-creation-identifier validated-creations))

        ;; Update global exhibition counter
        (var-set exhibition-registry-count new-exhibition-number)

        (ok new-exhibition-number)
    )
)

