import '../../catalog/domain/product.dart';

List<Product> recommendProducts(
  List<Product> catalog, {
  required List<String> recentIds,
  required Set<String> favoriteIds,
}) {
  final productsById = {for (final product in catalog) product.id: product};
  final categoryScores = <String, int>{};

  void scoreCategory(String productId, int weight) {
    final category = productsById[productId]?.categoryId;
    if (category == null) return;
    categoryScores.update(
      category,
      (score) => score + weight,
      ifAbsent: () => weight,
    );
  }

  // Favorites indicate intent. The three latest views contribute more than older ones.
  for (final id in favoriteIds) {
    scoreCategory(id, 4);
  }
  for (final (index, id) in recentIds.indexed) {
    scoreCategory(id, index < 3 ? 3 - index : 1);
  }

  final seenIds = {...recentIds, ...favoriteIds};
  final matching = catalog.where((product) {
    return categoryScores.containsKey(product.categoryId) &&
        !seenIds.contains(product.id) &&
        product.variants.any((variant) => variant.stock > 0);
  }).toList();

  matching.sort((a, b) {
    final byInterest = categoryScores[b.categoryId]!.compareTo(
      categoryScores[a.categoryId]!,
    );
    if (byInterest != 0) return byInterest;

    final bySales = b.soldCount.compareTo(a.soldCount);
    return bySales == 0 ? a.id.compareTo(b.id) : bySales;
  });
  return matching;
}
