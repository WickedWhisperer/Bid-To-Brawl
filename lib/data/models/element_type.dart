enum ElementType {
  fire('Fire', 0xFFE65100),
  water('Water', 0xFF0277BD),
  nature('Nature', 0xFF2E7D32),
  light('Light', 0xFFF9A825),
  dark('Dark', 0xFF4A148C);

  const ElementType(this.label, this.colorHex);

  final String label;
  final int colorHex;

  factory ElementType.fromJson(String value) => ElementType.values.firstWhere(
        (element) => element.name == value,
        orElse: () => throw ArgumentError.value(value, 'value', 'Unknown element'),
      );
}
