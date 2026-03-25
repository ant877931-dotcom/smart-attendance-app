# Smart Attendance API Documentation

## Overview
This document describes the API endpoints available in the Smart Attendance system.

**Base URL:** `https://your-project.supabase.co`

**Authentication:** Bearer token (JWT)

---

## Authentication

### Login
```
POST /auth/v1/token?grant_type=password
```

**Request:**
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

### Register
```
POST /auth/v1/signup
```

**Request:**
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

---

## User Profiles

### Get Current User Profile
```
GET /rest/v1/user_profiles?id=eq.{user_id}
```

### Update User Profile
```
PATCH /rest/v1/user_profiles?id=eq.{user_id}
```

**Request:**
```json
{
  "name": "John Doe",
  "phone": "+62812345678",
  "address": "Jakarta"
}
```

---

## Attendance

### Get Attendance History
```
GET /rest/v1/attendance?user_id=eq.{user_id}&order=check_in_time.desc
```

### Check In
```
POST /rest/v1/attendance
```

**Request:**
```json
{
  "user_id": "uuid",
  "check_in_time": "2024-01-15T08:00:00Z",
  "activity_id": "uuid",
  "status": "hadir",
  "latitude": -6.2088,
  "longitude": 106.8456
}
```

### Check Out
```
PATCH /rest/v1/attendance?id=eq.{attendance_id}
```

**Request:**
```json
{
  "check_out_time": "2024-01-15T17:00:00Z"
}
```

---

## Activities

### Get All Activities
```
GET /rest/v1/activities?is_active=eq.true&order=date.desc
```

### Create Activity (Admin)
```
POST /rest/v1/activities
```

**Request:**
```json
{
  "name": "Pengajian Umum",
  "description": "Pengajian rutin mingguan",
  "date": "2024-01-20",
  "start_time": "19:00:00",
  "end_time": "21:00:00",
  "is_active": true
}
```

---

## Groups

### Get User Groups
```
GET /rest/v1/groups?user_profiles.user_id=eq.{user_id}
```

### Create Group (Admin)
```
POST /rest/v1/groups
```

**Request:**
```json
{
  "group_name": "Kelompok A",
  "organization_id": "uuid"
}
```

---

## Leave Requests

### Get Leave Requests
```
GET /rest/v1/leave_requests?user_id=eq.{user_id}&order=created_at.desc
```

### Create Leave Request
```
POST /rest/v1/leave_requests
```

**Request:**
```json
{
  "user_id": "uuid",
  "start_date": "2024-01-20",
  "end_date": "2024-01-22",
  "reason": "Sakit",
  "status": "pending"
}
```

---

## Notifications

### Get Notifications
```
GET /rest/v1/notifications?user_id=eq.{user_id}&order=created_at.desc&limit=20
```

### Mark as Read
```
PATCH /rest/v1/notifications?id=eq.{notification_id}
```

**Request:**
```json
{
  "is_read": true
}
```

---

## Organizations (Multi-company)

### Get Organizations
```
GET /rest/v1/organizations?is_active=eq.true
```

### Create Organization (Super Admin)
```
POST /rest/v1/organizations
```

**Request:**
```json
{
  "name": "Masjid Al-Hidayah",
  "description": "Organisasi Masjid",
  "address": "Jakarta",
  "phone": "+62812345678"
}
```

---

## Error Responses

**400 Bad Request**
```json
{
  "error": "Invalid input data"
}
```

**401 Unauthorized**
```json
{
  "error": "Invalid or expired token"
}
```

**403 Forbidden**
```json
{
  "error": "You don't have permission"
}
```

**404 Not Found**
```json
{
  "error": "Resource not found"
}
```

---

## Rate Limits
- 100 requests per minute per IP
- 1000 requests per hour per user

---

## Support
For questions, contact: support@smartattendance.id
