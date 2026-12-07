


# 📚 BookLoop – Buy, Sell & Exchange Books

**BookLoop** is a book trading and reading community platform that allows users to buy, sell, and exchange books. It connects book lovers through an interactive platform where they can discover books, share reviews, and communicate with other readers.

## ✨ Features

- User Registration and Login
- JWT-Based Authentication
- Email OTP Verification
- Phone Verification
- Browse and Search Books
- Add and Sell Books
- Buy Requests
- Book Exchange Requests
- Favourite Books
- Book Ratings and Reviews
- Real-Time Messaging
- Real-Time Notifications
- Review Comments and Reactions
- Readers' Community
- AI-Powered Book Recommendations
- AI Chat Assistant
- AI-Based Book Image Search
- Sentiment Analysis Using Machine Learning
- Pagination and Search Filtering

## 🛠️ Technology Stack

| Category | Technologies |
|---|---|
| Frontend | Flutter, Dart |
| Backend | Node.js, Express.js |
| Database | MySQL |
| API | REST API, GraphQL |
| Real-Time Communication | Socket.IO |
| Authentication | JSON Web Token (JWT) |
| AI Integration | Google Gemini API |
| Machine Learning | TensorFlow Lite |
| Containerization | Docker |

## 📁 Project Structure

```text
BookLoop/
│
├── android/
├── assets/
│   └── ml/
├── backend/
├── docs/
│   └── BookLoop_ERD.png
├── ios/
├── lib/
├── linux/
├── macos/
├── test/
├── web/
├── windows/
│
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

## ⚙️ Installation & Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Node.js and npm
- MySQL
- Git
- Android Studio or VS Code
- Docker (if using Docker deployment)

### 1. Clone the Repository

```bash
git clone https://github.com/nushypie25/Bookloop.git
cd Bookloop
```

### 2. Backend Setup

```bash
cd backend
npm install
```

Configure the required environment variables in a `.env` file.

```env
DB_HOST=localhost
DB_USER=your_database_user
DB_PASSWORD=your_database_password
DB_NAME=bookloop_db

JWT_SECRET=your_jwt_secret

EMAIL_USER=your_email
EMAIL_PASS=your_email_app_password

GEMINI_API_KEY=your_gemini_api_key
```

Add other required environment variables for cloud storage if configured.

Start the REST API server:

```bash
node server.js
```

Start the GraphQL server in a separate terminal:

```bash
node graphqlServer.js
```

### 3. Flutter Setup

Return to the project root directory and install dependencies:

```bash
flutter pub get
```

Configure the API server URL in the application configuration file.

Run the application:

```bash
flutter run
```

## 🗄️ Database & Architecture

### Database ERD

The Entity Relationship Diagram illustrates the database entities, attributes, primary keys, foreign keys, and relationships used in the BookLoop system.

![BookLoop Database ERD](docs/Bookloop%20ERD.jpeg)
### Database

BookLoop uses MySQL as its relational database.

Main database tables:

- `users`
- `books`
- `buy_requests`
- `exchange_requests`
- `notifications`
- `review_posts`
- `review_comments`
- `review_reactions`
- `saved_reviews`
- `contact_messages`

### System Architecture

```text
       Flutter Application
                |
        REST API / GraphQL
                |
        Node.js + Express
                |
       -------------------
       |        |        |
     MySQL  Socket.IO  Gemini AI
       |        |        |
     Data    Real-Time  AI-Based
    Storage  Updates   Features
```

### Authentication

JWT-based authentication protects secured API endpoints and user-specific operations.

### Real-Time Communication

Socket.IO provides real-time messaging and notification functionality.

### AI Integration

Google Gemini API supports AI chat, book recommendations, and image-based book search.

TensorFlow Lite is used for sentiment analysis.

## 🔮 Future Improvements

- Enhanced AI recommendation accuracy
- Improved book discovery experience
- More community interaction features
- Further UI/UX improvements

## 👩‍💻 Project Information

**Project Name:** BookLoop  
**Project Category:** Book Trading and  Community platform  
  
**Repository:** https://github.com/nushypie25/Bookloop

---

**BookLoop – Connecting Readers, One Book at a Time.** 📚