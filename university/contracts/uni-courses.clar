;; Decentralized University Courses Platform
;; A comprehensive smart contract for managing courses, enrollments, and certifications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-enrolled (err u106))
(define-constant err-not-enrolled (err u107))
(define-constant err-course-inactive (err u108))
(define-constant err-already-completed (err u109))

;; Data Variables
(define-data-var course-nonce uint u0)
(define-data-var enrollment-nonce uint u0)
(define-data-var platform-fee-percentage uint u5)

;; Data Maps
(define-map courses
    uint
    {
        instructor: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        price: uint,
        duration-weeks: uint,
        max-students: uint,
        enrolled-count: uint,
        is-active: bool,
        created-at: uint
    }
)

(define-map enrollments
    {course-id: uint, student: principal}
    {
        enrollment-id: uint,
        enrolled-at: uint,
        completed: bool,
        completion-date: (optional uint),
        grade: (optional uint),
        certified: bool
    }
)

(define-map instructor-profiles
    principal
    {
        name: (string-ascii 50),
        bio: (string-ascii 200),
        total-courses: uint,
        total-students: uint,
        rating: uint,
        verified: bool
    }
)

(define-map student-profiles
    principal
    {
        name: (string-ascii 50),
        enrolled-courses: uint,
        completed-courses: uint,
        total-certifications: uint
    }
)

(define-map course-reviews
    {course-id: uint, student: principal}
    {
        rating: uint,
        comment: (string-ascii 300),
        timestamp: uint
    }
)

(define-map certifications
    {course-id: uint, student: principal}
    {
        issued-at: uint,
        certificate-hash: (buff 32),
        grade: uint
    }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Public Functions - Course Management
(define-public (create-course (title (string-ascii 100)) (description (string-ascii 500)) 
                              (price uint) (duration-weeks uint) (max-students uint))
    (let
        (
            (new-course-id (+ (var-get course-nonce) u1))
            (validated-price (if (<= price u1000000000000) price u0))
        )
        (asserts! (> (len title) u0) err-invalid-input)
        (asserts! (> (len description) u0) err-invalid-input)
        (asserts! (> duration-weeks u0) err-invalid-input)
        (asserts! (and (> max-students u0) (<= max-students u10000)) err-invalid-input)
        
        (map-set courses new-course-id
            {
                instructor: tx-sender,
                title: title,
                description: description,
                price: validated-price,
                duration-weeks: duration-weeks,
                max-students: max-students,
                enrolled-count: u0,
                is-active: true,
                created-at: block-height
            }
        )
        
        (map-set instructor-profiles tx-sender
            (merge 
                (default-to 
                    {name: "", bio: "", total-courses: u0, total-students: u0, rating: u0, verified: false}
                    (map-get? instructor-profiles tx-sender)
                )
                {total-courses: (+ (default-to u0 (get total-courses (map-get? instructor-profiles tx-sender))) u1)}
            )
        )
        
        (var-set course-nonce new-course-id)
        (ok new-course-id)
    )
)

(define-public (update-course (course-id uint) (title (string-ascii 100)) 
                              (description (string-ascii 500)) (price uint) (is-active bool))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (validated-price (if (<= price u1000000000000) price (get price course)))
        )
        (asserts! (is-eq (get instructor course) tx-sender) err-unauthorized)
        (asserts! (> (len title) u0) err-invalid-input)
        (asserts! (> (len description) u0) err-invalid-input)
        
        (map-set courses course-id
            (merge course {
                title: title,
                description: description,
                price: validated-price,
                is-active: is-active
            })
        )
        (ok true)
    )
)

(define-public (toggle-course-status (course-id uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
        )
        (asserts! (is-eq (get instructor course) tx-sender) err-unauthorized)
        (map-set courses course-id (merge course {is-active: (not (get is-active course))}))
        (ok true)
    )
)

;; Public Functions - Enrollment
(define-public (enroll-in-course (course-id uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (new-enrollment-id (+ (var-get enrollment-nonce) u1))
            (course-price (get price course))
            (validated-price (if (<= course-price u1000000000000) course-price u0))
            (platform-fee (calculate-platform-fee validated-price))
            (instructor-payment (- validated-price platform-fee))
        )
        (asserts! (get is-active course) err-course-inactive)
        (asserts! (< (get enrolled-count course) (get max-students course)) err-invalid-input)
        (asserts! (is-none (map-get? enrollments {course-id: course-id, student: tx-sender})) err-already-enrolled)
        
        (if (> validated-price u0)
            (begin
                (try! (stx-transfer? instructor-payment tx-sender (get instructor course)))
                (try! (stx-transfer? platform-fee tx-sender contract-owner))
            )
            true
        )
        
        (map-set enrollments {course-id: course-id, student: tx-sender}
            {
                enrollment-id: new-enrollment-id,
                enrolled-at: block-height,
                completed: false,
                completion-date: none,
                grade: none,
                certified: false
            }
        )
        
        (map-set courses course-id
            (merge course {enrolled-count: (+ (get enrolled-count course) u1)})
        )
        
        (map-set student-profiles tx-sender
            (merge 
                (default-to 
                    {name: "", enrolled-courses: u0, completed-courses: u0, total-certifications: u0}
                    (map-get? student-profiles tx-sender)
                )
                {enrolled-courses: (+ (default-to u0 (get enrolled-courses (map-get? student-profiles tx-sender))) u1)}
            )
        )
        
        (var-set enrollment-nonce new-enrollment-id)
        (ok new-enrollment-id)
    )
)

