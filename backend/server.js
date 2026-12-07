 require('dotenv').config();
 const { getAuth } = require('firebase-admin/auth');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const transporter = require('./mailer');
const path = require('path');
const fs = require('fs');
const multer = require('multer');
const { v2: cloudinary } = require('cloudinary');
 const express = require('express');
const { initializeApp, cert } = require('firebase-admin/app');
let serviceAccount;

if (process.env.FIREBASE_SERVICE_ACCOUNT_BASE64) {
    serviceAccount = JSON.parse(
        Buffer.from(
            process.env.FIREBASE_SERVICE_ACCOUNT_BASE64,
            'base64'
        ).toString('utf8')
    );
} else {
    serviceAccount = require('./serviceAccountKey.json.json');
}


const db = require('./db');
const http = require('http');
const { Server } = require('socket.io');
initializeApp({
    credential: cert(serviceAccount)
});


console.log('Firebase Admin connected successfully!');
const app = express();
// ================= CLOUDINARY CONFIGURATION =================

cloudinary.config({
    cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
    api_key: process.env.CLOUDINARY_API_KEY,
    api_secret: process.env.CLOUDINARY_API_SECRET,
    secure: true
});
// ================= CLOUDINARY UPLOAD FUNCTION =================

function uploadBufferToCloudinary(fileBuffer) {
    return new Promise((resolve, reject) => {
        const stream = cloudinary.uploader.upload_stream(
            {
                folder: 'bookloop/books',
                resource_type: 'image'
            },
            (error, result) => {
                if (error) {
                    return reject(error);
                }

                resolve(result);
            }
        );

        stream.end(fileBuffer);
    });
}
const server = http.createServer(app);

const io = new Server(server, {
    cors: {
        origin: '*',
        methods: ['GET', 'POST', 'PUT', 'DELETE']
    }
});
// ================= SOCKET JWT AUTHENTICATION =================

io.use((socket, next) => {
    console.log('Socket auth received:', socket.handshake.auth);
    console.log('Socket query received:', socket.handshake.query);
    const token = socket.handshake.auth.token;

    if (!token) {
        return next(new Error('Authentication token required.'));
    }

    jwt.verify(token, process.env.JWT_SECRET, (err, decoded) => {
        if (err) {
            return next(new Error('Invalid or expired token.'));
        }

        socket.userId = decoded.id;
        next();
    });
});


// তোমার আগের Socket.IO code (এটি পরিবর্তন করবে না)

io.on('connection', (socket) => {

    console.log('User connected:', socket.id);

    // Join user's personal room
    if (socket.userId) {
        socket.join(`user_${socket.userId}`);
        console.log('User joined room:', socket.userId);
    }

    // Review rooms
    socket.on('joinReview', (postId) => {
        socket.join(`review_${postId}`);
    });

    socket.on('leaveReview', (postId) => {
        socket.leave(`review_${postId}`);
    });

    socket.on('disconnect', () => {
        console.log('User disconnected:', socket.id);
    });

});

io.on('connection', (socket) => {

    console.log('User connected:', socket.id);
    // Join user's personal notification room
socket.join(`user_${socket.userId}`);

console.log('User joined notification room:', socket.userId);

    socket.on('joinReview', (postId) => {
        socket.join(`review_${postId}`);
    });

    socket.on('leaveReview', (postId) => {
        socket.leave(`review_${postId}`);
    });

    socket.on('disconnect', () => {
        console.log('User disconnected:', socket.id);
    });

});
app.use(express.json());
// Book image upload configuration

const uploadDir = path.join(__dirname, 'uploads');

if (!fs.existsSync(uploadDir)) {
    fs.mkdirSync(uploadDir, { recursive: true });
}

app.use('/uploads', express.static(uploadDir));

const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, uploadDir);
    },

    filename: (req, file, cb) => {
        const ext = path.extname(file.originalname).toLowerCase();

        cb(
            null,
            `${Date.now()}-${crypto.randomBytes(6).toString('hex')}${ext}`
        );
    }
});

const upload = multer({
storage: storage,


limits: {
    fileSize: 5 * 1024 * 1024
},

fileFilter: (req, file, cb) => {

    console.log('Image name:', file.originalname);
    console.log('Image MIME:', file.mimetype);

    const allowedExtensions = [
        '.jpg',
        '.jpeg',
        '.png',
        '.webp',
        '.jfif'
    ];

    const ext = path.extname(file.originalname).toLowerCase();

    const validExtension = allowedExtensions.includes(ext);

    const validMime =
        file.mimetype.startsWith('image/') ||
        file.mimetype === 'application/octet-stream';

    if (validExtension && validMime) {
        cb(null, true);
    } else {
        cb(new Error(
            'Please select a JPG, JPEG, PNG or WEBP image.'
        ));
    }
}


});

// ================= CLOUDINARY IMAGE UPLOAD =================

const cloudinaryUpload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: 5 * 1024 * 1024 },

    fileFilter: (req, file, cb) => {
        const allowedExtensions = [
            '.jpg', '.jpeg', '.png', '.webp', '.jfif'
        ];

        const ext = path.extname(file.originalname).toLowerCase();

        const validMime =
            file.mimetype.startsWith('image/') ||
            file.mimetype === 'application/octet-stream';

        if (allowedExtensions.includes(ext) && validMime) {
            cb(null, true);
        } else {
            cb(new Error('Please select a JPG, JPEG, PNG or WEBP image.'));
        }
    }
});
   
// Verify JWT token before allowing protected actions
function verifyToken(req, res, next) {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1];

    if (!token) {
        return res.status(401).json({
            message: 'Access token required.'
        });
    }

    jwt.verify(token, process.env.JWT_SECRET, (err, decoded) => {
        if (err) {
            return res.status(403).json({
                message: 'Invalid or expired token.'
            });
        }

        req.user = decoded;
        next();
    });
}
// ================= NOTIFICATION HELPER =================

function createNotification(
    userId,
    actorId,
    type,
    title,
    message,
    relatedId = null
) {
    // Do not notify a user about their own action
    if (Number(userId) === Number(actorId)) {
        return;
    }

    const sql = `
        INSERT INTO notifications
        (user_id, actor_id, type, title, message, related_id)
        VALUES (?, ?, ?, ?, ?, ?)
    `;

    db.query(
        sql,
        [userId, actorId, type, title, message, relatedId],
        (err, result) => {
            if (err) {
                console.error('Notification creation error:', err);
                return;
            }

            console.log(
                'Notification created:',
                result.insertId
            );
            // Send notification instantly to the receiver
io.to(`user_${userId}`).emit('newNotification', {
    id: result.insertId,
    user_id: userId,
    actor_id: actorId,
    type: type,
    title: title,
    message: message,
    related_id: relatedId,
    is_read: 0,
    created_at: new Date()
});
        }
    );
}
// ================= GET NOTIFICATIONS API =================

