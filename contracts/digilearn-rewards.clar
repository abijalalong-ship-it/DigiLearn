;; DigiLearn - Digital Literacy Reward Network
;; A blockchain-based platform to incentivize technology skills learning

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-enrolled (err u106))
(define-constant err-not-enrolled (err u107))
(define-constant err-already-completed (err u108))
(define-constant err-course-full (err u109))
(define-constant err-invalid-rating (err u110))

;; Course difficulty levels
(define-constant level-beginner u1)
(define-constant level-intermediate u2)
(define-constant level-advanced u3)
(define-constant level-expert u4)

;; Reward multipliers based on difficulty
(define-constant reward-beginner u100)
(define-constant reward-intermediate u250)
(define-constant reward-advanced u500)
(define-constant reward-expert u1000)

;; Maximum values
(define-constant max-course-capacity u1000)
(define-constant max-courses-per-user u50)
(define-constant max-rating u5)

;; Data Variables
(define-data-var total-reward-pool uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-courses uint u0)
(define-data-var total-students uint u0)
(define-data-var total-educators uint u0)
(define-data-var platform-active bool true)

;; User profile structure
(define-map users
  principal
  {
    username: (string-ascii 50),
    is-educator: bool,
    reputation-score: uint,
    total-courses-completed: uint,
    total-courses-created: uint,
    total-rewards-earned: uint,
    registration-block: uint,
    active: bool
  }
)

;; Course structure
(define-map courses
  uint
  {
    course-id: uint,
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    difficulty-level: uint,
    reward-points: uint,
    max-students: uint,
    current-students: uint,
    total-completions: uint,
    average-rating: uint,
    total-ratings: uint,
    created-at: uint,
    active: bool
  }
)

;; Enrollment tracking
(define-map enrollments
  { student: principal, course-id: uint }
  {
    enrolled-at: uint,
    progress-percentage: uint,
    completed: bool,
    completion-block: uint,
    final-score: uint
  }
)

;; Certificate issuance
(define-map certificates
  { student: principal, course-id: uint }
  {
    certificate-id: uint,
    issued-at: uint,
    issuer: principal,
    verified: bool
  }
)

;; Course ratings
(define-map course-ratings
  { student: principal, course-id: uint }
  {
    rating: uint,
    review: (string-ascii 300),
    rated-at: uint
  }
)

;; Student skill tracking
(define-map student-skills
  { student: principal, skill-name: (string-ascii 50) }
  {
    proficiency-level: uint,
    courses-completed: uint,
    last-updated: uint
  }
)

;; Public Functions

;; Initialize reward pool (owner only)
(define-public (initialize-reward-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-input)
    (var-set total-reward-pool (+ (var-get total-reward-pool) amount))
    (ok amount)
  )
)

;; Register as a student
(define-public (register-student (username (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? users caller)) err-already-exists)
    (asserts! (> (len username) u0) err-invalid-input)
    (map-set users caller
      {
        username: username,
        is-educator: false,
        reputation-score: u0,
        total-courses-completed: u0,
        total-courses-created: u0,
        total-rewards-earned: u0,
        registration-block: stacks-block-height,
        active: true
      }
    )
    (var-set total-students (+ (var-get total-students) u1))
    (ok true)
  )
)

;; Register as an educator
(define-public (register-educator (username (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? users caller)) err-already-exists)
    (asserts! (> (len username) u0) err-invalid-input)
    (map-set users caller
      {
        username: username,
        is-educator: true,
        reputation-score: u0,
        total-courses-completed: u0,
        total-courses-created: u0,
        total-rewards-earned: u0,
        registration-block: stacks-block-height,
        active: true
      }
    )
    (var-set total-educators (+ (var-get total-educators) u1))
    (ok true)
  )
)

;; Create a new course (educators only)
(define-public (create-course 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (difficulty-level uint)
  (max-students uint)
)
  (let
    (
      (caller tx-sender)
      (user (unwrap! (map-get? users caller) err-not-found))
      (new-course-id (+ (var-get total-courses) u1))
      (reward-amount (calculate-reward-by-level difficulty-level))
    )
    (asserts! (get is-educator user) err-unauthorized)
    (asserts! (get active user) err-unauthorized)
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (and (>= difficulty-level level-beginner) (<= difficulty-level level-expert)) err-invalid-input)
    (asserts! (and (> max-students u0) (<= max-students max-course-capacity)) err-invalid-input)
    
    (map-set courses new-course-id
      {
        course-id: new-course-id,
        creator: caller,
        title: title,
        description: description,
        difficulty-level: difficulty-level,
        reward-points: reward-amount,
        max-students: max-students,
        current-students: u0,
        total-completions: u0,
        average-rating: u0,
        total-ratings: u0,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set users caller
      (merge user { total-courses-created: (+ (get total-courses-created user) u1) })
    )
    
    (var-set total-courses new-course-id)
    (ok new-course-id)
  )
)

