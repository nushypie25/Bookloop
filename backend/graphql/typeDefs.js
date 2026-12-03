const { gql } = require('graphql-tag');

const typeDefs = gql`
  type Book {
    id: ID!
    title: String
    author: String
    price: Float
    category: String
    description: String
    image_url: String
  }

  type BookResponse {
    books: [Book]
    totalPages: Int
    currentPage: Int
  }

  type Query {
    books(page: Int, limit: Int, search: String): BookResponse
    book(id: ID!): Book
  }
`;

module.exports = typeDefs;