app.get('/api/notifications', verifyToken, (req, res) => {

    const userId = req.user.id;

    const sql = `
        SELECT
            n.id,
            n.user_id,
            n.actor_id,
            u.name AS actor_name,
            u.username AS actor_username,
            n.type,
            n.title,
            n.message,
            n.related_id,
            n.is_read,
            n.created_at

        FROM notifications n

        LEFT JOIN users u ON n.actor_id = u.id

        WHERE n.user_id = ?

        ORDER BY n.created_at DESC
    `;

    db.query(sql, [userId], (err, results) => {

        if (err) {
            console.error('Fetch notifications error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not load notifications.'
            });
        }

        res.json({
            success: true,
            notifications: results
        });

    });

});
// ================= UNREAD NOTIFICATION COUNT API =================

app.get('/api/notifications/unread-count', verifyToken, (req, res) => {

    const userId = req.user.id;

    const sql = `
        SELECT COUNT(*) AS unread_count
        FROM notifications
        WHERE user_id = ? AND is_read = 0
    `;

    db.query(sql, [userId], (err, results) => {

        if (err) {
            console.error('Unread count error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not load unread count.'
            });
        }

        res.json({
            success: true,
            unread_count: results[0].unread_count
        });

    });

});
// ================= MARK NOTIFICATION AS READ =================

app.put('/api/notifications/:id/read', verifyToken, (req, res) => {

    const userId = req.user.id;
    const notificationId = req.params.id;

    const sql = `
        UPDATE notifications
        SET is_read = 1
        WHERE id = ? AND user_id = ?
    `;

    db.query(sql, [notificationId, userId], (err, result) => {

        if (err) {
            console.error('Mark notification read error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not update notification.'
            });
        }

        if (result.affectedRows === 0) {
            return res.status(404).json({
                success: false,
                message: 'Notification not found.'
            });
        }

        res.json({
            success: true,
            message: 'Notification marked as read.'
        });

    });

});
// ================= MARK ALL NOTIFICATIONS AS READ =================

app.put('/api/notifications/read-all', verifyToken, (req, res) => {

    const userId = req.user.id;

    const sql = `
        UPDATE notifications
        SET is_read = 1
        WHERE user_id = ? AND is_read = 0
    `;

    db.query(sql, [userId], (err) => {

        if (err) {
            console.error('Mark all read error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not update notifications.'
            });
        }

        res.json({
            success: true,
            message: 'All notifications marked as read.'
        });

    });

});
// ================= DELETE NOTIFICATION API =================

app.delete('/api/notifications/:id', verifyToken, (req, res) => {

    const userId = req.user.id;
    const notificationId = req.params.id;

    const sql = `
        DELETE FROM notifications
        WHERE id = ? AND user_id = ?
    `;

    db.query(sql, [notificationId, userId], (err, result) => {

        if (err) {
            console.error('Delete notification error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not delete notification.'
            });
        }

        if (result.affectedRows === 0) {
            return res.status(404).json({
                success: false,
                message: 'Notification not found.'
            });
        }

        res.json({
            success: true,
            message: 'Notification deleted successfully.'
        });

    });

});
app.get('/', (req, res) => {
res.send('BookLoop Backend is Running!');
});

app.get('/api/books', (req, res) => {
const page = Math.max(1, parseInt(req.query.page) || 1);
const limit = Math.max(1, parseInt(req.query.limit) || 5);
const offset = (page - 1) * limit;


const search = (req.query.search || '').trim();

let whereClause = '';
let queryParams = [];

// Search by title, author, or category
if (search) {
    whereClause = `
        WHERE title LIKE ?
        OR author LIKE ?
        OR category LIKE ?
    `;

    const searchValue = `%${search}%`;
    queryParams = [searchValue, searchValue, searchValue];
}

// Count all matching books before pagination
const countSql = `
    SELECT COUNT(*) AS total
    FROM books
    ${whereClause}
`;

db.query(countSql, queryParams, (err, countResults) => {
    if (err) {
        console.log(err);
        return res.status(500).json({
            message: 'Database error'
        });
    }

    const totalBooks = countResults[0].total;
    const totalPages = Math.ceil(totalBooks / limit);

    // Fetch the requested page of matching books
    const sql = `
        SELECT *
        FROM books
        ${whereClause}
        LIMIT ? OFFSET ?
    `;

    const values = [...queryParams, limit, offset];

    db.query(sql, values, (err, results) => {
        if (err) {
            console.log(err);
            return res.status(500).json({
                message: 'Database error'
            });
        }

        res.json({
            page: page,
            limit: limit,
            search: search,
            totalBooks: totalBooks,
            totalPages: totalPages,
            books: results
        });
    });
});


});

// ============ AI IMAGE BOOK SEARCH API ============

app.post('/api/ai-image-search', upload.single('image'), async (req, res) => {

    if (!req.file) {
        return res.status(400).json({
            success: false,
            message: 'Please upload a book image.'
        });
    }

    try {

        const { GoogleGenAI } = await import('@google/genai');

        const ai = new GoogleGenAI({
            apiKey: process.env.GEMINI_API_KEY
        });

        const imageBase64 = fs.readFileSync(req.file.path).toString('base64');

        const response = await ai.models.generateContent({
            model: 'gemini-3.5-flash-lite',
            contents: [{
                role: 'user',
                parts: [
                    {
                        text: `Identify the book in this image.
Return ONLY JSON in this format:
{"title":"book title","author":"author name"}
If the image is not a book, return:
{"title":"","author":""}`
                    },
                    {
                        inlineData: {
    mimeType: req.file.mimetype.startsWith('image/')
        ? req.file.mimetype
        : req.file.originalname.toLowerCase().endsWith('.png')
            ? 'image/png'
            : req.file.originalname.toLowerCase().endsWith('.webp')
                ? 'image/webp'
                : 'image/jpeg',
    data: imageBase64
}
                    }
                ]
            }]
        });

        const resultText = response.text
            .replace(/```json|```/g, '')
            .trim();

        const bookInfo = JSON.parse(resultText);

        const title = (bookInfo.title || '').trim();
        const author = (bookInfo.author || '').trim();

        if (!title && !author) {
            return res.status(422).json({
                success: false,
                message: 'Could not identify the book.'
            });
        }

        let conditions = [];
        let values = [];

        if (title) {
            conditions.push('title LIKE ?');
            values.push(`%${title}%`);
        }

        if (author) {
            conditions.push('author LIKE ?');
            values.push(`%${author}%`);
        }

        const sql = `
            SELECT id, title, author, category,
                   price, description, image_url
            FROM books
            WHERE ${conditions.join(' OR ')}
            LIMIT 10
        `;

        db.query(sql, values, (err, books) => {

            if (err) {
                console.error(err);

                return res.status(500).json({
                    success: false,
                    message: 'Database search failed.'
                });
            }

            res.json({
                success: true,
                detected_book: bookInfo,
                books: books
            });

        });

    } catch (error) {

        console.error('AI Image Search Error:', error);

        res.status(500).json({
            success: false,
            message: 'Image search failed.'
        });

    } finally {

        fs.unlink(req.file.path, () => {});

    }

});
// ---------------- AI BOOK RECOMMENDATION API ----------------

