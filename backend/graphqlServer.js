require('dotenv').config();
const express = require('express');
const { ApolloServer } = require('@apollo/server');
const { expressMiddleware } = require('@as-integrations/express5');

const typeDefs = require('./graphql/typeDefs');
const resolvers = require('./graphql/resolvers');

async function startGraphQLServer() {
  const app = express();

  const server = new ApolloServer({
    typeDefs,
    resolvers,
  });

  await server.start();

  app.use(express.json());

  app.use(
    '/graphql',
    expressMiddleware(server)
  );

  const PORT = 4000;

  app.listen(PORT, '0.0.0.0', () => {
  console.log(`GraphQL Server running at http://0.0.0.0:${PORT}/graphql`);
});

}

startGraphQLServer();
