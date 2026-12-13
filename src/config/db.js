const mysql = require("mysql2/promise");

const pool = mysql.createPool({
  host: "localhost",
  user: "root",
  password: "15987",
  database: "sixt_rentals",
  waitForConnections: true,
  connectionLimit: 10,
});

module.exports = pool;