app.post('/api/ai-recommendations', async (req, res) => {

    const preference = (req.body.preference || '').trim();

    if (preference.length > 200) {
        return res.status(400).json({
            success: false,
            message: 'Preference must be within 200 characters.'
        });
    }

    try {

        // Fetch books from BookLoop database
        db.query(
            `SELECT title, author, category, description, price
             FROM books
             LIMIT 50`,
            async (err, books) => {

                if (err) {
                    console.error('Book database error:', err);

                    return res.status(500).json({
                        success: false,
                        message: 'Could not fetch books.'
                    });
                }

                if (books.length === 0) {
                    return res.status(404).json({
                        success: false,
                        message: 'No books available for recommendation.'
                    });
                }

                try {

                    const { GoogleGenAI } = await import('@google/genai');

                    const ai = new GoogleGenAI({
                        apiKey: process.env.GEMINI_API_KEY
                    });

                    const prompt = `
You are BookLoop's AI Book Recommendation Assistant.

The user is interested in: ${preference || 'General book recommendations'}

Available books in the BookLoop database:
${JSON.stringify(books)}

Recommend up to 5 suitable books from the available list.

IMPORTANT:
1. Only recommend books from the provided database.
2. Never invent book titles or authors.
3. Explain briefly why each book matches the user's interest.
4. Use simple, friendly language.
5. If possible, mention the price.

`;

                    const response = await ai.models.generateContent({
                        model: 'gemini-3.5-flash-lite',
                        contents: prompt
                    });

                    res.json({
                        success: true,
                        recommendations: response.text
                    });

                } catch (error) {

                    console.error('Gemini API Error:', error.message);

                    res.status(500).json({
                        success: false,
                        message: 'AI recommendation failed.'
                    });

                }

            }
        );

    } catch (error) {

        console.error(error);

        res.status(500).json({
            success: false,
            message: 'Something went wrong.'
        });

    }

});
// ---------------- BOOKLOOP AI CHAT API ----------------

app.post('/api/ai-chat', async (req, res) => {
    const message = (req.body.message || '').trim();
    const history = Array.isArray(req.body.history)
        ? req.body.history
        : [];

    if (!message) {
        return res.status(400).json({
            success: false,
            message: 'Please enter a message.'
        });
    }

    if (message.length > 4000) {
        return res.status(400).json({
            success: false,
            message: 'Message is too long.'
        });
    }

    try {
        const { GoogleGenAI } = await import('@google/genai');

        const ai = new GoogleGenAI({
            apiKey: process.env.GEMINI_API_KEY
        });

        // Keep only the latest 20 valid messages
        const validHistory = history
            .filter(item =>
                (item.role === 'user' || item.role === 'model') &&
                typeof item.text === 'string'
            )
            .slice(-20)
            .map(item => ({
                role: item.role,
                parts: [{ text: item.text.slice(0, 4000) }]
            }));

        const contents = [
            ...validHistory,
            {
                role: 'user',
                parts: [{ text: message }]
            }
        ];

        const response = await ai.models.generateContent({
            model: 'gemini-3.5-flash-lite',
            contents: contents,
            config: {
                systemInstruction: `
You are BookLoop AI, a friendly and helpful AI assistant.

You can answer questions about any topic, including:
education, programming, science, technology, English,
general knowledge, writing, translation and books.

Guidelines:
1. Give clear and helpful answers.
2. Use simple language.
3. Remember the conversation context.
4. Answer in the language the user uses.
5. Be friendly and respectful.
6. Do not pretend to know something you do not know.
`
            }
        });

        res.json({
            success: true,
            reply: response.text
        });

    } catch (error) {
        console.error('BookLoop AI Chat Error:', error.message);

        res.status(500).json({
            success: false,
            message: 'AI could not respond. Please try again.'
        });
    }
});
// Add a new book with image upload
// ================= ADD BOOK API WITH CLOUDINARY =================

app.post('/api/books', verifyToken, cloudinaryUpload.single('image'), async (req, res) => {

    try {

        console.log(req.body);

        const {
            title,
            author,
            price,
            category,
            description,
            location
        } = req.body;

        // Get logged-in user's ID
        const user_id = req.user.id;

        // Upload image to Cloudinary
        let image_url = '';

        if (req.file) {
            const uploadedImage = await uploadBufferToCloudinary(req.file.buffer);

            image_url = uploadedImage.secure_url;
        }

        // Insert book information into MySQL
        const sql = `
            INSERT INTO books
            (title, author, price, category, description, image_url, user_id, location)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        `;

        const values = [
            title,
            author,
            price,
            category,
            description,
            image_url,
            user_id,
            location || ''
        ];

        db.query(sql, values, (err, result) => {

            if (err) {
                console.log(err);

                return res.status(500).json({
                    message: 'Book could not be added'
                });
            }

            return res.status(201).json({
                message: 'Book added successfully!',
                bookId: result.insertId,
                user_id: user_id,
                image_url: image_url
            });

        });

    } catch (error) {

        console.error('Cloudinary book image upload error:', error);

        return res.status(500).json({
            message: 'Book image upload failed.'
        });

    }

});
const PORT = process.env.PORT || 3000;
// ---------------- BUY REQUEST API ----------------
app.post('/api/buy-requests', verifyToken, (req, res) => {
    const buyerId = req.user.id;
    const { book_id } = req.body;

    if (!book_id) {
        return res.status(400).json({
            success: false,
            message: 'Book ID is required'
        });
    }

    // Find book and its seller
    db.query(
        'SELECT id, title, price, user_id FROM books WHERE id = ?',
        [book_id],
        (err, books) => {

            if (err) {
                return res.status(500).json({
                    success: false,
                    message: 'Database error'
                });
            }

            if (books.length === 0) {
                return res.status(404).json({
                    success: false,
                    message: 'Book not found'
                });
            }

            const book = books[0];
            const sellerId = book.user_id;

            if (!sellerId) {
                return res.status(400).json({
                    success: false,
                    message: 'Seller information not found'
                });
            }

            if (buyerId === sellerId) {
                return res.status(400).json({
                    success: false,
                    message: 'You cannot buy your own book'
                });
            }

            // Save buy request
            const sql = `
                INSERT INTO buy_requests
                (book_id, buyer_id, seller_id, book_title, book_price)
                VALUES (?, ?, ?, ?, ?)
            `;

            db.query(
                sql,
                [book.id, buyerId, sellerId, book.title, book.price],
                (err, result) => {

                    if (err) {
                        console.error('Buy request error:', err);

                        return res.status(500).json({
                            success: false,
                            message: 'Failed to save buy request'
                        });
                    }

                    // Send notification to seller
                    createNotification(
                        sellerId,
                        buyerId,
                        'buy_request',
                        'New Buy Request',
                        `Someone requested to buy ${book.title}`,
                        result.insertId
                    );

                    res.status(201).json({
                        success: true,
                        message: 'Buy request saved successfully',
                        requestId: result.insertId
                    });
                }
            );
        }
    );
});
// ---------------- EXCHANGE REQUEST API ----------------