;; Enroll in a course
(define-public (enroll-in-course (course-id uint))
  (let
    (
      (caller tx-sender)
      (user (unwrap! (map-get? users caller) err-not-found))
      (course (unwrap! (map-get? courses course-id) err-not-found))
      (enrollment-key { student: caller, course-id: course-id })
    )
    (asserts! (get active user) err-unauthorized)
    (asserts! (get active course) err-not-found)
    (asserts! (is-none (map-get? enrollments enrollment-key)) err-already-enrolled)
    (asserts! (< (get current-students course) (get max-students course)) err-course-full)
    
    (map-set enrollments enrollment-key
      {
        enrolled-at: stacks-block-height,
        progress-percentage: u0,
        completed: false,
        completion-block: u0,
        final-score: u0
      }
    )
    
    (map-set courses course-id
      (merge course { current-students: (+ (get current-students course) u1) })
    )
    
    (ok true)
  )
)

;; Update course progress
(define-public (update-progress (course-id uint) (progress uint))
  (let
    (
      (caller tx-sender)
      (enrollment-key { student: caller, course-id: course-id })
      (enrollment (unwrap! (map-get? enrollments enrollment-key) err-not-enrolled))
    )
    (asserts! (not (get completed enrollment)) err-already-completed)
    (asserts! (<= progress u100) err-invalid-input)
    
    (map-set enrollments enrollment-key
      (merge enrollment { progress-percentage: progress })
    )
    
    (ok true)
  )
)

;; Complete a course and claim rewards
(define-public (complete-course (course-id uint) (final-score uint))
  (let
    (
      (caller tx-sender)
      (user (unwrap! (map-get? users caller) err-not-found))
      (course (unwrap! (map-get? courses course-id) err-not-found))
      (enrollment-key { student: caller, course-id: course-id })
      (enrollment (unwrap! (map-get? enrollments enrollment-key) err-not-enrolled))
      (reward-amount (get reward-points course))
      (certificate-id (+ (* course-id u1000) (get total-completions course)))
    )
    (asserts! (not (get completed enrollment)) err-already-completed)
    (asserts! (<= final-score u100) err-invalid-input)
    (asserts! (>= (var-get total-reward-pool) reward-amount) err-insufficient-funds)
    
    ;; Update enrollment
    (map-set enrollments enrollment-key
      (merge enrollment 
        { 
          completed: true,
          completion-block: stacks-block-height,
          final-score: final-score,
          progress-percentage: u100
        }
      )
    )
    
    ;; Issue certificate
    (map-set certificates enrollment-key
      {
        certificate-id: certificate-id,
        issued-at: stacks-block-height,
        issuer: (get creator course),
        verified: true
      }
    )
    
    ;; Update user stats
    (map-set users caller
      (merge user 
        { 
          total-courses-completed: (+ (get total-courses-completed user) u1),
          total-rewards-earned: (+ (get total-rewards-earned user) reward-amount),
          reputation-score: (+ (get reputation-score user) (/ reward-amount u10))
        }
      )
    )
    
    ;; Update course stats
    (map-set courses course-id
      (merge course { total-completions: (+ (get total-completions course) u1) })
    )
    
    ;; Distribute rewards
    (var-set total-reward-pool (- (var-get total-reward-pool) reward-amount))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
    
    (ok reward-amount)
  )
)

;; Rate a completed course
(define-public (rate-course (course-id uint) (rating uint) (review (string-ascii 300)))
  (let
    (
      (caller tx-sender)
      (course (unwrap! (map-get? courses course-id) err-not-found))
      (enrollment-key { student: caller, course-id: course-id })
      (enrollment (unwrap! (map-get? enrollments enrollment-key) err-not-enrolled))
      (rating-key { student: caller, course-id: course-id })
      (current-total-ratings (get total-ratings course))
      (current-average (get average-rating course))
      (new-total-ratings (+ current-total-ratings u1))
      (new-average (/ (+ (* current-average current-total-ratings) rating) new-total-ratings))
    )
    (asserts! (get completed enrollment) err-unauthorized)
    (asserts! (and (>= rating u1) (<= rating max-rating)) err-invalid-rating)
    (asserts! (is-none (map-get? course-ratings rating-key)) err-already-exists)
    
    (map-set course-ratings rating-key
      {
        rating: rating,
        review: review,
        rated-at: stacks-block-height
      }
    )
    
    (map-set courses course-id
      (merge course 
        { 
          average-rating: new-average,
          total-ratings: new-total-ratings
        }
      )
    )
    
    (ok true)
  )
)

