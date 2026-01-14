class Tour {
  final int? id;
  final String name;
  final String date;
  final double price;

  Tour({
    this.id,
    required this.name,
    required this.date,
    required this.price,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'date': date,
        'price': price,
      };
}
