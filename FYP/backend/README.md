# HMS Backend API

Hostel Management System Backend API built with Node.js, Express, and MongoDB.

## Features

- **User Management**: Admin, Student, and Staff authentication and management
- **Hostel Management**: Create, read, update, and delete hostels
- **Room Management**: Room allocation and occupancy tracking
- **Complaint System**: Student complaint tracking and resolution
- **Payment Management**: Fee payment tracking and reporting
- **Attendance System**: Student attendance monitoring
- **Admin Dashboard**: Statistics and overview data

## Prerequisites

- Node.js (v14 or higher)
- MongoDB (running on localhost:27017)
- npm or yarn

## Installation

1. Clone the repository
2. Navigate to the backend directory:
   ```bash
   cd backend
   ```

3. Install dependencies:
   ```bash
   npm install
   ```

4. Create a `.env` file (already created) with the following variables:
   ```
   PORT=3000
   NODE_ENV=development
   MONGODB_URI=mongodb://localhost:27017/hostel_db
   JWT_SECRET=your_jwt_secret_key_here_change_in_production
   JWT_EXPIRE=7d
   FRONTEND_URL=http://localhost:3000
   ```

## Running the Server

### Development Mode
```bash
npm run dev
```

### Production Mode
```bash
npm start
```

The server will start on `http://localhost:3000`

## API Endpoints

### Health Check
- `GET /api/health` - Check if server is running

### Users
- `POST /api/users/login` - User login
- `GET /api/users` - Get all users
- `POST /api/users` - Create new user
- `GET /api/users/:uid` - Get user by ID
- `PUT /api/users/:uid` - Update user
- `DELETE /api/users/:uid` - Delete user
- `GET /api/users/role/:role` - Get users by role
- `POST /api/users/batch` - Get users by IDs (batch)

### Hostels
- `GET /api/hostels` - Get all hostels
- `POST /api/hostels` - Create new hostel
- `GET /api/hostels/:id` - Get hostel by ID
- `PUT /api/hostels/:id` - Update hostel
- `DELETE /api/hostels/:id` - Delete hostel

### Rooms
- `GET /api/rooms` - Get all rooms
- `POST /api/rooms` - Create new room
- `GET /api/rooms/:id` - Get room by ID
- `PUT /api/rooms/:id` - Update room
- `DELETE /api/rooms/:id` - Delete room
- `GET /api/rooms/hostel/:hostelId` - Get rooms by hostel ID
- `PUT /api/rooms/:id/occupants` - Update room occupants
- `GET /api/rooms/student/:studentId` - Get student's room

### Complaints
- `GET /api/complaints` - Get all complaints
- `POST /api/complaints` - Create new complaint
- `GET /api/complaints/:id` - Get complaint by ID
- `PUT /api/complaints/:id` - Update complaint
- `DELETE /api/complaints/:id` - Delete complaint
- `GET /api/complaints/student/:studentId` - Get complaints by student
- `GET /api/complaints/status/:status` - Get complaints by status

### Payments
- `GET /api/payments` - Get all payments
- `POST /api/payments` - Create new payment
- `GET /api/payments/:id` - Get payment by ID
- `PUT /api/payments/:id` - Update payment
- `DELETE /api/payments/:id` - Delete payment
- `GET /api/payments/student/:studentId` - Get payments by student
- `GET /api/payments/status/:status` - Get payments by status
- `GET /api/payments/month/:month/year/:year` - Get payments by month/year

### Attendance
- `GET /api/attendance` - Get all attendance records
- `POST /api/attendance` - Create new attendance record
- `GET /api/attendance/:id` - Get attendance by ID
- `PUT /api/attendance/:id` - Update attendance
- `DELETE /api/attendance/:id` - Delete attendance
- `GET /api/attendance/student/:studentId` - Get attendance by student
- `GET /api/attendance/date/:date` - Get attendance by date

### Admin
- `GET /api/admin/stats` - Get admin statistics
- `GET /api/admin/overview` - Get overview statistics

## Database Schema

### Users
- uid (String, unique)
- email (String, unique)
- password (String)
- name (String)
- role (String: admin, student, staff)
- Additional profile fields...

### Hostels
- id (String, unique)
- name (String)
- address (String)
- totalRooms (Number)
- warden (String)
- contact (String)

### Rooms
- id (String, unique)
- hostelId (String)
- roomNumber (String)
- capacity (Number)
- occupantIds (Array of Strings)
- floor (Number)
- type (String)

### Complaints
- id (String, unique)
- studentId (String)
- subject (String)
- description (String)
- status (String: pending, in-progress, resolved, rejected)
- timestamp (Date)

### Payments
- id (String, unique)
- studentId (String)
- amount (Number)
- type (String: rent, mess, electricity, water, other)
- month (String)
- year (Number)
- status (String: pending, paid, overdue)
- date (Date)

### Attendance
- id (String, unique)
- studentId (String)
- date (String)
- status (String: present, absent, late)
- checkInTime (Date)
- checkOutTime (Date)

## Security Features

- Helmet for security headers
- Rate limiting to prevent abuse
- CORS configuration
- Input validation
- Error handling

## Testing

```bash
npm test
```

## License

MIT