;; Update skill proficiency after course completion
(define-public (update-skill (skill-name (string-ascii 50)) (course-id uint))
  (let
    (
      (caller tx-sender)
      (enrollment-key { student: caller, course-id: course-id })
      (enrollment (unwrap! (map-get? enrollments enrollment-key) err-not-enrolled))
      (skill-key { student: caller, skill-name: skill-name })
      (existing-skill (map-get? student-skills skill-key))
      (course (unwrap! (map-get? courses course-id) err-not-found))
    )
    (asserts! (get completed enrollment) err-unauthorized)
    
    (match existing-skill
      existing-data
        (map-set student-skills skill-key
          {
            proficiency-level: (+ (get proficiency-level existing-data) (get difficulty-level course)),
            courses-completed: (+ (get courses-completed existing-data) u1),
            last-updated: stacks-block-height
          }
        )
      (map-set student-skills skill-key
        {
          proficiency-level: (get difficulty-level course),
          courses-completed: u1,
          last-updated: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

;; Deactivate a course (creator only)
(define-public (deactivate-course (course-id uint))
  (let
    (
      (caller tx-sender)
      (course (unwrap! (map-get? courses course-id) err-not-found))
    )
    (asserts! (is-eq caller (get creator course)) err-unauthorized)
    (map-set courses course-id (merge course { active: false }))
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-user (user-principal principal))
  (ok (map-get? users user-principal))
)

(define-read-only (get-course (course-id uint))
  (ok (map-get? courses course-id))
)

(define-read-only (get-enrollment (student principal) (course-id uint))
  (ok (map-get? enrollments { student: student, course-id: course-id }))
)

(define-read-only (get-certificate (student principal) (course-id uint))
  (ok (map-get? certificates { student: student, course-id: course-id }))
)

(define-read-only (get-course-rating (student principal) (course-id uint))
  (ok (map-get? course-ratings { student: student, course-id: course-id }))
)

(define-read-only (get-student-skill (student principal) (skill-name (string-ascii 50)))
  (ok (map-get? student-skills { student: student, skill-name: skill-name }))
)

(define-read-only (get-total-reward-pool)
  (ok (var-get total-reward-pool))
)

(define-read-only (get-total-rewards-distributed)
  (ok (var-get total-rewards-distributed))
)

(define-read-only (get-total-courses)
  (ok (var-get total-courses))
)

(define-read-only (get-total-students)
  (ok (var-get total-students))
)

(define-read-only (get-total-educators)
  (ok (var-get total-educators))
)

(define-read-only (get-platform-status)
  (ok (var-get platform-active))
)

(define-read-only (is-user-registered (user-principal principal))
  (ok (is-some (map-get? users user-principal)))
)

(define-read-only (is-educator (user-principal principal))
  (match (map-get? users user-principal)
    user-data (ok (get is-educator user-data))
    (ok false)
  )
)

(define-read-only (is-enrolled (student principal) (course-id uint))
  (ok (is-some (map-get? enrollments { student: student, course-id: course-id })))
)

(define-read-only (has-completed-course (student principal) (course-id uint))
  (match (map-get? enrollments { student: student, course-id: course-id })
    enrollment-data (ok (get completed enrollment-data))
    (ok false)
  )
)

(define-read-only (get-user-reputation (user-principal principal))
  (match (map-get? users user-principal)
    user-data (ok (get reputation-score user-data))
    (ok u0)
  )
)

(define-read-only (get-course-completion-rate (course-id uint))
  (match (map-get? courses course-id)
    course-data
      (if (> (get current-students course-data) u0)
        (ok (/ (* (get total-completions course-data) u100) (get current-students course-data)))
        (ok u0)
      )
    (ok u0)
  )
)

;; Private helper functions

(define-private (calculate-reward-by-level (level uint))
  (if (is-eq level level-beginner)
    reward-beginner
    (if (is-eq level level-intermediate)
      reward-intermediate
      (if (is-eq level level-advanced)
        reward-advanced
        reward-expert
      )
    )
  )
)

;; title: digilearn-rewards
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