app.post('/api/exchange-requests', verifyToken, (req, res) => {

    const userId = req.user.id;
    const { book_id, exchange_date } = req.body;

    if (!book_id || !exchange_date) {
        return res.status(400).json({
            success: false,
            message: 'Book ID and exchange date are required'
        });
    }

    db.query(
        'SELECT id, title, user_id FROM books WHERE id = ?',
        [book_id],
        (err, books) => {

            if (err || books.length === 0) {
                return res.status(404).json({
                    success: false,
                    message: 'Book not found'
                });
            }

            const book = books[0];
            const sellerId = book.user_id;

            if (userId === sellerId) {
                return res.status(400).json({
                    success: false,
                    message: 'You cannot exchange your own book'
                });
            }

            const sql = `
                INSERT INTO exchange_requests
                (user_id, book_id, seller_id, book_title, exchange_date)
                VALUES (?, ?, ?, ?, ?)
            `;

            db.query(
                sql,
                [userId, book.id, sellerId, book.title, exchange_date],
                (err, result) => {

                    if (err) {
                        console.error('Exchange request error:', err);
                        return res.status(500).json({
                            success: false,
                            message: 'Failed to save exchange request'
                        });
                    }

                    createNotification(
                        sellerId,
                        userId,
                        'exchange_request',
                        'New Exchange Request',
                        `Someone requested to exchange ${book.title}`,
                        result.insertId
                    );

                    res.status(201).json({
                        success: true,
                        message: 'Exchange request saved successfully',
                        requestId: result.insertId
                    });
                }
            );
        }
    );
});
// ---------------- CONTACT SELLER API ----------------
// ---------------- SEND / REPLY MESSAGE API ----------------
app.post('/api/contact-messages', verifyToken, (req, res) => {

    const senderId = req.user.id;
    const { book_id, message, receiver_id } = req.body;

    if (!book_id || !message || !message.trim()) {
        return res.status(400).json({
            success: false,
            message: 'Book ID and message are required'
        });
    }

    // First message: receiver is the book owner
    if (!receiver_id) {

        db.query(
            'SELECT id, title, user_id FROM books WHERE id = ?',
            [book_id],
            (err, books) => {

                if (err || books.length === 0) {
                    return res.status(404).json({
                        success: false,
                        message: 'Book not found'
                    });
                }

                const book = books[0];
                const receiverId = book.user_id;

                if (senderId === receiverId) {
                    return res.status(400).json({
                        success: false,
                        message: 'You cannot message yourself'
                    });
                }

                saveContactMessage(
                    senderId,
                    receiverId,
                    book.id,
                    book.title,
                    message.trim(),
                    res
                );
            }
        );

    } else {

        // Reply: verify both users belong to this conversation
        const targetId = Number(receiver_id);

        db.query(
            `SELECT id, title FROM books WHERE id = ?`,
            [book_id],
            (err, books) => {

                if (err || books.length === 0) {
                    return res.status(404).json({
                        success: false,
                        message: 'Book not found'
                    });
                }

                db.query(
                    `SELECT id FROM contact_messages
                     WHERE book_id = ?
                     AND (
                         (sender_id = ? AND receiver_id = ?)
                         OR
                         (sender_id = ? AND receiver_id = ?)
                     )
                     LIMIT 1`,
                    [book_id, senderId, targetId, targetId, senderId],
                    (err, rows) => {

                        if (err) {
                            return res.status(500).json({
                                success: false,
                                message: 'Conversation check failed'
                            });
                        }

                        if (rows.length === 0 || senderId === targetId) {
                            return res.status(403).json({
                                success: false,
                                message: 'Invalid conversation'
                            });
                        }

                        saveContactMessage(
                            senderId,
                            targetId,
                            books[0].id,
                            books[0].title,
                            message.trim(),
                            res
                        );
                    }
                );
            }
        );
    }
});


// ---------------- SAVE CONTACT MESSAGE ----------------
function saveContactMessage(senderId, receiverId, bookId, bookTitle, message, res) {

    const sql = `
        INSERT INTO contact_messages
        (sender_id, receiver_id, book_id, book_title, message)
        VALUES (?, ?, ?, ?, ?)
    `;

    db.query(
        sql,
        [senderId, receiverId, bookId, bookTitle, message],
        (err, result) => {

            if (err) {
                console.error('Contact message error:', err);

                return res.status(500).json({
                    success: false,
                    message: 'Failed to save message'
                });
            }

            createNotification(
                receiverId,
                senderId,
                'message',
                'New Message',
                `You received a message about ${bookTitle}`,
                result.insertId
            );
            io.to(`user_${receiverId}`).emit('newMessage', {
    id: result.insertId,
    sender_id: senderId,
    receiver_id: receiverId,
    book_id: bookId,
    book_title: bookTitle,
    message: message,
    sent_at: new Date()
});

            res.status(201).json({
                success: true,
                message: 'Message sent successfully',
                messageId: result.insertId
            });
        }
    );
}


// ---------------- GET CONTACT MESSAGES API ----------------
app.get('/api/contact-messages', verifyToken, (req, res) => {

    const userId = req.user.id;

    const sql = `
        SELECT
            cm.id,
            cm.sender_id,
            cm.receiver_id,
            cm.book_id,
            cm.book_title,
            cm.message,
            cm.status,
            cm.sent_at,
            sender.username AS sender_name,
            receiver.username AS receiver_name
        FROM contact_messages cm
        LEFT JOIN users sender ON cm.sender_id = sender.id
        LEFT JOIN users receiver ON cm.receiver_id = receiver.id
        WHERE cm.sender_id = ? OR cm.receiver_id = ?
        ORDER BY cm.sent_at ASC
    `;

    db.query(sql, [userId, userId], (err, results) => {

        if (err) {
            console.error('Fetch messages error:', err);

            return res.status(500).json({
                success: false,
                message: 'Failed to fetch messages'
            });
        }

        res.json({
            success: true,
            messages: results
        });
    });
});
// REAL-TIME USERNAME VERIFICATION

