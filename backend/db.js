const mysql = require('mysql2');

const db = mysql.createConnection({
    host: process.env.DB_HOST || 'localhost',
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'bookloop_db'
});

db.connect((err) => {
    if (err) {
        console.log('Database connection failed!');
        console.log(err);
    } else {
        console.log('BookLoop database connected successfully!');
    }
});

module.exports = db;