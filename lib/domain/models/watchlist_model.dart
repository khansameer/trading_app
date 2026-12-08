import 'package:equatable/equatable.dart';

class WatchlistModel extends Equatable {
  final String id;
  final String name;
  final List<String> symbols;

  const WatchlistModel({
    required this.id,
    required this.name,
    required this.symbols,
  });

  WatchlistModel copyWith({
    String? id,
    String? name,
    List<String>? symbols,
  }) {
    return WatchlistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      symbols: symbols ?? List.from(this.symbols),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'symbols': symbols,
    };
  }

  factory WatchlistModel.fromJson(Map<String, dynamic> json) {
    return WatchlistModel(
      id: json['id'] as String,
      name: json['name'] as String,
      symbols: List<String>.from(json['symbols'] as List),
    );
  }

  @override
  List<Object?> get props => [id, name, symbols];
}