app.get('/api/auth/check-username', (req, res) => {

  const username = (req.query.username || '').trim().toLowerCase();

  if (!username) {
    return res.status(400).json({
      available: false,
      message: 'Username is required.'
    });
  }

  if (!/^[a-z0-9_]{3,30}$/.test(username)) {
    return res.status(400).json({
      available: false,
      message: 'Username must be 3-30 characters (letters, numbers and underscore only).'
    });
  }

  db.query(
    'SELECT id FROM users WHERE LOWER(username) = ?',
    [username],
    (err, results) => {

      if (err) {
        console.error(err);

        return res.status(500).json({
          available: false,
          message: 'Database error.'
        });
      }

      if (results.length > 0) {
        return res.status(200).json({
          available: false,
          message: 'Username is already taken.'
        });
      }

      return res.status(200).json({
        available: true,
        message: 'Username is available!'
      });

    }
  );

});
// Register a new user and send OTP by email
app.post('/api/auth/register', async (req, res) => {

  const { name, username, email, phone, password } = req.body;

  const cleanUsername = (username || '').trim().toLowerCase();

  if (!name || !cleanUsername || !email || !password) {
    return res.status(400).json({
      message: 'Name, username, email and password are required.'
    });
  }

  if (!/^[a-z0-9_]{3,30}$/.test(cleanUsername)) {
    return res.status(400).json({
      message: 'Username must be 3-30 characters (letters, numbers and underscore only).'
    });
  }

  if (password.length < 8) {
    return res.status(400).json({
      message: 'Password must be at least 8 characters long.'
    });
  }

  try {

    db.query(
      'SELECT id, email, username FROM users WHERE email = ? OR username = ?',
      [email, cleanUsername],
      async (err, results) => {

        if (err) {
          console.error(err);
          return res.status(500).json({
            message: 'Database error.'
          });
        }

        if (results.some(user => user.email === email)) {
          return res.status(409).json({
            message: 'This email is already registered.'
          });
        }

        if (results.some(user => user.username?.toLowerCase() === cleanUsername)) {
          return res.status(409).json({
            message: 'This username is already taken.'
          });
        }

        try {

          const hashedPassword = await bcrypt.hash(password, 10);

          const otp = crypto.randomInt(100000, 1000000).toString();

          const otpExpiry = new Date(Date.now() + 10 * 60 * 1000);

          db.query(
            `INSERT INTO users
            (name, username, email, phone, password, is_verified,
             verification_otp, otp_expires_at)
             VALUES (?, ?, ?, ?, ?, 0, ?, ?)`,

            [
              name,
              cleanUsername,
              email,
              phone || null,
              hashedPassword,
              otp,
              otpExpiry
            ],

            async (insertErr, result) => {

              if (insertErr) {
                console.error(insertErr);
                return res.status(500).json({
                  message: 'Could not register user.'
                });
              }

              try {

                await transporter.sendMail({
                  from: process.env.EMAIL_USER,
                  to: email,
                  subject: 'BookLoop Email Verification OTP',
                  text: `Your BookLoop verification code is ${otp}. It expires in 10 minutes.`
                });

                return res.status(201).json({
                  message: 'Registration successful. Check your email for OTP.'
                });

              } catch (mailErr) {

                console.error('Email sending failed:', mailErr.message);

                db.query(
                  'DELETE FROM users WHERE id = ?',
                  [result.insertId]
                );

                return res.status(500).json({
                  message: 'Could not send OTP email. Please try again.'
                });

              }

            }
          );

        } catch (error) {

          console.error(error);

          return res.status(500).json({
            message: 'Registration failed.'
          });

        }

      }
    );

  } catch (error) {

    console.error(error);

    return res.status(500).json({
      message: 'Server error.'
    });

  }

});
// VERIFY EMAIL OTP
app.post('/api/auth/verify-otp', (req, res) => {
    const { email, otp } = req.body;

    if (!email || !otp) {
        return res.status(400).json({
            message: 'Email and OTP are required.'
        });
    }

    const sql = `
        SELECT id
        FROM users
        WHERE email = ?
        AND verification_otp = ?
        AND otp_expires_at > NOW()
        AND is_verified = 0
    `;

    db.query(sql, [email, otp], (err, results) => {
        if (err) {
            console.error('OTP verification error:', err);

            return res.status(500).json({
                message: 'Database error during verification.'
            });
        }

        if (results.length === 0) {
            return res.status(400).json({
                message: 'Invalid or expired OTP.'
            });
        }

        const userId = results[0].id;

        db.query(
            'UPDATE users SET is_verified = 1 WHERE id = ?',
            [userId],
            (updateErr) => {
                if (updateErr) {
                    console.error(updateErr);

                    return res.status(500).json({
                        message: 'Could not verify email.'
                    });
                }

                return res.status(200).json({
                    message: 'Email verified successfully!'
                });
            }
        );
    });
});
// VERIFY PHONE NUMBER USING FIREBASE
app.post('/api/auth/verify-phone', async (req, res) => {

    const { email, firebaseIdToken } = req.body;

    if (!email || !firebaseIdToken) {
        return res.status(400).json({
            success: false,
            message: 'Email and Firebase ID token are required.'
        });
    }

    try {

        // Verify Firebase ID Token
        const decodedToken = await getAuth().verifyIdToken(firebaseIdToken);

        const verifiedPhone = decodedToken.phone_number;

        if (!verifiedPhone) {
            return res.status(400).json({
                success: false,
                message: 'Phone number is not verified in Firebase.'
            });
        }

        // Find registered user
        db.query(
            `SELECT id, phone, is_verified
             FROM users
             WHERE email = ?`,
            [email],
            (err, results) => {

                if (err) {
                    console.error(err);

                    return res.status(500).json({
                        success: false,
                        message: 'Database error.'
                    });
                }

                if (results.length === 0) {
                    return res.status(404).json({
                        success: false,
                        message: 'User not found.'
                    });
                }

                const user = results[0];

                if (!user.is_verified) {
                    return res.status(403).json({
                        success: false,
                        message: 'Please verify your email first.'
                    });
                }

                // Normalize Bangladesh phone numbers
                const normalizePhone = (phone) => {
                    let value = String(phone || '').replace(/[\s-]/g, '');

                    if (value.startsWith('01') && value.length === 11) {
                        value = '+88' + value;
                    } else if (value.startsWith('8801')) {
                        value = '+' + value;
                    } else if (!value.startsWith('+')) {
                        value = '+' + value;
                    }

                    return value;
                };

                const registeredPhone = normalizePhone(user.phone);
                const firebasePhone = normalizePhone(verifiedPhone);

                // Compare registered and verified phone
                if (!user.phone || registeredPhone !== firebasePhone) {
                    return res.status(400).json({
                        success: false,
                        message: 'Verified phone number does not match your registered phone number.'
                    });
                }

                // Update phone verification status
                db.query(
                    `UPDATE users
                     SET is_phone_verified = 1
                     WHERE id = ?`,
                    [user.id],
                    (updateErr) => {

                        if (updateErr) {
                            console.error(updateErr);

                            return res.status(500).json({
                                success: false,
                                message: 'Could not update phone verification.'
                            });
                        }

                        return res.status(200).json({
                            success: true,
                            message: 'Phone verified successfully!'
                        });

                    }
                );

            }
        );

    } catch (error) {

        console.error('Phone verification error:', error);

        return res.status(401).json({
            success: false,
            message: 'Invalid Firebase verification token.'
        });

    }

});
// Login user
app.post('/api/auth/login', (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({
      message: 'Email and password are required.'
    });
  }

  db.query(
    'SELECT id, name, email, password, is_verified FROM users WHERE email = ?',
    [email],
    async (err, results) => {
      if (err) {
        console.error(err);
        return res.status(500).json({
          message: 'Database error.'
        });
      }

      if (results.length === 0) {
        return res.status(401).json({
          message: 'Invalid email or password.'
        });
      }

      const user = results[0];

      try {
        const passwordMatch = await bcrypt.compare(
          password,
          user.password
        );

        if (!passwordMatch) {
          return res.status(401).json({
            message: 'Invalid email or password.'
          });
        }

        if (!user.is_verified) {
          return res.status(403).json({
            message: 'Please verify your email first.'
          });
        }

        const token = jwt.sign(
          {
            id: user.id,
            email: user.email
          },
          process.env.JWT_SECRET,
          { expiresIn: '24h' }
        );

        return res.status(200).json({
          message: 'Login successful!',
          token: token,
          user: {
            id: user.id,
            name: user.name,
            email: user.email
          }
        });

      } catch (error) {
        console.error(error);
        return res.status(500).json({
          message: 'Login failed.'
        });
      }
    }
  );
});
// Get logged-in user's profile
console.log('PROFILE API CALLED');
app.get('/api/profile', verifyToken, (req, res) => {
    const userId = req.user.id;

    const sql = `
        SELECT id, name,username, email, phone
        FROM users
        WHERE id = ?
    `;

    db.query(sql, [userId], (err, results) => {
        if (err) {
            console.error('Profile fetch error:', err);
            return res.status(500).json({
                message: 'Failed to load profile.'
            });
        }

        if (results.length === 0) {
            return res.status(404).json({
                message: 'User not found.'
            });
        }

        res.json({
            message: 'Profile loaded successfully.',
            user: results[0]
        });
    });
});


