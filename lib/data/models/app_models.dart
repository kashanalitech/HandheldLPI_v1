class AreaItemModel {
  final String name;
  final String Area;

  AreaItemModel({ required this.Area, required this.name,});
}
class FacilitieslistItemModel {
  final String name;
  final String description;
  final String levels;

  FacilitieslistItemModel({ required this.levels, required this.name, required this.description});
}
class LevelItemModel {
  final String name;
  final String levels;

  LevelItemModel({ required this.levels, required this.name,});
}
class RowsItemModel {
  final String name;
  final String Spaces;

  RowsItemModel({ required this.Spaces, required this.name,});
}
class SpaceItemModel {
  final String name;

  SpaceItemModel({required this.name,});
}