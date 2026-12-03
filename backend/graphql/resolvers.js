const db = require('../db');

const resolvers = {
  Query: {

    books: async (_, { page = 1, limit = 5, search = '' }) => {

      page = Math.max(1, page);
      limit = Math.max(1, limit);

      const offset = (page - 1) * limit;

      let whereClause = '';
      let queryParams = [];

      if (search.trim()) {
        whereClause = `
          WHERE title LIKE ?
          OR author LIKE ?
          OR category LIKE ?
        `;

        const searchValue = `%${search.trim()}%`;

        queryParams = [
          searchValue,
          searchValue,
          searchValue
        ];
      }

      const countSql = `
        SELECT COUNT(*) AS total
        FROM books
        ${whereClause}
      `;

      const countResults = await new Promise((resolve, reject) => {
        db.query(countSql, queryParams, (err, results) => {
          if (err) reject(err);
          else resolve(results);
        });
      });

      const totalBooks = Number(countResults[0].total);

      const totalPages = Math.ceil(totalBooks / limit);

      const sql = `
        SELECT
          id,
          title,
          author,
          price,
          category,
          description,
          image_url
        FROM books
        ${whereClause}
        ORDER BY id DESC
        LIMIT ? OFFSET ?
      `;

      const values = [...queryParams, limit, offset];

      const results = await new Promise((resolve, reject) => {
        db.query(sql, values, (err, rows) => {
          if (err) reject(err);
          else resolve(rows);
        });
      });

      return {
        books: results,
        totalPages,
        currentPage: page
      };
    },

    book: async (_, { id }) => {

      const sql = `
        SELECT *
        FROM books
        WHERE id = ?
      `;

      const results = await new Promise((resolve, reject) => {
        db.query(sql, [id], (err, rows) => {
          if (err) reject(err);
          else resolve(rows);
        });
      });

      return results[0] || null;
    }

  }
};

module.exports = resolvers;