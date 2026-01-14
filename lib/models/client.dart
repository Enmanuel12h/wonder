class Client {
  final int? id;
  final int tourId;
  final String name;
  final int people;
  final double paid;
  final double discount;

  Client({
    this.id,
    required this.tourId,
    required this.name,
    required this.people,
    required this.paid,
    required this.discount,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'tour_id': tourId,
        'name': name,
        'people': people,
        'paid': paid,
        'discount': discount,
      };
}
