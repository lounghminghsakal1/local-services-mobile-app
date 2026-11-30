class ServiceCategory {
  const ServiceCategory({required this.id, required this.name, required this.description, required this.minPrice});

  final int id;

  /// One of cook, maid, electrician, plumber, painter.
  final String name;
  final String description;
  final double? minPrice;
}
