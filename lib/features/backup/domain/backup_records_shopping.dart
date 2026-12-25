part of 'backup_data.dart';

class BackupShoppingItem {
  const BackupShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.price,
    required this.isDone,
    required this.createdAt,
  });

  factory BackupShoppingItem.fromJson(Map<String, Object?> json) {
    const where = 'A bazar list item';
    return BackupShoppingItem(
      id: _int(json, 'id', where),
      name: _string(json, 'name', where),
      quantity: _int(json, 'quantity', where),
      price: _intOrNull(json, 'price', where),
      isDone: _bool(json, 'isDone', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;
  final String name;
  final int quantity;

  /// In poisha, the price of one.
  final int? price;
  final bool isDone;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'price': price,
    'isDone': isDone,
    'createdAt': _iso(createdAt),
  };
}

class BackupItemPrice {
  const BackupItemPrice({
    required this.id,
    required this.nameKey,
    required this.name,
    required this.price,
    required this.updatedAt,
  });

  factory BackupItemPrice.fromJson(Map<String, Object?> json) {
    const where = 'A remembered price';
    return BackupItemPrice(
      id: _int(json, 'id', where),
      nameKey: _string(json, 'nameKey', where),
      name: _string(json, 'name', where),
      price: _int(json, 'price', where),
      updatedAt: _date(json, 'updatedAt', where),
    );
  }

  final int id;
  final String nameKey;
  final String name;

  /// In poisha, the price of one.
  final int price;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'nameKey': nameKey,
    'name': name,
    'price': price,
    'updatedAt': _iso(updatedAt),
  };
}

class BackupMetalHolding {
  const BackupMetalHolding({
    required this.id,
    required this.metal,
    required this.name,
    required this.milligrams,
    required this.purity,
    required this.cost,
    required this.createdAt,
  });

  factory BackupMetalHolding.fromJson(Map<String, Object?> json) {
    const where = 'A gold or silver piece';
    return BackupMetalHolding(
      id: _int(json, 'id', where),
      metal: _string(json, 'metal', where),
      name: _string(json, 'name', where),
      milligrams: _int(json, 'milligrams', where),
      purity: _int(json, 'purity', where),
      cost: _intOrNull(json, 'cost', where),
      createdAt: _date(json, 'createdAt', where),
    );
  }

  final int id;

  /// A `Metal` name: `gold` or `silver`.
  final String metal;
  final String name;
  final int milligrams;

  /// Parts per thousand.
  final int purity;

  /// In poisha, what it was bought for.
  final int? cost;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'metal': metal,
    'name': name,
    'milligrams': milligrams,
    'purity': purity,
    'cost': cost,
    'createdAt': _iso(createdAt),
  };
}