// Update logged-in user's profile
app.put('/api/profile', verifyToken, (req, res) => {
    const userId = req.user.id;
    const { name, phone } = req.body;

    if (!name || !name.trim()) {
        return res.status(400).json({
            message: 'Name is required.'
        });
    }

    const sql = `
        UPDATE users
        SET name = ?, phone = ?
        WHERE id = ?
    `;

    db.query(
        sql,
        [name.trim(), phone || null, userId],
        (err, result) => {
            if (err) {
                console.error('Profile update error:', err);
                return res.status(500).json({
                    message: 'Failed to update profile.'
                });
            }

            res.json({
                message: 'Profile updated successfully.'
            });
        }
    );
});
// Get books uploaded by the logged-in user
console.log('MY BOOKS API CALLED');
app.get('/api/my-books', verifyToken, (req, res) => {

    const userId = req.user.id;

    const sql = `
        SELECT *
        FROM books
        WHERE user_id = ?
        ORDER BY id DESC
    `;

    db.query(sql, [userId], (err, results) => {

        if (err) {
            console.log(err);

            return res.status(500).json({
                message: 'Could not load your books.'
            });
        }

        res.json({
            message: 'Your books loaded successfully!',
            books: results
        });

    });

});
// ================= READERS' CORNER =================

// CREATE REVIEW POST
app.post('/api/reviews', verifyToken, (req, res) => {
    const { book_id, custom_book_title, rating, review_text } = req.body;

    const hasBookId =
        book_id !== null &&
        book_id !== undefined &&
        String(book_id).trim() !== '';

    const customTitle = custom_book_title
        ? custom_book_title.trim()
        : '';

    const userId = req.user.id;
    const reviewRating = Number(rating);

    if ((!hasBookId && !customTitle) || !review_text || !review_text.trim()) {
        return res.status(400).json({
            success: false,
            message: 'Please select or enter a book and write a review.'
        });
    }

    if (!Number.isInteger(reviewRating) || reviewRating < 1 || reviewRating > 5) {
        return res.status(400).json({
            success: false,
            message: 'Rating must be between 1 and 5.'
        });
    }

    const insertReview = (selectedBookId, title) => {
        const sql = `
            INSERT INTO review_posts
            (user_id, book_id, custom_book_title, rating, review_text)
            VALUES (?, ?, ?, ?, ?)
        `;

        db.query(
            sql,
            [
                userId,
                selectedBookId,
                title,
                reviewRating,
                review_text.trim()
            ],
            (err, result) => {
                if (err) {
                    console.log(err);
                    return res.status(500).json({
                        success: false,
                        message: 'Could not publish review.'
                    });
                }

                res.status(201).json({
                    success: true,
                    message: 'Review published successfully!',
                    post_id: result.insertId
                });
            }
        );
    };

    if (hasBookId) {
        db.query(
            'SELECT id FROM books WHERE id = ?',
            [book_id],
            (err, result) => {
                if (err) {
                    return res.status(500).json({
                        success: false,
                        message: 'Database error.'
                    });
                }

                if (result.length === 0) {
                    return res.status(404).json({
                        success: false,
                        message: 'Selected book not found.'
                    });
                }

                insertReview(result[0].id, null);
            }
        );
    } else {
        insertReview(null, customTitle);
    }
});


// GET ALL REVIEWS
app.get('/api/reviews', verifyToken, (req, res) => {

    const user_id = req.user.id;

    const sql = `
        SELECT
            rp.id,
            rp.user_id,
            u.name AS username,
            rp.book_id,

            COALESCE(rp.custom_book_title, b.title) AS book_title,

            b.image_url AS book_image,

            rp.rating,
            rp.review_text,
            rp.created_at,

            (SELECT COUNT(*)
             FROM review_reactions
             WHERE post_id = rp.id
             AND reaction = 'like') AS likes,

            (SELECT COUNT(*)
             FROM review_reactions
             WHERE post_id = rp.id
             AND reaction = 'dislike') AS dislikes,

            (SELECT COUNT(*)
             FROM review_comments
             WHERE post_id = rp.id) AS comments,

            (SELECT reaction
             FROM review_reactions
             WHERE post_id = rp.id
             AND user_id = ?) AS my_reaction
,
(SELECT COUNT(*)
 FROM saved_reviews
 WHERE post_id = rp.id
 AND user_id = ?) > 0 AS is_saved
        FROM review_posts rp

        JOIN users u ON rp.user_id = u.id

        LEFT JOIN books b ON rp.book_id = b.id

        ORDER BY rp.created_at DESC
    `;

    db.query(sql, [user_id,user_id], (err, results) => {

        if (err) {
            console.log(err);

            return res.status(500).json({
                success: false,
                message: 'Could not load reviews.'
            });
        }

        res.json({
            success: true,
            reviews: results
        });

    });

});

