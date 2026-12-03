import 'package:graphql_flutter/graphql_flutter.dart';
import '../api_config.dart';

class GraphQLService {
  // Existing API URL থেকে GraphQL URL তৈরি
  static final String graphqlUrl =
      '${ApiConfig.baseUrl.replaceFirst(':3000', ':4000')}/graphql';

  // GraphQL connection
  static final HttpLink httpLink = HttpLink(graphqlUrl);

  // GraphQL Client
  static final GraphQLClient client = GraphQLClient(
    link: httpLink,
    cache: GraphQLCache(),
  );
  // GraphQL দিয়ে বইয়ের তালিকা আনা
  static Future<QueryResult> getBooks({
    int page = 1,
    int limit = 5,
    String search = '',
  }) async {
    final result = await client.query(
      QueryOptions(
        document: gql(r'''
          query GetBooks($page: Int, $limit: Int, $search: String) {
            books(page: $page, limit: $limit, search: $search) {
              books {
                id
                title
                author
                price
                category
                description
                image_url
              }
              totalPages
              currentPage
            }
          }
        '''),
        variables: {
          'page': page,
          'limit': limit,
          'search': search,
        },
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );

    return result;
  }

}