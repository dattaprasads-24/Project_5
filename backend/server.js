const express = require('express');
const mysql = require('mysql2');
const cors = require('cors');

const app = express();
const port = 5000;

app.use(cors());
app.use(express.json());

// Establish connection to MySQL container
const db = mysql.createConnection({
    host: process.env.DB_HOST || 'localhost',
    user: 'root',
    password: 'password',
    database: 'employee_db'
});

db.connect((err) => {
    if (err) {
        console.error('Database connection failed: ' + err.stack);
        return;
    }
    console.log('Connected to MySQL database.');
    // Automatically create table if it doesn't exist
    const createTableQuery = `
        CREATE TABLE IF NOT EXISTS employees (
            id INT AUTO_INCREMENT PRIMARY KEY,
            name VARCHAR(255) NOT NULL,
            role VARCHAR(255) NOT NULL
        );
    `;
    db.query(createTableQuery, (err) => {
        if (err) console.error("Error creating table:", err);
    });
});

// API endpoint to fetch all employees
app.get('/api/employees', (req, res) => {
    db.query('SELECT * FROM employees', (err, results) => {
        if (err) return res.status(500).json({ error: err.message });
        res.json(results);
    });
});

// API endpoint to add a new employee
app.post('/api/employees', (req, res) => {
    const { name, role } = req.body;
    if (!name || !role) return res.status(400).json({ error: "Name and role are required" });
    db.query('INSERT INTO employees (name, role) VALUES (?, ?)', [name, role], (err, result) => {
        if (err) return res.status(500).json({ error: err.message });
        res.json({ id: result.insertId, name, role });
    });
});

// Listen on 0.0.0.0 to accept traffic passed through Nginx
app.listen(port, '0.0.0.0', () => {
    console.log(`Backend server running on port ${port}`);
});
