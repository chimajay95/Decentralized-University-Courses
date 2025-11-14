# Decentralized University Courses Smart Contract

A comprehensive Clarity smart contract for managing online university courses, enrollments, certifications, and reviews on the Stacks blockchain.

## Overview

This smart contract enables a fully decentralized e-learning platform where instructors can create courses, students can enroll and pay tuition, and verifiable certificates are issued upon course completion.

## Features

### For Instructors
- **Create Courses**: Set up courses with title, description, price, duration, and student capacity
- **Manage Courses**: Update course details and toggle active/inactive status
- **Grade Students**: Mark courses as completed and assign grades (0-100)
- **Issue Certificates**: Generate blockchain-verified certificates with unique hashes
- **Build Profile**: Maintain instructor profile with bio and verification status

### For Students
- **Browse & Enroll**: Enroll in active courses with automatic STX payment processing
- **Track Progress**: Monitor enrolled and completed courses
- **Receive Certifications**: Get permanent, verifiable certificates stored on-chain
- **Submit Reviews**: Rate courses (1-5 stars) and leave feedback after completion
- **Build Profile**: Track learning journey with course and certification counts

### Platform Features
- **Automatic Fee Distribution**: 5% platform fee (adjustable by admin), remainder to instructor
- **Enrollment Management**: Prevents double enrollment and enforces capacity limits
- **Verification System**: Admin can verify trusted instructors
- **Transparent Records**: All courses, enrollments, and certificates publicly verifiable

## Contract Structure

### Data Maps
- `courses` - Course information and metadata
- `enrollments` - Student enrollment records with completion status
- `instructor-profiles` - Instructor details and statistics
- `student-profiles` - Student learning records
- `course-reviews` - Course ratings and comments
- `certifications` - Immutable certificate records

### Key Constants
- `platform-fee-percentage` - Default 5%, max 20%
- Error codes (100-109) for comprehensive error handling

## Public Functions

### Course Management
```clarity
(create-course title description price duration-weeks max-students)
(update-course course-id title description price is-active)
(toggle-course-status course-id)
```

### Enrollment & Completion
```clarity
(enroll-in-course course-id)
(complete-course course-id student grade)
(issue-certificate course-id student certificate-hash)
```

### Reviews & Profiles
```clarity
(submit-review course-id rating comment)
(update-instructor-profile name bio)
(update-student-profile name)
```

### Admin Functions
```clarity
(set-platform-fee new-fee)
(verify-instructor instructor)
```

### Read-Only Functions
```clarity
(get-course course-id)
(get-enrollment course-id student)
(get-instructor-profile instructor)
(get-student-profile student)
(get-review course-id student)
(get-certificate course-id student)
(get-platform-fee)
(get-course-count)
```

## Usage Examples

### Creating a Course
```clarity
(contract-call? .university-courses create-course 
  "Blockchain Development 101"
  "Learn Clarity smart contract development"
  u1000000 ;; 1 STX in micro-STX
  u12 ;; 12 weeks
  u50) ;; max 50 students
```

### Enrolling in a Course
```clarity
(contract-call? .university-courses enroll-in-course u1)
;; Automatically transfers payment to instructor and platform
```

### Completing a Course
```clarity
(contract-call? .university-courses complete-course 
  u1 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u85) ;; 85% grade
```

### Issuing a Certificate
```clarity
(contract-call? .university-courses issue-certificate 
  u1 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  0x1234567890abcdef...) ;; Certificate hash
```

## Security Features

### Input Validation
- Course prices capped at 1 trillion micro-STX
- Grades limited to 0-100 range
- Max students capped at 10,000 per course
- Rating restricted to 1-5 stars
- All string inputs validated for non-empty content

### Access Control
- Only course instructors can complete courses and issue certificates
- Only contract owner can adjust platform fees and verify instructors
- Only enrolled students who completed courses can submit reviews

### Data Integrity
- Prevents double enrollment in same course
- Prevents completing already completed courses
- Prevents issuing duplicate certificates
- Enrollment capacity enforcement
- Course status validation before enrollment

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | `err-owner-only` | Function restricted to contract owner |
| 101 | `err-not-found` | Resource not found |
| 102 | `err-unauthorized` | Caller lacks permission |
| 103 | `err-already-exists` | Resource already exists |
| 104 | `err-invalid-input` | Invalid input parameters |
| 105 | `err-insufficient-funds` | Insufficient STX balance |
| 106 | `err-already-enrolled` | Already enrolled in course |
| 107 | `err-not-enrolled` | Not enrolled in course |
| 108 | `err-course-inactive` | Course is not active |
| 109 | `err-already-completed` | Course already completed |

## Payment Flow

1. Student calls `enroll-in-course` with course ID
2. Contract validates course status and availability
3. Platform fee calculated (default 5% of price)
4. `(price - platform_fee)` transferred to instructor
5. `platform_fee` transferred to contract owner
6. Enrollment recorded on-chain

## Best Practices

### For Instructors
- Keep course descriptions clear and detailed
- Set realistic student capacity limits
- Grade students promptly after completion
- Issue certificates with unique, verifiable hashes

### For Students
- Verify course details before enrollment
- Ensure sufficient STX balance for enrollment
- Complete courses before submitting reviews
- Keep certificate hashes for verification

### For Platform Admins
- Keep platform fees reasonable (≤20%)
- Verify instructors with proven track records
- Monitor course quality through reviews

## Technical Details

- **Language**: Clarity 2.0
- **Blockchain**: Stacks
- **Lines of Code**: 296
- **Compilation Status**: ✅ Zero errors, zero warnings
- **Testing**: Ready for deployment

## Future Enhancements

Potential additions for future versions:
- Multi-token payment support (SIP-010 tokens)
- Refund mechanisms for course cancellations
- Course prerequisites and pathways
- Instructor rating aggregation
- NFT-based certificates
- Batch enrollment discounts
- Escrow for dispute resolution