(define-public (complete-course (course-id uint) (student principal) (grade uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (enrollment (unwrap! (map-get? enrollments {course-id: course-id, student: student}) err-not-enrolled))
            (validated-grade (if (<= grade u100) grade u0))
            (validated-student student)
        )
        (asserts! (is-eq (get instructor course) tx-sender) err-unauthorized)
        (asserts! (not (get completed enrollment)) err-already-completed)
        
        (map-set enrollments {course-id: course-id, student: validated-student}
            (merge enrollment {
                completed: true,
                completion-date: (some block-height),
                grade: (some validated-grade)
            })
        )
        
        (match (map-get? student-profiles validated-student)
            profile (map-set student-profiles validated-student
                (merge profile {completed-courses: (+ (get completed-courses profile) u1)}))
            (map-set student-profiles validated-student
                {name: "", enrolled-courses: u0, completed-courses: u1, total-certifications: u0})
        )
        
        (ok true)
    )
)

(define-public (issue-certificate (course-id uint) (student principal) (certificate-hash (buff 32)))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (enrollment (unwrap! (map-get? enrollments {course-id: course-id, student: student}) err-not-enrolled))
            (validated-student student)
            (validated-hash certificate-hash)
        )
        (asserts! (is-eq (get instructor course) tx-sender) err-unauthorized)
        (asserts! (get completed enrollment) err-unauthorized)
        (asserts! (not (get certified enrollment)) err-already-exists)
        (asserts! (> (len validated-hash) u0) err-invalid-input)
        
        (map-set certifications {course-id: course-id, student: validated-student}
            {
                issued-at: block-height,
                certificate-hash: validated-hash,
                grade: (default-to u0 (get grade enrollment))
            }
        )
        
        (map-set enrollments {course-id: course-id, student: validated-student}
            (merge enrollment {certified: true})
        )
        
        (match (map-get? student-profiles validated-student)
            profile (map-set student-profiles validated-student
                (merge profile {total-certifications: (+ (get total-certifications profile) u1)}))
            (map-set student-profiles validated-student
                {name: "", enrolled-courses: u0, completed-courses: u0, total-certifications: u1})
        )
        
        (ok true)
    )
)

;; Public Functions - Reviews
(define-public (submit-review (course-id uint) (rating uint) (comment (string-ascii 300)))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (enrollment (unwrap! (map-get? enrollments {course-id: course-id, student: tx-sender}) err-not-enrolled))
            (validated-comment (if (> (len comment) u0) comment "No comment"))
            (validated-course-id course-id)
        )
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-input)
        (asserts! (get completed enrollment) err-unauthorized)
        
        (map-set course-reviews {course-id: validated-course-id, student: tx-sender}
            {
                rating: rating,
                comment: validated-comment,
                timestamp: block-height
            }
        )
        (ok true)
    )
)

;; Public Functions - Profile Management
(define-public (update-instructor-profile (name (string-ascii 50)) (bio (string-ascii 200)))
    (begin
        (asserts! (> (len name) u0) err-invalid-input)
        (ok (map-set instructor-profiles tx-sender
            (merge 
                (default-to 
                    {name: "", bio: "", total-courses: u0, total-students: u0, rating: u0, verified: false}
                    (map-get? instructor-profiles tx-sender)
                )
                {name: name, bio: bio}
            )
        ))
    )
)

(define-public (update-student-profile (name (string-ascii 50)))
    (begin
        (asserts! (> (len name) u0) err-invalid-input)
        (ok (map-set student-profiles tx-sender
            (merge 
                (default-to 
                    {name: "", enrolled-courses: u0, completed-courses: u0, total-certifications: u0}
                    (map-get? student-profiles tx-sender)
                )
                {name: name}
            )
        ))
    )
)

;; Admin Functions
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u20) err-invalid-input)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

(define-public (verify-instructor (instructor principal))
    (let
        (
            (profile (unwrap! (map-get? instructor-profiles instructor) err-not-found))
            (validated-instructor instructor)
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set instructor-profiles validated-instructor
            (merge profile {verified: true})))
    )
)

;; Read-only Functions
(define-read-only (get-course (course-id uint))
    (ok (map-get? courses course-id))
)

(define-read-only (get-enrollment (course-id uint) (student principal))
    (ok (map-get? enrollments {course-id: course-id, student: student}))
)

(define-read-only (get-instructor-profile (instructor principal))
    (ok (map-get? instructor-profiles instructor))
)

(define-read-only (get-student-profile (student principal))
    (ok (map-get? student-profiles student))
)

(define-read-only (get-review (course-id uint) (student principal))
    (ok (map-get? course-reviews {course-id: course-id, student: student}))
)

(define-read-only (get-certificate (course-id uint) (student principal))
    (ok (map-get? certifications {course-id: course-id, student: student}))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

(define-read-only (get-course-count)
    (ok (var-get course-nonce))
)