// GET BOOK DETAILS
app.get('/api/books/:id', (req, res) => {

    const bookId = req.params.id;

    const sql = `
    SELECT
        b.*,
        u.name AS seller_name,
        u.username AS seller_username
        
    FROM books b
    LEFT JOIN users u ON b.user_id = u.id
    WHERE b.id = ?
`;

    db.query(sql, [bookId], (err, results) => {

        if (err) {
            console.log('Book details error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not load book details.'
            });
        }

        if (results.length === 0) {
            return res.status(404).json({
                success: false,
                message: 'Book not found.'
            });
        }

        res.json({
            success: true,
            book: results[0]
        });

    });

});


// GET AVERAGE RATING FOR A BOOK
app.get('/api/books/:id/rating', (req, res) => {

    const bookId = req.params.id;

    const sql = `
        SELECT
            COUNT(*) AS total_reviews,
            COALESCE(ROUND(AVG(rating), 1), 0) AS average_rating
        FROM review_posts
        WHERE book_id = ?
    `;

    db.query(sql, [bookId], (err, results) => {

        if (err) {
            console.log('Average rating error:', err);

            return res.status(500).json({
                success: false,
                message: 'Could not load book rating.'
            });
        }

        res.json({
            success: true,
            average_rating: results[0].average_rating,
            total_reviews: results[0].total_reviews
        });

    });

});


// ================= LIKE / DISLIKE API =================

app.post('/api/reviews/:postId/reaction', verifyToken, (req, res) => {

    const user_id = req.user.id;
    const post_id = req.params.postId;
    const { reaction } = req.body;

    if (!['like', 'dislike'].includes(reaction)) {
        return res.status(400).json({
            success: false,
            message: 'Invalid reaction.'
        });
    }

    // Check whether review exists
    db.query(
        'SELECT id, user_id FROM review_posts WHERE id = ?',
        [post_id],
        (err, results) => {

            if (err) {
                console.log(err);
                return res.status(500).json({
                    success: false,
                    message: 'Database error.'
                });
            }

            if (results.length === 0) {
                return res.status(404).json({
                    success: false,
                    message: 'Review not found.'
                });
            }

            // Check existing reaction
            db.query(
                `SELECT id, reaction FROM review_reactions
                 WHERE post_id = ? AND user_id = ?`,
                [post_id, user_id],
                (err, existing) => {

                    if (err) {
                        console.log(err);
                        return res.status(500).json({
                            success: false,
                            message: 'Database error.'
                        });
                    }

                    // Same reaction clicked: remove it
                    if (existing.length > 0 &&
                        existing[0].reaction === reaction) {

                        db.query(
                            'DELETE FROM review_reactions WHERE id = ?',
                            [existing[0].id],
                            (err) => {

                                if (err) {
                                    return res.status(500).json({
                                        success: false,
                                        message: 'Could not remove reaction.'
                                    });
                                }

                                return sendReactionCounts();
                            }
                        );

                    } else if (existing.length > 0) {

                        // Change like to dislike or vice versa
                        db.query(
                            `UPDATE review_reactions
                             SET reaction = ?
                             WHERE id = ?`,
                            [reaction, existing[0].id],
                            (err) => {

                                if (err) {
                                    return res.status(500).json({
                                        success: false,
                                        message: 'Could not update reaction.'
                                    });
                                }
                                // Notify review owner about changed reaction
createNotification(
    results[0].user_id,
    user_id,
    reaction,
    reaction === 'like' ? 'New Like' : 'New Dislike',
    reaction === 'like'
        ? 'Someone liked your review.'
        : 'Someone disliked your review.',
    Number(post_id)
);

                                return sendReactionCounts();
                            }
                        );

                    } else {

                        // Add new reaction
                        db.query(
                            `INSERT INTO review_reactions
                             (post_id, user_id, reaction)
                             VALUES (?, ?, ?)`,
                            [post_id, user_id, reaction],
                            (err) => {

                                if (err) {
                                    return res.status(500).json({
                                        success: false,
                                        message: 'Could not add reaction.'
                                    });
                                }
                                // Notify review owner about new reaction
createNotification(
    results[0].user_id,
    user_id,
    reaction,
    reaction === 'like' ? 'New Like' : 'New Dislike',
    reaction === 'like'
        ? 'Someone liked your review.'
        : 'Someone disliked your review.',
    Number(post_id)
);


                                return sendReactionCounts();
                            }
                        );
                    }

                    function sendReactionCounts() {

                        db.query(
                            `SELECT
                                SUM(reaction = 'like') AS likes,
                                SUM(reaction = 'dislike') AS dislikes
                             FROM review_reactions
                             WHERE post_id = ?`,
                            [post_id],
                            (err, counts) => {

                                if (err) {
                                    return res.status(500).json({
                                        success: false,
                                        message: 'Could not load counts.'
                                    });
                                }
                                const likes = Number(counts[0].likes || 0);
const dislikes = Number(counts[0].dislikes || 0);

// Send updated reaction counts to all users
// who are viewing this review
io.to(`review_${post_id}`).emit('reviewReactionUpdated', {
    post_id: Number(post_id),
    likes: likes,
    dislikes: dislikes
});

                                res.json({
                                    success: true,
                                    message: 'Reaction updated!',
                                    likes: likes,
                                    dislikes: dislikes,
                                    my_reaction:
                                        existing.length > 0 &&
                                        existing[0].reaction === reaction
                                            ? null
                                            : reaction
                                });
                            }
                        );
                    }
                }
            );
        }
    );
});
// Save / Unsave Review
app.post('/api/reviews/:postId/save', verifyToken, (req, res) => {
    const postId = req.params.postId;
    const userId = req.user.id;

    db.query(
        `SELECT id FROM saved_reviews
         WHERE post_id = ? AND user_id = ?`,
        [postId, userId],
        (err, result) => {

            if (err) {
                console.log(err);
                return res.status(500).json({
                    success: false,
                    message: 'Database error.'
                });
            }

            // Already saved, so remove it
            if (result.length > 0) {
                db.query(
                    `DELETE FROM saved_reviews
                     WHERE post_id = ? AND user_id = ?`,
                    [postId, userId],
                    (deleteErr) => {

                        if (deleteErr) {
                            return res.status(500).json({
                                success: false,
                                message: 'Could not unsave review.'
                            });
                        }

                        return res.json({
                            success: true,
                            is_saved: false,
                            message: 'Review removed from saved list.'
                        });
                    }
                );
            }

            // Not saved, so save it
            else {
                db.query(
                    `INSERT INTO saved_reviews (post_id, user_id)
                     VALUES (?, ?)`,
                    [postId, userId],
                    (insertErr) => {

                        if (insertErr) {
                            console.log(insertErr);
                            return res.status(500).json({
                                success: false,
                                message: 'Could not save review.'
                            });
                        }

                        return res.json({
                            success: true,
                            is_saved: true,
                            message: 'Review saved successfully!'
                        });
                    }
                );
            }
        }
    );
});
// Get Saved Reviews
app.get('/api/saved-reviews', verifyToken, (req, res) => {

    const userId = req.user.id;

    const sql = `
        SELECT
            rp.id,
            rp.user_id,
            u.name AS username,
            rp.book_id,
            COALESCE(rp.custom_book_title, b.title) AS book_title,
            b.image_url AS book_image,
            rp.rating,
            rp.review_text,
            rp.created_at,
            sr.saved_at,

            (SELECT COUNT(*)
             FROM review_reactions
             WHERE post_id = rp.id
             AND reaction = 'like') AS likes,

            (SELECT COUNT(*)
             FROM review_reactions
             WHERE post_id = rp.id
             AND reaction = 'dislike') AS dislikes,

            (SELECT COUNT(*)
             FROM review_comments
             WHERE post_id = rp.id) AS comments,

            (SELECT reaction
             FROM review_reactions
             WHERE post_id = rp.id
             AND user_id = ?) AS my_reaction

        FROM saved_reviews sr

        JOIN review_posts rp ON sr.post_id = rp.id
        JOIN users u ON rp.user_id = u.id
        LEFT JOIN books b ON rp.book_id = b.id

        WHERE sr.user_id = ?

        ORDER BY sr.saved_at DESC
    `;

    db.query(sql, [userId, userId], (err, results) => {

        if (err) {
            console.log(err);

            return res.status(500).json({
                success: false,
                message: 'Could not load saved reviews.'
            });
        }

        res.json({
            success: true,
            reviews: results
        });

    });

});
// ================= COMMENT API =================

// ADD COMMENT OR REPLY
app.post('/api/reviews/:postId/comments', verifyToken, (req, res) => {

    const user_id = req.user.id;
    const post_id = req.params.postId;
    const { comment_text, parent_comment_id } = req.body;

    if (!comment_text || !comment_text.trim()) {
        return res.status(400).json({
            success: false,
            message: 'Comment cannot be empty.'
        });
    }

    // Check review exists
    db.query(
        'SELECT id, user_id FROM review_posts WHERE id = ?',
        [post_id],
        (err, posts) => {

            if (err) {
                console.log(err);
                return res.status(500).json({
                    success: false,
                    message: 'Database error.'
                });
            }

            if (posts.length === 0) {
                return res.status(404).json({
                    success: false,
                    message: 'Review not found.'
                });
            }

            // If replying, check parent comment
            const insertComment = () => {

                const sql = `
                    INSERT INTO review_comments
                    (post_id, user_id, parent_comment_id, comment_text)
                    VALUES (?, ?, ?, ?)
                `;

                db.query(
                    sql,
                    [
                        post_id,
                        user_id,
                        parent_comment_id || null,
                        comment_text.trim()
                    ],
                    (err, result) => {

                        if (err) {
                            console.log(err);
                            return res.status(500).json({
                                success: false,
                                message: 'Could not add comment.'
                            });
                        }
                        // Create notification for review owner
createNotification(
    posts[0].user_id,
    user_id,
    'comment',
    'New Comment',
    'Someone commented on your review.',
    Number(post_id)
);

                        // Get updated comment count
db.query(
    `SELECT COUNT(*) AS total
     FROM review_comments
     WHERE post_id = ?`,
    [post_id],
    (countErr, countResult) => {

        if (countErr) {
            console.log(countErr);
            return res.status(500).json({
                success: false,
                message: 'Comment added, but count could not be loaded.'
            });
        }

        const commentCount = Number(countResult[0].total);

        // Send real-time update to users viewing this review
        io.to(`review_${post_id}`).emit('reviewCommentCountUpdated', {
            post_id: Number(post_id),
            comments: commentCount
        });

        res.status(201).json({
            success: true,
            message: 'Comment added successfully!',
            comment_id: result.insertId,
            comments: commentCount
        });
    }
);
                    }
                );
            };

            if (parent_comment_id) {

                db.query(
                    `SELECT id FROM review_comments
                     WHERE id = ? AND post_id = ?`,
                    [parent_comment_id, post_id],
                    (err, parents) => {

                        if (err) {
                            return res.status(500).json({
                                success: false,
                                message: 'Database error.'
                            });
                        }

                        if (parents.length === 0) {
                            return res.status(404).json({
                                success: false,
                                message: 'Parent comment not found.'
                            });
                        }

                        insertComment();
                    }
                );

            } else {
                insertComment();
            }
        }
    );
});

// GET COMMENTS OF A REVIEW
app.get('/api/reviews/:postId/comments', verifyToken, (req, res) => {

    const post_id = req.params.postId;

    const sql = `
        SELECT
            c.id,
            c.post_id,
            c.user_id,
            u.name AS username,
            c.parent_comment_id,
            c.comment_text,
            c.created_at,
            c.updated_at

        FROM review_comments c
        JOIN users u ON c.user_id = u.id

        WHERE c.post_id = ?

        ORDER BY c.created_at ASC
    `;

    db.query(sql, [post_id], (err, results) => {

        if (err) {
            console.log(err);
            return res.status(500).json({
                success: false,
                message: 'Could not load comments.'
            });
        }

        res.json({
            success: true,
            comments: results
        });

    });

});

// DELETE OWN COMMENT
app.delete('/api/reviews/comments/:commentId', verifyToken, (req, res) => {

    const comment_id = req.params.commentId;
    const user_id = req.user.id;

    db.query(
        `DELETE FROM review_comments
         WHERE id = ? AND user_id = ?`,
        [comment_id, user_id],
        (err, result) => {

            if (err) {
                console.log(err);
                return res.status(500).json({
                    success: false,
                    message: 'Could not delete comment.'
                });
            }

            if (result.affectedRows === 0) {
                return res.status(404).json({
                    success: false,
                    message: 'Comment not found or unauthorized.'
                });
            }

            res.json({
                success: true,
                message: 'Comment deleted successfully!'
            });

        }
    );

});
server.listen(PORT, '0.0.0.0', () => {
    console.log('Bookloop backend running on port ' + PORT);
});